# Interface Contracts: Debug Harness Base (SPEC-005)

**Feature Branch**: `005-debug-harness-base`  
**Date**: 2026-12-11

## 1. Contrato de Fachada `GameSession` ↔ `DebugHarnessController` ↔ `DebugOverlay`

### 1.1 `GameSession` (`src/services/game_session.gd`)

#### Señales tipadas nuevas
- `signal debug_panel_toggled(is_visible: bool)` — Emitida cuando `toggle_debug_panel()` cambia la visibilidad del panel en modo `ENABLE_DEBUG_TOOLS = true`.
- `signal debug_action_executed(action: int, confirmation_text: String)` — Emitida únicamente cuando un atajo de diagnóstico (`F2`–`F6`) se ejecuta con éxito; consumida por `DebugOverlay` para mostrar confirmación visual discreta (cero audio).

#### Configuración y consultas de contexto
- `configure_debug_tools_enabled(enabled: bool) -> void` — Inyección determinista para tests GUT.
- `is_debug_tools_enabled() -> bool` — Retorna el estado efectivo de `ENABLE_DEBUG_TOOLS` (inicializado desde `ProjectSettings.get_setting("debug/tools/enable_debug_tools", false)`).
- `is_debug_panel_visible() -> bool` — Siempre `false` al arranque o cuando `ENABLE_DEBUG_TOOLS = false`.
- `get_current_screen() -> Screen` — Retorna la pantalla activa (`MAIN_MENU`, `INCURSION_ZONE_1`, `MOTHERSHIP`).
- `is_incursion_paused() -> bool` — `true` si `_active_incursion != null and _active_incursion.is_paused`.
- `set_modal_active(active: bool) -> void` — Incrementa (`active = true`) o decrementa (`active = false`, acotado `>= 0`) `_active_modal_count`. Invocado por escenas UI con modales de confirmación (`MainMenu`, etc.).
- `is_modal_active() -> bool` — Retorna `_active_modal_count > 0`.

#### Comandos de diagnóstico en `GameSession`
- `toggle_debug_panel() -> bool`:
  - Si `not is_debug_tools_enabled()`: retorna `false` sin emitir señales ni mutar estado.
  - Alterna `_debug_panel_visible`, emite `debug_panel_toggled(_debug_panel_visible)` y retorna el nuevo valor.
  - **Invariante**: Jamás modifica `is_paused`, `_active_modal_count`, `get_tree().paused` ni archivos en disco.
- `execute_debug_action(action: DebugHarnessController.Action) -> DebugActionResult`:
  - Construye `DebugContext` desde `_current_screen`, `is_incursion_paused()`, `is_modal_active()`, `_debug_panel_visible` y `_active_incursion != null and not _active_incursion.is_finished`.
  - Delega en `DebugHarnessController.execute(is_debug_tools_enabled(), context, action, _game_state, _active_incursion)`.
  - Si `result.executed`:
    - Si `result.next_state != null`: reemplaza `_game_state = result.next_state` y emite `state_changed(_game_state.duplicate_state())`.
    - Si `action == DebugHarnessController.Action.REFILL_ANTIMATTER`: emite `_emit_antimatter_changed()`.
    - Emite `debug_action_executed(action, result.confirmation_text)`.
  - **Invariante de persistencia**: **NUNCA** invoca `_persist_cycle_update`, `_persist_reset`, `SaveStore` ni `SettingsStore`.
- `get_debug_telemetry_snapshot(fps: float) -> DebugTelemetrySnapshot`:
  - Delega en `DebugTelemetrySnapshot.from_session_state(fps, _game_state, _active_incursion)`.

---

## 2. Tabla de Precondiciones por Tecla

| Tecla | Acción (`DebugHarnessController.Action`) | `ENABLE_DEBUG_TOOLS` | Panel Visible | Pantalla Permitida | Pausa Formal | Modal Activo | Incursión Activa | Efecto en Memoria | Persistencia / Audio |
| :--- | :--- | :---: | :---: | :--- | :---: | :---: | :---: | :--- | :--- |
| `F1` / `~` (`KEY_QUOTELEFT`) | Alternar Panel HUD | `true` | Cualquiera | Todas (`MAIN_MENU`, `MOTHERSHIP`, `INCURSION`) | Permitido (no reanuda) | Permitido (no altera) | Opcional | Cambia visibilidad de `DebugOverlay` | Ninguna / Sin audio |
| `F2` | `INJECT_BIOMASS` | `true` | `true` | `MOTHERSHIP` o `INCURSION` | Bloqueado | Bloqueado | Opcional | `biomass += 1.000` (`BigNumber`) | Sin autoguardado / Sin audio |
| `F3` | `INJECT_SCRAP` | `true` | `true` | `MOTHERSHIP` o `INCURSION` | Bloqueado | Bloqueado | Opcional | `scrap += 1.000` (`irreversible_scrap_floor` intacto) | Sin autoguardado / Sin audio |
| `F4` | `INJECT_CHROMOSOMES` | `true` | `true` | `MOTHERSHIP` o `INCURSION` | Bloqueado | Bloqueado | Opcional | `mutant_chromosomes += 10` (`BigNumber`) | Sin autoguardado / Sin audio |
| `F5` | `REFILL_ANTIMATTER` | `true` | `true` | `INCURSION` | Bloqueado | Bloqueado | **Requerida** (no finalizada) | `antimatter.remaining_seconds = max_seconds` | Sin autoguardado / Sin audio |
| `F6` | `ADVANCE_SCALE` | `true` | `true` | `MOTHERSHIP` o `INCURSION` | Bloqueado | Bloqueado | Opcional | `scale_level = min(scale_level + 1, MAX_SCALE_LEVEL)` | Sin autoguardado / Sin audio |

*Nota*: Cuando `ENABLE_DEBUG_TOOLS = false`, todas las teclas anteriores son ignoradas por completo porque `DebugOverlay` no se instancia ni se monta en el `SceneTree`.

---

## 3. Contrato de Eventos de Confirmación Discreta (`DebugOverlay`)

1. Al recibir `GameSession.debug_action_executed(action, confirmation_text)`:
   - `DebugOverlay` actualiza una etiqueta discreta interna (`%ConfirmationLabel`) con `confirmation_text` y reinicia un temporizador visual corto (ej. `1.5 s` en `_process` mediante acumulador local).
   - No se reproducen efectos sonoros (`AudioServer` / buses `SFX` / `Music`) ni se disparan toasts globales de guardado (`SaveNotificationOverlay`).
2. Transparencia al ratón:
   - Todos los nodos `Control` de `DebugOverlay.tscn` declaran `mouse_filter = Control.MOUSE_FILTER_IGNORE`.
3. Aislamiento de entrada:
   - `DebugOverlay._input(event: InputEvent)` procesa exclusivamente `KEY_F1`, `KEY_QUOTELEFT`, `KEY_F2`, `KEY_F3`, `KEY_F4`, `KEY_F5`, `KEY_F6` cuando `event is InputEventKey` con `pressed == true` y `not event.echo`.
   - Otras teclas (`WASD`, Flechas, `Space`, `Esc`) y eventos de ratón no son interceptados ni marcados como manejados.
