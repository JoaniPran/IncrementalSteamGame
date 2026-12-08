# Contract: Fachada `GameSession`, `PlatformService` y Propiedad de Sub-escenas

**Feature**: `001-session-save-persistence` | **Date**: `2026-12-07`
**Applies to**: `res://src/services/`, `res://src/ui/`, `res://scenes/main/Main.tscn`

Conforme al **Principio I** y **Principio VII** de la Constitución, ninguna sub-escena UI puede instanciar ni mutar directamente clases de `res://src/core/`, ni usar rutas relativas frágiles (`get_node("../...")`) hacia otras escenas. Toda interacción atraviesa comandos tipados y señales tipadas de `GameSession`.

---

## 1. Contrato de `GameSession` (`res://src/services/game_session.gd`, Autoload)

### 1.1 Enumeraciones Públicas Tipadas

```gdscript
enum Screen {
    MAIN_MENU = 0,
    INCURSION_ZONE_1 = 1,
    MOTHERSHIP = 2,
}

enum NoticeKind {
    NONE = 0,
    RECOVERED_FROM_BACKUP = 1,
    CORRUPT_SAVE_UNRECOVERABLE = 2,
    NEWER_SCHEMA_VERSION_BLOCKED = 3,
    SAVE_WRITE_FAILED = 4,
}
```

### 1.2 Comandos Tipados (UI → `GameSession`)

| Firma del Método | Precondición / Comportamiento | Efecto en Disco y Señales |
| ---------------- | ----------------------------- | ------------------------- |
| `requires_new_game_confirmation() -> bool` | Retorna `true` si en disco/memoria existe un guardado íntegro (`LOADED_PRIMARY`, `RECOVERED_FROM_BACKUP` o `NEWER_VERSION_BLOCKED`). Retorna `false` en `NO_SAVE` o `CORRUPT_UNRECOVERABLE`. | Solo lectura (`FR-006`, `FR-017`). |
| `start_new_game(confirmed_overwrite: bool = false) -> bool` | Si `requires_new_game_confirmation()` es `true` y `confirmed_overwrite` es `false`, rechaza la operación (`return false`) sin alterar estado ni disco. Si procede, crea `GameState` base de Escala 1 e `IncursionSession` inicial (`20.0s` Antimateria, `100%` Integridad, rayo apagado), conservando `SettingsState`. | Ejecuta `SaveStore.write_reset()` (purga `save.bak` previo), emite `save_completed` (o `save_failed`), `state_changed`, `incursion_started` y `screen_requested(Screen.INCURSION_ZONE_1)`. |
| `continue_game() -> bool` | Solo válido cuando el estado de arranque es `LOADED_PRIMARY` o `RECOVERED_FROM_BACKUP` (o ya hay sesión consolidada activa). Descarta cualquier `IncursionSession` no liquidada y sanea delta UTC (`max(0, now_utc - last_saved_utc)` sin ganancia pasiva offline). | Sin escritura en disco; emite `state_changed` y `screen_requested(Screen.MOTHERSHIP)` (`FR-018`). |
| `complete_incursion(collected_biomass: BigNumber, collected_scrap: BigNumber, new_scrap_floor: BigNumber, was_aborted: bool) -> bool` | Liquida la `IncursionSession` activa: suma `collected_biomass` y `collected_scrap` a `GameState`, actualiza `irreversible_scrap_floor = BigNumber.max_val(current_floor, new_scrap_floor)` (`FR-003`) y cierra la incursión. | Ejecuta `SaveStore.write_cycle_update()` (rotando `save.json` → `save.bak`), emite `incursion_ended`, `state_changed`, `save_completed` (`1.5s` toast) y `screen_requested(Screen.MOTHERSHIP)`. |
| `purchase_upgrade(upgrade_id: StringName) -> bool` | Verifica existencia de `UpgradeDefinition` en catálogo inmutable, tope `max_level` y saldo suficiente en la moneda de su rama (`BIOLOGICAL` → `biomass`, `ENGINEERING` → `scrap`, `GENETIC` → `mutant_chromosomes`). Si es válido, descuenta el costo (permitiendo `scrap == 0` aunque `irreversible_scrap_floor > 0`) e incrementa `upgrade_levels[upgrade_id] + 1`. | Ejecuta `SaveStore.write_cycle_update()`, emite `upgrade_purchased(upgrade_id, new_level)`, `state_changed` y `save_completed` (`FR-007(c)`). |
| `perform_prestige(earned_chromosomes: BigNumber) -> bool` | Reinicia `biomass = 0`, `scrap = 0`, `irreversible_scrap_floor = 0`, `scale_level = 1`, `active_zone = &"zone_1_micro_garden"` y niveles de ramas `BIOLOGICAL` y `ENGINEERING` a `0`; **conserva** niveles de rama `GENETIC` y suma `earned_chromosomes` a `mutant_chromosomes`. | Ejecuta `SaveStore.write_reset()` (purgando `save.bak` del ciclo anterior), emite `prestige_completed`, `state_changed` y `save_completed` (`FR-007(d)`, `FR-010`). |
| `save_user_settings(master_pct: int, music_pct: int, sfx_pct: int, gore_enabled: bool) -> bool` | Acota cada canal a `[0, 100]`, aplica de inmediato volúmenes sobre buses `Master`, `Music` y `SFX` en `AudioServer` y persiste en `user://settings.cfg` al cerrar el panel de ajustes sin tocar `user://saves/`. | Ejecuta `SettingsStore.save_settings()`, emite `settings_changed` (o `notice_emitted(SAVE_WRITE_FAILED, ...)` si falla E/S). |

