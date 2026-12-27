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
| `backdrop_scene` | `PackedScene` | Optional (`null`) | Optional zone-specific visual backdrop sub-scene; when `null`, uses the `.tres` textures and tints below |
| `far_texture` | `Texture2D` | Optional (`null`) | Far parallax horizon texture (`FarMountainsSprite`) |
| `mid_texture` | `Texture2D` | Optional (`null`) | Midground parallax texture (`MidgroundHills`) |
| `ground_texture` | `Texture2D` | Optional (`null`) | Ground 2.5D depth band texture (`GroundDepthBand`) |
| `horizon_texture` | `Texture2D` | Optional (`null`) | Horizon transition strip texture (`HorizonTransitionStrip`) |
| `sky_modulate` | `Color` | `Color.WHITE` | Modulate tint for `OrbitalSkyLayer` |
| `far_modulate` | `Color` | `Color.WHITE` | Modulate tint for `FarHorizonParallax` |
| `mid_modulate` | `Color` | `Color.WHITE` | Modulate tint for `MidgroundParallax` |
| `ground_modulate` | `Color` | `Color.WHITE` | Modulate tint for `Ground25DLayer` |
| `horizon_modulate` | `Color` | `Color.WHITE` | Modulate tint for `HorizonTransitionParallax` |
| `target_active_prey` | `int` | `18` (`22` Farm) | Target simultaneous organic Biomass prey count maintained by `PreySpawner` (excludes Scrap and hostiles) |
| `min_active_scrap` | `int` | `3` | Minimum guaranteed simultaneous inorganic Scrap (M.I.) count maintained independently of `target_active_prey` |
| `target_active_hostiles` | `int` | `2` | Target simultaneous active hostile threat count for the zone (recycled and respawned near camera when `horizontal_bounded = false`) |
| `first_hostile_delay_sec` | `float` | `5.0` | Delay in seconds before the first hostile threat enters in the incursion |
| `hostile_min_separation_px` | `float` | `380.0` (`460.0` Farm) | Minimum horizontal separation between active hostile threats (preferring opposite camera edges when needed) |
| `cluster_size_min` | `int` | `3` | Minimum prey count per spawned cluster |
| `cluster_size_max` | `int` | `5` (`6` Farm) | Maximum prey count per spawned cluster |
| `cluster_radius_px` | `float` | `95.0` (`150.0` Farm) | Horizontal spread radius for each spawned cluster |
| `cluster_min_separation_px` | `float` | `34.0` (`48.0` Farm) | Minimum horizontal separation between members of the same cluster |
| `prey_spawn_weights` | `Array[float]` | `[]` | Optional weights parallel to `organic_entries` (uniform `1.0` fallback) |
| `prey_speed_multiplier` | `float` | `1.0` | Patrol speed multiplier for organic prey in the zone |
| `offscreen_spawn_margin_px` | `float` | `140.0` (`160.0` Farm) | Safety margin outside camera rect for offscreen spawn |
| `recycle_distance_margin_px` | `float` | `350.0` (`400.0` Farm) | Distance margin outside camera rect beyond which `GROUND_PATROL` prey and scrap are recycled |

> **Pureza del núcleo (`ZoneConfig`)**: `backdrop_scene`, las `Texture2D`, los `Color` de presentación y la parametrización de `PreySpawner` (`src/ui/incursion/prey_spawner.gd` dentro de `IncursionZone1.tscn`) viven en `ZoneDefinition` / capa de presentación (`src/data/` y `src/ui/`), sin trasladarse a `ZoneConfig` (`src/core/`). `populate_initial()` garantiza al menos 2 clusters de Biomasa y 1–2 piezas de Chatarra dentro del encuadre inicial de cámara, `PreySpawner` respeta `horizontal_bounded` (`false` en belt-scroller infinito para cubrir todo el recorrido de cámara sin quedar limitado a `80..3760`), los ex-hostiles reclasificados a `PASSIVE_PREY` por escala (ej. Gatos en Escala 2+, Granjeros en Escala 3+) siguen contándose, reciclándose y respawneando de forma pasiva dentro del cupo independiente `target_active_hostiles` con `hostile_min_separation_px`, al evolucionar a Escala 2 asegura la presencia de un Gato pasivo cercano si no hay ninguno próximo, y al finalizar la incursión `IncursionZone1` detiene ataques/spawns conservando en pantalla los sprites y sombras de los hostiles activos hasta reiniciar o salir de la escena.

