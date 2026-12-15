# Research: Zone 1 (Garden - Micro) and Zone 2 (Farm - Small) Entity Tables, Biome Progression, and Active Threats

**Feature Branch**: `007b-zone1-zone2-entity-tables`  
**Date**: 2026-12-14  
**Spec**: [spec.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/007b-zone1-zone2-entity-tables/spec.md)

## Research Decisions

### 1. Zone & Biome Definition Architecture
- **Decision**: Introduce an immutable `ZoneDefinition` (`Resource` in `src/data/zone_definition.gd`) paired with `.tres` assets (`zone_1_micro_garden.tres`, `zone_2_farm.tres`) and a pure `RefCounted` `ZoneConfig` (`src/core/simulation/zone_config.gd`) produced via `to_config()`, mirroring the existing `EntitySpeciesDefinition` → `EntitySpeciesConfig` pattern.
- **Rationale**: Preserves Constitution §I (zero `Node`/`SceneTree` dependencies in `src/core/`, immutable `.tres` resources for balance data) and cleanly bundles each zone's `zone_id`, `required_scale`, `framing_scale`, `parallax_profile_id`, `organic_table`, `inorganic_catalog`, and `threat_table`.
- **Alternatives Considered**: Hard-coding zone tables inside `IncursionSession` or `IncursionZone1.gd` (rejected because it violates Constitution §I testability and scatters balance data).

### 2. Inorganic Catalog Coexistence with 007a
- **Decision**: Retain existing 007a entries in `src/data/inorganic_catalogs/zone_1_micro_garden.tres` (`rusty_nut`, `crushed_can`, `screw_bolt`) and `zone_2_farm.tres` (`metal_bucket`, `old_bicycle`, `field_shovel`), and add `scrap_pebble` (`Pebble`, light mass `<= 1.0`, abducible at baseline Scale 1 Suction Power) to Zone 1's catalog.
- **Rationale**: Keeps all 007a tests and assets valid while fulfilling 007b's explicit Screw + Pebble (Zone 1) and Shovel + Bicycle (Zone 2) entity tables.
- **Alternatives Considered**: Replacing 007a catalogs exclusively with 2 items per zone (rejected per clarification Q2 and backward compatibility with 007a).

### 3. Hostile Threat State Machines & Abduction Immunity
- **Decision**: Model active ground threats in pure `RefCounted` classes inside `src/core/simulation/`:
  - `ThreatState` / `ThreatController` managing `Cat` (`PATROL`, `TELEGRAPH`, `LEAPING`, `COOLDOWN`, `PASSIVE_PREY`) and `Farmer` (`PATROL`, `AIM_TELEGRAPH`, `FIRING`, `RELOAD_COOLDOWN`, `PASSIVE_PREY`).
  - `AbductionLoopController` checks `not entity.is_hostile` (or `threat.is_abducible_at_scale(current_scale_level)`) before allowing tractor-beam capture/lift.
  - When `current_scale_level >= threat.reclassify_at_scale` (2 for Cat, 3 for Farmer), the threat immediately transitions to `PASSIVE_PREY`; if a Cat is mid-telegraph or mid-leap when Scale 2 is reached, its attack is cancelled, damage is disabled, and if airborne it falls harmlessly to `ground_y` under gravity.
- **Rationale**: Guarantees 100% headless GUT testability (Constitution §I & §III), deterministic Scale reclassification, and zero coupling to Godot physics nodes.
- **Alternatives Considered**: Using `RigidBody2D`/`CharacterBody2D` in scenes for Cat leaps and Farmer pellets (rejected because physics node behavior cannot be unit-tested headlessly in `src/core/` and drifts across FPS).

### 4. Frame-Rate-Independent Parabolic Leaps, Pellet Bursts, and Pause Freeze
- **Decision**: Integrate Cat parabolic leaps (`v_y += gravity * sub_dt`) and Farmer upward pellet trajectories (`pos += vel * sub_dt`) inside `ThreatController.step(dt, ...)` using the same `MAX_FRAME_DELTA` cap and fixed sub-stepping (`MAX_SUBSTEP_DT = 1.0 / 120.0`) used by `AbductionLoopController`. When `is_paused` is true, `step()` returns immediately without advancing positions, velocities, or telegraph/cooldown timers, and emits audio-pause/stop events cleanly.
- **Rationale**: Matches `AbductionLoopController` and Constitution §IV, guaranteeing identical trajectories at 30 FPS vs. 144 FPS and zero drift on Pause/Resume.
- **Alternatives Considered**: Godot `Tween` or `Timer` nodes (rejected because they couple simulation to `SceneTree` and complicate deterministic headless testing).

### 5. Hit Penalty, Multi-Pellet Clamping, and Emergency Abort Invariants
- **Decision**: Add `apply_threat_hit(damage_percent: float, loot_discount_fraction: float)` to `IncursionSession`:
  - Clamps `ufo_integrity_percent = clampf(ufo_integrity_percent - damage_percent, 0.0, 100.0)`.
  - Resets `abduction_controller.manual_streak` to `0` (representing `1.0x` Pure Streak multiplier) and emits streak change.
  - Discounts `pending_biomass` and `pending_scrap` by `loot_discount_fraction` (default `0.25`, configurable via `IncursionAbductionParams` / balance config) using `BigNumber.mul(1.0 - fraction)` clamped at `BigNumber.zero()`. Never modifies banked `GameState.scrap` or `GameState.irreversible_scrap_floor`.
  - Guards Emergency Abort with a boolean `abort_triggered` / `is_finished` check so multiple pellets hitting in the same frame/substep clamp `ufo_integrity_percent` at `0.0` and trigger `FinishReason.ABORTO_EMERGENCIA` at most once.
- **Rationale**: Directly enforces FR-010, FR-011, and BigNumber non-negativity invariants (Constitution §III).
- **Alternatives Considered**: Post-hit invulnerability across pellets in the same burst (rejected per clarification Q4 so multiple pellets in a burst stack damage deterministically).

### 6. Zone Gating & Mothership Zone Selector
- **Decision**: Add `is_zone_unlocked(zone_id: StringName) -> bool` and `get_highest_unlocked_zone() -> StringName` to `GameState` / `SimulationEngine`, and `select_zone(zone_id: StringName) -> bool` to `GameSession`. `start_incursion()` validates that `selected_zone` is unlocked (`scale_level >= zone.required_scale`) and blocks premature Zone 2 deployment. In `Mothership.tscn`, add a compact zone selector panel bound to `GameSession` signals that locks Zone 2 below Scale 2 and pre-selects the highest unlocked zone once Scale 2 is reached.
- **Rationale**: Enforces FR-005 and US2/US4 cleanly through the single `GameSession` facade (Constitution §I).
- **Alternatives Considered**: Passing zone ID directly from UI to scene change (rejected because it bypasses domain validation).
