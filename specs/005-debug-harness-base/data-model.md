# Data Model: Debug Harness Base (SPEC-005)

**Feature Branch**: `005-debug-harness-base`  
**Date**: 2026-12-11  
**Spec**: [spec.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/005-debug-harness-base/spec.md)

## Entities & Value Objects

### 1. `GameState` (Extensión mínima en `src/core/simulation/game_state.gd`)
Se mantiene el esquema de guardado (`schema_version = 1`) sin cambios de formato.
- **Nueva constante**:
  - `MAX_SCALE_LEVEL: int = 10` — Tope superior configurable para `scale_level`.
- **Invariante actualizada**:
  - `scale_level` se acota al rango `[MIN_SCALE_LEVEL, MAX_SCALE_LEVEL]` en `sanitize_invariants()` y `duplicate_state()`.
  - `irreversible_scrap_floor` permanece inalterado ante inyecciones de diagnóstico (`F3`).

### 2. `DebugContext` (`src/core/debug/debug_context.gd`, `extends RefCounted`)
Representa el contexto evaluable de la aplicación en un instante dado para habilitar o bloquear acciones de diagnóstico.
- **Enum `ScreenState`**:
  - `MAIN_MENU = 0`
  - `MOTHERSHIP = 1`
  - `INCURSION = 2`
  - `PAUSED = 3`
  - `MODAL_OPEN = 4`
- **Campos tipados**:
  - `screen: ScreenState` — Pantalla base activa (`MAIN_MENU`, `MOTHERSHIP`, `INCURSION`).
  - `is_paused: bool` — Indica si la incursión está en pausa formal.
  - `modal_open: bool` — Indica si existe al menos un cuadro modal de confirmación activo.
  - `panel_visible: bool` — Visibilidad actual del HUD de depuración (`false` por defecto al arranque).
  - `has_active_incursion: bool` — Indica si existe una `IncursionSession` activa y no finalizada.
- **Reglas de validación**:
  - `resolve_effective_state() -> ScreenState`: prioriza `MODAL_OPEN` si `modal_open`, luego `PAUSED` si `is_paused`, y en caso contrario `screen`.
  - `can_toggle_panel(debug_tools_enabled: bool) -> bool`: `true` si y solo si `debug_tools_enabled == true`.
  - `can_execute_action(debug_tools_enabled: bool, action: DebugHarnessController.Action) -> bool`:
    - Requiere `debug_tools_enabled == true`
    - Requiere `panel_visible == true`
    - Requiere `screen != ScreenState.MAIN_MENU`
    - Requiere `not is_paused`
    - Requiere `not modal_open`
    - Si `action == Action.REFILL_ANTIMATTER`, requiere además `has_active_incursion == true` y `screen == ScreenState.INCURSION`.

### 3. `DebugActionResult` (`src/core/debug/debug_action_result.gd`, `extends RefCounted`)
Resultado tipado e inmutable de intentar ejecutar un atajo de diagnóstico.
- **Campos tipados**:
  - `executed: bool` — `true` si la mutación fue aplicada en memoria; `false` si fue bloqueada o inválida.
  - `action: int` (`DebugHarnessController.Action`) — Acción solicitada.
  - `next_state: GameState` — Nueva instancia de `GameState` cuando la acción muta el estado global (`F2`, `F3`, `F4`, `F6`), o `null` si no aplica/fue bloqueada.
  - `confirmation_text: String` — Mensaje discreto para mostrar en el panel cuando `executed == true` (ej. `"+1.000 Biomasa"`, `"Antimateria 100%"`, `"Escala -> 2"`).
  - `blocked_reason: String` — Motivo de bloqueo legible para diagnóstico/tests cuando `executed == false`.

