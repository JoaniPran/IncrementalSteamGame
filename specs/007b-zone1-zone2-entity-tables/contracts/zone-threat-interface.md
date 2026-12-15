# Interface Contracts: Zone Progression, Threats, and Hit Penalties

**Feature Branch**: `007b-zone1-zone2-entity-tables`  
**Date**: 2026-12-14  
**Spec**: [spec.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/007b-zone1-zone2-entity-tables/spec.md)

## 1. `GameSession` Facade Contract (`src/services/game_session.gd`)

### Commands (UI → `GameSession` → `src/core/`)
- `select_incursion_zone(zone_id: StringName) -> bool`
  - **Precondition**: `GameState.is_zone_unlocked(zone_id)` is `true`.
  - **Postcondition**: Updates `state.active_zone`, emits `zone_selection_changed(zone_id, is_unlocked)`. Returns `false` and does not mutate `active_zone` if locked (e.g., Zone 2 at Scale 1).
- `get_highest_unlocked_zone() -> StringName`
  - Returns `&"zone_2_farm"` when `state.scale_level >= 2`, otherwise `&"zone_1_micro_garden"`.
- `start_incursion() -> bool`
  - **Gating**: Validates `state.is_zone_unlocked(state.active_zone)`. If locked, falls back or rejects premature Zone 2 deployment; if valid, instantiates `IncursionSession` with the selected `ZoneConfig` (framing scale, parallax profile, organic/inorganic/threat tables).

### Typed Signals (`GameSession` → UI / Audio)
- `signal zone_selection_changed(zone_id: StringName, is_unlocked: bool)`
- `signal threat_telegraph_started(threat_id: StringName, threat_kind: int, position: Vector2)`
- `signal threat_attack_launched(threat_id: StringName, threat_kind: int, position: Vector2)`
- `signal threat_reclassified_passive(threat_id: StringName, species_id: StringName)`
- `signal projectile_spawned(projectile_id: StringName, position: Vector2, velocity: Vector2)`
- `signal ufo_threat_hit(damage_percent: float, new_integrity_percent: float, lost_biomass: BigNumber, lost_scrap: BigNumber)`

---

## 2. `IncursionSession` & `ThreatController` Contract (`src/core/simulation/`)

### Frame Step Invariants
- `ThreatController.step(dt: float, ufo_pos: Vector2, ufo_radius: float, current_scale: int, is_paused: bool) -> ThreatFrameEvents`
  - When `is_paused == true`: returns empty `ThreatFrameEvents`; zero mutation to threat/projectile positions, velocities, or timers.
  - Bounds `dt` by `SimulationEngine.MAX_FRAME_DELTA` and integrates in substeps `<= MAX_SUBSTEP_DT` (`1/120 s`).
  - `Cat` (`reclassify_at_scale = 2`):
    - If `current_scale >= 2`, immediately cancels `TELEGRAPH` / `LEAPING`, sets `is_hostile = false`, `phase = PASSIVE_PREY`, and falls harmlessly under gravity if airborne.
  - `Farmer` (`reclassify_at_scale = 3`):
    - At `current_scale < 3`, remains `is_hostile = true` (immune to tractor beam), aims at `ufo_pos`, emits telegraph event + reload/cocking cue, then spawns upward `ProjectileState` pellets (`attack_damage_percent = 15.0`). Reclassifies to `PASSIVE_PREY` only at `current_scale >= 3`.
- `IncursionSession._convert_reclassified_threats_to_prey()` / `_register_passive_threat_as_prey()` (invoked in both `step_frame()` and `on_scale_level_changed(new_scale)`, and triggered immediately by `GameSession._step_scale_progression()` and `execute_debug_action(ADVANCE_SCALE)` alongside `_emit_threat_frame_events()`):
  - Removes any threat in `PASSIVE_PREY` (`is_hostile == false`) from `threat_controller.threats` and immediately registers a passive `TerrainEntityState` (`is_hostile_threat = false`, `threat_kind = EntitySpeciesConfig.ThreatKind.NONE`) in `abduction_controller` (setting `CycleState.FREE_FALL` when `position.y < ground_y` so mid-leap Cats land cleanly under gravity), so reclassified Cats (Scale 2+, `cat_garden.tres` with `base_biomass = 45.0`) and Farmers (Scale 3+, `farmer_shotgun.tres` with `base_biomass = 260.0`) are immediately abducible by the tractor beam and award Biomass upon blending.
  - Presentation (`IncursionZone1`): shares `_build_cat_visual()` and `_build_farmer_visual()` across threats and abducible entities, frees stale threat nodes (`queue_free()`) in `_sync_threats()`, and listens to `threat_reclassified_passive` to keep the sprite continuously visible without duplicates or orphans.

### Hit Penalty & Emergency Abort Invariants
- `IncursionSession.apply_threat_hit(damage_percent: float) -> void`
  - No-op if `is_finished == true`.
  - `ufo_integrity_percent = clampf(ufo_integrity_percent - maxf(damage_percent, 0.0), 0.0, 100.0)`
  - `abduction_controller.manual_streak = 0` (`1.0x` Pure Streak).
  - Discounts `pending_biomass` and `pending_scrap` by `hit_loot_discount_fraction` (default `0.25`) in `BigNumber` arithmetic, clamped `>= 0`.
  - Never modifies `GameState.scrap` or `GameState.irreversible_scrap_floor`.
  - If `ufo_integrity_percent <= 0.0`, calls `finish(FinishReason.ABORTO_EMERGENCIA)` once (`is_finished` prevents re-entry on subsequent pellets in the same burst).
- `IncursionSession.finish(reason: FinishReason)`
  - Clears all active threats and projectiles in `threat_controller.clear_all()`.
  - On `ABORTO_EMERGENCIA`, `GameState.liquidate_incursion(...)` discards `pending_biomass` and `pending_scrap` while preserving `scale_level`, `irreversible_scrap_floor`, banked `scrap`, and `SettingsState` (`settings.cfg`).
