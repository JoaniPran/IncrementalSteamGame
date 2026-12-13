# Contract: Organic Abduction Loop & Base Incursion HUD (`003-loop-abduction`)

**Branch**: `003-loop-abduction` | **Date**: 2026-12-09 | **Spec**: [../spec.md](../spec.md)

## 1. `GameSession` Facade Contract (`src/services/game_session.gd`)

### 1.1 New Typed Signals

```gdscript
signal incursion_biomass_changed(pending_biomass: BigNumber, formatted_display: String)
signal incursion_streak_changed(manual_streak: int)
signal entity_abducted_feedback(
	entity_id: StringName,
	reward_display: String,
	world_pos: Vector2,
	size_multiplier: float,
	gore_enabled: bool
)
signal abduction_vocal_started(
	entity_id: StringName,
	species_category: int,
	slot_index: int,
	pitch_scale: float
)
signal abduction_vocal_stopped(entity_id: StringName, slot_index: int)
signal blender_sfx_triggered(pitch_scale: float, size_multiplier: float)
signal tractor_beam_overload_changed(is_overloaded: bool)
```

### 1.2 Typed Commands & Getters

- `spawn_incursion_entity(entity_id: StringName, species: EntitySpeciesDefinition, world_pos: Vector2, patrol_min_x: float, patrol_max_x: float) -> bool`
  - Converts `species.to_config()` into pure `EntitySpeciesConfig` and registers a `TerrainEntityState` in `_active_incursion.abduction_controller`.
- `get_incursion_entities() -> Array[TerrainEntityState]`
  - Returns active/tracked entity states for presentation synchronization (empty array if no active incursion).
- `get_incursion_biomass_display() -> String`
  - Returns `_active_incursion.pending_biomass.format_display()` (or `"0"` if inactive).
- `get_incursion_manual_streak() -> int`
  - Returns `_active_incursion.abduction_controller.manual_streak` (or `0` if inactive).
- `set_incursion_abduction_params(params: IncursionAbductionParams) -> void`
  - Parameterized hook for future Mothership upgrades (Scale 1 defaults used automatically).
- `step_incursion_controls(delta: float, mouse_world_pos: Vector2, keyboard_dir: Vector2, beam_held: bool) -> void`
  - Existing command extended to process `AbductionFrameEvents` returned by `_active_incursion` and emit the typed signals above when biomass, streak, overload state, captures, vocals, or blender bursts occur.
- `set_incursion_paused(paused: bool) -> void`
  - Freezes entity motion/oscillation and emits `abduction_vocal_stopped` for any active vocal slots when `paused == true`.

## 2. `IncursionSession` & `TractorBeamState` Pure Contract (`src/core/simulation/`)

- `TractorBeamState.get_suction_effectiveness_at(world_point: Vector2, min_floor: float = 0.20) -> float`
  - Returns `0.0` outside beam OBB.
  - Inside beam OBB, returns `clampf(1.0 - (along / effective_vertical_reach), clampf(min_floor, 0.0, 1.0), 1.0)`.
- `TractorBeamState.is_overloaded: bool`
  - Updated each frame by `AbductionLoopController`; `true` iff at least one organic entity inside the beam has `weight_ratio > params.max_weight_capacity`.
- `IncursionAbductionParams` (Fix #2): añade `abduction_speed_multiplier` (`0.40`), `drag_response` (`20.0`) y `lateral_speed_cap_factor` (`1.25`), todos saneados a no-negativo.
- `AbductionLoopController.has_active_abduction() -> bool`: `true` si existe al menos una entidad en `ABDUCTING`; `IncursionSession.step_frame` lo usa para fijar `flight_state.speed_multiplier`.
- `TractorBeamState.has_active_prey: bool` (Fix #4): `true` si existe al menos una entidad en `ABDUCTING`; lo fija `AbductionLoopController` cada frame.
- `TractorBeamState.active_radial_efficiency: float` (Fix #4): eficiencia radial **mínima** entre las entidades en `ABDUCTING` (`[0.25, 1.0]`); `1.0` cuando no hay presas.
- `TractorBeamState.suction_color(efficiency: float) -> Color` (Fix #4): gradiente continuo de 3 puntos (`naranja` `0.25` → `amarillo` `0.625` → `verde` `1.0`).
- `TerrainEntityState` **no** posee campo de tintado (Fix #4): las presas permanecen siempre en `Color.WHITE`.
- `IncursionSession`:
  - Owns `abduction_controller: AbductionLoopController`.
  - `step_frame(...)` continues returning `Array[StringName]` (released entity IDs) for full backward compatibility with `SPEC-002` tests, and stores the latest `AbductionFrameEvents` in `last_abduction_events` (plus `get_last_abduction_events() -> AbductionFrameEvents`).
  - On `set_paused(true)`, `finish()`, antimatter `0`, or integrity `0`: immediately stops all active panic voices and transitions suspended entities to `FREE_FALL` (or freezes them while `is_paused == true`), resetting `manual_streak` to `0` on release/beam-off.

## 3. UI Sub-Scene Contracts (`src/ui/incursion/`)

### 3.1 `IncursionHud.tscn` (`incursion_hud.gd`)
Modular sub-scene instantiated inside `IncursionZone1.tscn` under `HudLayer`.

- **Required `%UniqueName` Nodes** (`@onready` typed):
  - `%ZoneLabel: Label` — `"Zona 1: Micro / Jardín (1x)"`
  - `%AntimatterLabel: Label` — `"Antimateria: XX.X s"`
  - `%IntegrityLabel: Label` — `"Integridad: XXX%"`
  - `%BiomassLabel: Label` — `"Biomasa: 0"` (uses `BigNumber.format_display()`)
  - `%StreakLabel: Label` — `"Racha: xN"` (`visible = (streak >= 1)`, hidden when `0`)
- **Signal Wiring**: Connects to `GameSession.incursion_started`, `GameSession.incursion_biomass_changed`, `GameSession.incursion_streak_changed`, and `GameSession.incursion_pause_changed`.

### 3.2 `IncursionZone1.tscn` (`incursion_zone_1.gd`)
Presentation & input layer only (zero simulation math):
- `%UfoNode`: applies micro-impulse scale/shake (`duration < 0.12 s`, amplified when `size_multiplier >= 2.0`).
- `%TractorBeam` & `%BeamGroundRing`: coloreados exclusivamente desde `beam_state` — `OVERLOAD_COLOR` rojo con pulso cuando `beam_state.is_overloaded == true`; `suction_color(beam_state.active_radial_efficiency)` (gradiente `naranja→amarillo→verde`) cuando `beam_state.has_active_prey == true`; color base suave en reposo.
- `%GroundEntities`: synchronizes entity visuals from `GameSession.get_incursion_entities()`, applying `-15°..+15°` pendulum oscillation + vertical stretch in `ABDUCTING`, resistance vibration when `is_overloaded`, resetting `scale = Vector2.ONE` / `rotation = 0.0` on `GROUND_PATROL`, and **never** applying `modulate` (sprites always `Color.WHITE`).
- `%FloatingPopupLayer`: spawns ascending `+<reward_display>` labels at capture `world_pos`.
- `%HatchParticles`: emits downward burst from hatch; color is cartoon red when `gore_enabled == true`, `#39FF14` when `gore_enabled == false`.
- `%AudioPool`: dedicated `AudioStreamPlayer` nodes on bus `SFX` (`3` panic voice players indexed by `slot_index` with `pitch_scale` `0.9–1.15`, plus `3` blender layer players with `pitch_scale` `0.92–1.12`).