### 4. `DebugTelemetrySnapshot` (`src/core/debug/debug_telemetry_snapshot.gd`, `extends RefCounted`)
Instantánea de solo lectura de la telemetría en vivo mostrada por `DebugOverlay`.
- **Campos tipados**:
  - `fps: float` — Tasa de cuadros por segundo vigente (inyectada, sanitizada `>= 0.0`).
  - `active_entities_count: int` — Cantidad de entidades activas en `incursion.abduction_controller.entities.size()` (`0` fuera de incursión).
  - `scale_level: int` — Nivel de escala actual del OVNI (`GameState.scale_level`).
  - `framing_scale: float` — Factor de encuadre vigente (`incursion.framing_scale`, o `1.0` fuera de incursión).
  - `antimatter_remaining_seconds: float` — Segundos restantes de Antimateria (`0.0` fuera de incursión).
  - `antimatter_max_seconds: float` — Capacidad máxima de Antimateria en segundos (`0.0` fuera de incursión).
  - `biomass_display: String` — Saldo de `Biomasa` formateado con `BigNumber.format_display()`.
  - `scrap_display: String` — Saldo de `Chatarra` formateado con `BigNumber.format_display()`.
  - `chromosomes_display: String` — Saldo de `Cromosomas Mutantes` formateado con `BigNumber.format_display()`.
  - `irreversible_scrap_floor_display: String` — `Piso mínimo irreversible de Chatarra` formateado con `BigNumber.format_display()`.
  - `ufo_position: Vector2` — Posición del OVNI (`incursion.flight_state.position`, `Vector2.ZERO` fuera de incursión).
  - `ufo_velocity: Vector2` — Velocidad del OVNI (`incursion.flight_state.velocity`, `Vector2.ZERO` fuera de incursión).
  - `tractor_beam_active: bool` — Estado activo/inactivo del rayo tractor (`incursion.tractor_beam_active`).
  - `has_active_incursion: bool` — Indica si hay incursión activa.

### 5. `DebugHarnessController` (`src/core/debug/debug_harness_controller.gd`, `extends RefCounted`)
Controlador puro que evalúa precondiciones y aplica mutaciones deterministas en memoria sobre `GameState` e `IncursionSession`.
- **Enum `Action`**:
  - `NONE = 0`
  - `INJECT_BIOMASS = 1` (`F2`: `+1.000` Biomasa)
  - `INJECT_SCRAP = 2` (`F3`: `+1.000` Chatarra disponible; `irreversible_scrap_floor` intacto)
  - `INJECT_CHROMOSOMES = 3` (`F4`: `+10` Cromosomas Mutantes)
  - `REFILL_ANTIMATTER = 4` (`F5`: `AntimatterReserve` al `100 %` de `max_seconds`)
  - `ADVANCE_SCALE = 5` (`F6`: `scale_level + 1` acotado a `[MIN_SCALE_LEVEL, MAX_SCALE_LEVEL]`)
- **Invariantes matemáticas**:
  - Todo incremento económico usa `BigNumber.from_non_negative(...)` y `BigNumber.add(...)`, garantizando inmutabilidad, no negatividad y ausencia de `NaN`/`INF`/`-INF`.
  - `F5` restaura `remaining_seconds = max_seconds.add(BigNumber.zero())` respetando `[0, max_seconds]` y solo si `incursion != null and not incursion.is_finished and incursion.antimatter != null`.
  - `F6` nunca excede `GameState.MAX_SCALE_LEVEL`; si ya está en el tope, no desborda ni produce error.

## Relationships & State Transitions

```text
GameSession (Autoload)
 ├── mantiene _game_state: GameState
 ├── mantiene _active_incursion: IncursionSession?
 ├── mantiene _debug_tools_enabled: bool
 ├── mantiene _debug_panel_visible: bool
 ├── mantiene _active_modal_count: int
 └── delega en:
      ├── DebugContext (evalúa pantalla, pausa, modal, panel, incursión)
      ├── DebugHarnessController (aplica mutaciones puras en memoria)
      └── DebugTelemetrySnapshot (construye vista formateada con BigNumber.format_display())
```
