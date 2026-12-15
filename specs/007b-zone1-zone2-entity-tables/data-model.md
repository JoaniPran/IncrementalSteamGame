# Data Model: Zone 1 (Garden - Micro) and Zone 2 (Farm - Small)

**Feature Branch**: `007b-zone1-zone2-entity-tables`  
**Date**: 2026-12-14  
**Spec**: [spec.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/007b-zone1-zone2-entity-tables/spec.md)

## 1. Static Content Resources (`src/data/`, Immutable `.tres`)

### `ZoneDefinition` (`res://src/data/zone_definition.gd` → `ZoneConfig`)
| Field | Type | Constraints / Default | Description |
|-------|------|-----------------------|-------------|
| `zone_id` | `StringName` | `&"zone_1_micro_garden"` / `&"zone_2_farm"` | Unique biome identifier |
| `display_name` | `String` | Non-empty | Localized/UI name (e.g., "Garden (Micro)", "Farm (Small)") |
| `required_scale` | `int` | `>= 1` (`1` for Zone 1, `2` for Zone 2) | Minimum `GameState.scale_level` required to deploy |
| `framing_scale` | `float` | `> 0.0` (`1.0` for Zone 1, Scale 2 framing for Zone 2) | Base camera/world framing multiplier |
| `parallax_profile_id` | `StringName` | `&"garden_micro"` / `&"farm_small"` | Selects 2.5D parallax layer set in incursion scene |
| `organic_entries` | `Array[EntitySpeciesDefinition]` | Non-empty | Organic prey & inherited passive prey table |
| `inorganic_catalog` | `InorganicZoneCatalog` | Non-null | Scrap catalog for the zone |
| `threat_entries` | `Array[EntitySpeciesDefinition]` | Optional | Active ground threat definitions for the zone |

### Zone 1 (`zone_1_micro_garden`) Entity Table
- **Organic Prey**:
  - `ant_standard.tres`: Tier 1, `INSECT_RODENT`, light resistance (`1.0`), baseline `base_biomass`.
  - `beetle_garden.tres`: Tier 2, `INSECT_RODENT`, moderate resistance (`1.35`), higher `base_biomass`.
  - `worm_garden.tres`: Tier 3, `INSECT_RODENT`, higher resistance (`1.75`), high `base_biomass`, emerges on terrain (`emerges_from_terrain = true`).
- **Inorganic Scrap (`zone_1_micro_garden.tres`)**:
  - `screw_bolt` (Screw), `scrap_pebble` (Pebble — added to Zone 1 catalog), `rusty_nut`, `crushed_can`: light mass (`weight_ratio <= 1.0` or abducible at baseline Scale 1 Suction Power).
- **Active Threat**:
  - `cat_garden.tres`: `threat_kind = LEAPER`, `reclassify_at_scale = 2`, `attack_damage_percent = 25.0`, telegraph duration, parabolic leap velocity/gravity, cooldown.

### Zone 2 (`zone_2_farm`) Entity Table
- **Organic Prey**:
  - `chicken_farm.tres`: Tier 1, `BIRD`, light traction (`1.0`), Scale 2 baseline `base_biomass`.
  - `sheep_farm.tres`: Tier 2, `LIVESTOCK`, moderate ascent resistance (`1.4`), higher `base_biomass`.
  - `cow_large.tres`: Tier 3, `LIVESTOCK`, high `base_biomass`, `lift_vocal_id = &"cow_moo"`.
- **Inherited Passive Prey**:
  - `cat_passive.tres`: `is_hostile = false`, `reclassify_at_scale = 2`, zero attack/damage capability.
- **Inorganic Scrap (`zone_2_farm.tres`)**:
  - `field_shovel` (Shovel, `weight_ratio` abducible with moderate effort), `metal_bucket` (Metal Bucket), `old_bicycle` (Bicycle, heavier mass triggering overload/magnetic bounce when `weight_ratio > 1.0`).
- **Active Threat**:
  - `farmer_shotgun.tres`: `threat_kind = RANGED_BURST`, `reclassify_at_scale = 3`, `attack_damage_percent = 15.0` per pellet, `pellet_count`, spread angle, upward pellet speed, aim/cocking telegraph duration, reload cooldown.