### 1.3 Consultas de Solo Lectura (Snapshots Inmutables para Vistas)

- `can_continue() -> bool`: `true` únicamente si existe progreso cargable válido (`LOADED_PRIMARY` o `RECOVERED_FROM_BACKUP`, o partida iniciada en la sesión actual).
- `get_continue_summary() -> Dictionary[String, String]`: Retorna `{"scale_label": "Escala 1", "zone_label": "Zona 1: Micro / Jardín", "chromosomes_display": state.mutant_chromosomes.format_display()}` (`FR-015`).
- `get_game_state() -> GameState`: Retorna copia defensiva / vista inmutable del `GameState` consolidado.
- `get_active_incursion() -> IncursionSession`: Retorna estado de la incursión activa en `Zona 1`.
- `get_settings() -> SettingsState`: Retorna preferencias vigentes aplicadas desde el arranque.
- `get_upgrade_definitions() -> Array[UpgradeDefinition]`: Retorna catálogo inmutable cargado desde `res://src/data/upgrades/`.

### 1.4 Señales Tipadas (`GameSession` → Shell y Sub-escenas UI)

```gdscript
signal screen_requested(target_screen: Screen)
signal state_changed(current_state: GameState)
signal incursion_started(session: IncursionSession)
signal incursion_ended(was_aborted: bool)
signal upgrade_purchased(upgrade_id: StringName, new_level: int)
signal prestige_completed(total_chromosomes: BigNumber)
signal save_completed(saved_utc: int)
signal save_failed(error_code: Error, user_message: String)
signal notice_emitted(kind: NoticeKind, user_message: String)
signal settings_changed(current_settings: SettingsState)
```

---

## 2. Contrato de `PlatformService` (`res://src/services/platform_service.gd`, Autoload)

Cumple el **Principio VI** de la Constitución:
- Delega en `PlatformBackend` (`RefCounted`):
  - `is_steam_active() -> bool`
  - `get_platform_locale() -> String`
  - `unlock_achievement(achievement_id: StringName) -> bool`
  - `set_rich_presence(status_key: String, value: String) -> void`
- En desarrollo local, editor, builds sin feature tag `steam`, tests GUT headless o ausencia del cliente Steam en ejecución, instancia automáticamente `MockPlatformBackend` sin bloquear ni cerrar la aplicación.

---

## 3. Contrato de Propiedad Exclusiva de Escenas y Módulos (Trabajo en Paralelo en Pareja)

Para cumplir el **Principio VII** (cero conflictos de merge en `.tscn`, `.tres`, `.uid` y `project.godot`):

| Paquete / Escena | Ruta en Repositorio | Responsable sugerido | Regla de Integración Git |
| ---------------- | ------------------- | -------------------- | ------------------------ |
| **Bootstrap Raíz** | `project.godot`, `default_bus_layout.tres`, `scenes/main/Main.tscn`, `addons/gut/` | PR inicial dedicado (Integración rápida antes de abrir ramas de US) | **Un solo dueño por PR**. Congelado tras bootstrap salvo micro-PR dedicado. |
| **Dominio Matemático y Persistencia** | `src/core/math/*`, `src/core/persistence/*`, `tests/unit/math/*`, `tests/unit/persistence/*`, `tests/fixtures/*` | **Integrante A** | 100% `RefCounted` + TDD GUT al 100%. Cero contacto con `.tscn`. |
| **Dominio Simulación, Economía y Servicios** | `src/core/simulation/*`, `src/core/economy/*`, `src/data/*`, `src/services/*`, `tests/unit/simulation/*`, `tests/unit/economy/*` | **Integrante B** | 100% `RefCounted` en `core/`, `.tres` inmutables en `data/`, fachadas en `services/`. |
| **UI Menú Principal + Overlay de Guardado** | `src/ui/main_menu/MainMenu.tscn` (+ `.gd`), `src/ui/notifications/SaveNotificationOverlay.tscn` (+ `.gd`) | **Integrante A** | Consume solo `GameSession` (señales `save_completed`, `save_failed`, `notice_emitted` y comandos `start_new_game`, `continue_game`). |
| **UI Zona 1 Inicial + Nave Nodriza Base** | `src/ui/incursion/IncursionZone1.tscn` (+ `.gd`), `src/ui/mothership/Mothership.tscn` (+ `.gd`) | **Integrante B** | Escenas 2D puras (`1920x1080`, `keep`), consumen solo `GameSession`. Nodos internos accedidos únicamente por `%UniqueName` tipado. |