### Zone 1 (`zone_1_micro_garden`) Entity Table
- **Organic Prey**:
  - `ant_standard.tres`: Tier 1, `INSECT_RODENT`, light resistance (`1.0`), baseline `base_biomass`.
  - `beetle_garden.tres`: Tier 2, `INSECT_RODENT`, moderate resistance (`1.35`), higher `base_biomass`.
  - `worm_garden.tres`: Tier 3, `INSECT_RODENT`, higher resistance (`1.75`), high `base_biomass`, emerges on terrain (`emerges_from_terrain = true`).
- **Inorganic Scrap (`zone_1_micro_garden.tres`)**:
  - `screw_bolt` (Screw), `scrap_pebble` (Pebble — added to Zone 1 catalog), `rusty_nut`, `crushed_can`: light mass (`weight_ratio <= 1.0` or abducible at baseline Scale 1 Suction Power).
- **Active Threat**:
  - `cat_garden.tres`: `is_hostile_threat = true`, `threat_kind = 0` (`LEAPER`), `reclassify_at_scale = 2`, `attack_damage_percent = 25.0`, `base_biomass = 45.0` (awarded once reclassified to passive prey at Scale 2+), telegraph duration, parabolic leap velocity/gravity, cooldown.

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
  - `farmer_shotgun.tres`: `is_hostile_threat = true`, `threat_kind = 1` (`RANGED_BURST`), `reclassify_at_scale = 3`, `attack_damage_percent = 15.0` per pellet, `base_biomass = 260.0` (awarded once reclassified to passive prey at Scale 3+), `pellet_count`, spread angle, upward pellet speed, aim/cocking telegraph duration, reload cooldown.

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
- `DEFAULT_UFO_HIT_RADIUS: float = 52.0` — UFO collision radius matching the 200px saucer visual width for threat and pellet hit detection.
- `threat_controller: ThreatController` — owns active `ThreatState` and `ProjectileState` arrays; stepped with `safe_dt` only when not paused/finished; cleared completely on `finish()`.
- `apply_threat_hit(damage_percent: float) -> Dictionary` — clamps `ufo_integrity_percent` to `[0.0, 100.0]`, resets `abduction_controller.manual_streak = 0`, discounts `pending_biomass` and `pending_scrap` by `abduction_controller.params.hit_loot_discount_fraction` in `BigNumber` (`sub_clamped` / `mul` with `1.0 - fraction`), and triggers `finish(FinishReason.ABORTO_EMERGENCIA)` at most once if `ufo_integrity_percent <= 0.0`.
- `on_scale_level_changed(new_scale: int) -> Array[ThreatState]` & `_convert_reclassified_threats_to_prey()` / `_register_passive_threat_as_prey()` — executed in both `step_frame()` and `on_scale_level_changed()`: when a threat transitions to `PASSIVE_PREY` (`is_hostile = false`) —Cats at `reclassify_at_scale = 2` and Farmers at `reclassify_at_scale = 3`—, it is removed from `threat_controller.threats` and immediately registered as a passive `TerrainEntityState` (`is_hostile_threat = false`, `threat_kind = NONE`) in `abduction_controller` (assigning `CycleState.FREE_FALL` if reclassified mid-leap with `position.y < ground_y` so it lands smoothly), enabling immediate tractor-beam abduction and Biomass credit.

### `GameState` Extensions (`src/core/simulation/game_state.gd`)
- `ZONE_2_FARM: StringName = &"zone_2_farm"`
- `is_zone_unlocked(zone_id: StringName) -> bool` — `true` for Zone 1 always; `true` for Zone 2 when `scale_level >= 2`.
- `get_highest_unlocked_zone() -> StringName` — returns `ZONE_2_FARM` if `scale_level >= 2`, else `ZONE_1_MICRO_GARDEN`.
- `select_zone(zone_id: StringName) -> bool` — validates `is_zone_unlocked(zone_id)` before updating `active_zone`.