---

## 2. Pure Simulation State (`src/core/simulation/`, `RefCounted`)

### `ThreatState` (`src/core/simulation/threat_state.gd`)
| Field | Type | Description |
|-------|------|-------------|
| `threat_id` | `StringName` | Unique instance id |
| `species_config` | `EntitySpeciesConfig` | Immutable config snapshot |
| `threat_kind` | `ThreatKind` (`LEAPER = 0`, `RANGED_BURST = 1`) | Attack archetype |
| `phase` | `Phase` (`PATROL`, `TELEGRAPH`, `ATTACKING`, `COOLDOWN`, `PASSIVE_PREY`) | Current state machine phase |
| `position` | `Vector2` | World position `(x, y)` |
| `velocity` | `Vector2` | Current velocity (used during `LEAPING` or harmless gravity fall) |
| `ground_y` | `float` | Terrain baseline Y |
| `phase_timer` | `float` | Remaining seconds in `TELEGRAPH` or `COOLDOWN` (frozen on Pause) |
| `reclassify_at_scale` | `int` | `2` for Cat, `3` for Farmer |
| `is_hostile` | `bool` | `true` when `phase != PASSIVE_PREY`; blocks tractor-beam abduction |
| `attack_damage_percent` | `float` | `25.0` (Cat) or `15.0` (Farmer pellet) |

### `ProjectileState` (`src/core/simulation/projectile_state.gd`)
| Field | Type | Description |
|-------|------|-------------|
| `projectile_id` | `StringName` | Unique pellet id |
| `position` | `Vector2` | Current world position |
| `velocity` | `Vector2` | Constant/ballistic upward velocity vector |
| `damage_percent` | `float` | `15.0` default |
| `remaining_lifetime` | `float` | Bounded TTL so off-screen pellets despawn cleanly |
| `is_active` | `bool` | `false` on hit, TTL expiry, or round exit |

### `IncursionAbductionParams` Extensions (`src/core/simulation/incursion_abduction_params.gd`)
- `hit_loot_discount_fraction: float = 0.25` — configurable fraction (`[0.0, 1.0]`) of `pending_biomass` and `pending_scrap` lost on threat impact.
- `cat_leap_damage_percent: float = 25.0` — default Hull Integrity damage per Cat leap impact.
- `farmer_pellet_damage_percent: float = 15.0` — default Hull Integrity damage per Farmer pellet impact.

### `IncursionSession` Extensions (`src/core/simulation/incursion_session.gd`)
- `threat_controller: ThreatController` — owns active `ThreatState` and `ProjectileState` arrays; stepped with `safe_dt` only when not paused/finished; cleared completely on `finish()`.
- `apply_threat_hit(damage_percent: float) -> ThreatHitResult` — clamps `ufo_integrity_percent` to `[0.0, 100.0]`, resets `abduction_controller.manual_streak = 0`, discounts `pending_biomass` and `pending_scrap` by `abduction_controller.params.hit_loot_discount_fraction` in `BigNumber` (`sub_clamped` / `mul` with `1.0 - fraction`), and triggers `finish(FinishReason.ABORTO_EMERGENCIA)` at most once if `ufo_integrity_percent <= 0.0`.
- `on_scale_level_changed(new_scale: int)` — immediately notifies `threat_controller.reclassify_for_scale(new_scale)` so active Cats in Zone 1 cancel any telegraph/leap and convert to passive abducible prey.

### `GameState` Extensions (`src/core/simulation/game_state.gd`)
- `ZONE_2_FARM: StringName = &"zone_2_farm"`
- `is_zone_unlocked(zone_id: StringName) -> bool` — `true` for Zone 1 always; `true` for Zone 2 when `scale_level >= 2`.
- `get_highest_unlocked_zone() -> StringName` — returns `ZONE_2_FARM` if `scale_level >= 2`, else `ZONE_1_MICRO_GARDEN`.
- `select_zone(zone_id: StringName) -> bool` — validates `is_zone_unlocked(zone_id)` before updating `active_zone`.
