# Interface Contracts - Feature 003: Abduction Loop & Base HUD
# Pure RefCounted interfaces (no Node/SceneTree dependencies)

## IHatchCaptureResolver
**Location**: `src/core/simulation/interfaces/ihatch_capture_resolver.gd`

```gdscript
class_name IHatchCaptureResolver
extends RefCounted

## Determines if an entity at entity_pos is captured by hatch at hatch_center
## @param entity_pos Global position of entity
## @param hatch_center Global position of hatch center
## @return true if distance ≤ capture_radius (default 24px)
func is_captured(entity_pos: Vector2, hatch_center: Vector2) -> bool:
	pass
```

## IBiomassRewardCalculator
**Location**: `src/core/economy/interfaces/ibiomass_reward_calculator.gd`

```gdscript
class_name IBiomassRewardCalculator
extends RefCounted

## Computes biomass reward for an entity
## @param base_biomass Base biomass from OrganicEntityDefinition (BigNumber, >0)
## @param size_multiplier Size multiplier from entity (float, >0)
## @param weight_ratio Weight/metabolism ratio (float, >0)
## @return BigNumber reward (normalized, finite, positive) or null if invalid inputs
func compute(base_biomass: BigNumber, size_multiplier: float, weight_ratio: float) -> BigNumber:
	pass
```

## IMagnitudeFormatter
**Location**: `src/core/math/interfaces/imagnitude_formatter.gd`

```gdscript
class_name IMagnitudeFormatter
extends RefCounted

## Formats a numeric value for display with K/M suffix and one decimal place
## @param value Numeric biomass value (float)
## @return Formatted string: "1.0K", "2.5M", "123.4", etc.
func format(value: float) -> String:
	pass
```

## IGroundEntitySpawner
**Location**: `src/core/simulation/interfaces/iground_entity_spawner.gd`

```gdscript
class_name IGroundEntitySpawner
extends RefCounted

## Attempts to spawn new ground entities based on elapsed time
## @param dt Delta time in seconds (fixed tick)
## @return Array of newly spawned OrganicEntityState instances
func spawn(dt: float) -> Array[OrganicEntityState]:
	pass

## Updates all active ground entities (movement, bounds checking)
## @param dt Delta time in seconds (fixed tick)
func update_active(dt: float) -> void:
	pass

## Gets current count of active ground entities
## @return Number of active entities
func get_active_count() -> int:
	pass

## Gets maximum allowed active entities
## @return Max active from definition
func get_max_active() -> int:
	pass

## Sets the spawn zone bounds (beam cone vicinity)
## @param bounds Rect2 defining valid spawn area
func set_zone_bounds(bounds: Rect2) -> void:
	pass
```

## IOrganicEntityState
**Location**: `src/core/simulation/interfaces/iorganic_entity_state.gd`

```gdscript
class_name IOrganicEntityState
extends RefCounted

## Unique entity identifier
var id: StringName

## Current world position
var position: Vector2

## Current velocity vector
var velocity: Vector2

## Visual/physical size multiplier
var size_multiplier: float

## Mass ratio affecting physics
var weight_ratio: float

## Base biomass value (BigNumber)
var base_biomass: BigNumber

## Current entity state
var state: EntityState

## Whether biomass has been awarded
var processed: bool

enum EntityState { GROUND, ABDUCTING, FALLING, PROCESSED }

## Applies lateral centering force when below speed threshold
## @param dt Delta time
## @param beam_center_x X coordinate of beam center
## @param max_speed Threshold speed (380 px/s = 50% of BASE_KEYBOARD_MAX_SPEED)
func apply_centering_force(dt: float, beam_center_x: float, max_speed: float) -> void:
	pass

## Transitions to abducting state
func begin_abduction() -> void:
	pass

## Transitions to falling state (released from beam)
## @param release_velocity Initial fall velocity
func begin_fall(release_velocity: Vector2) -> void:
	pass

## Transitions to processed state
func mark_processed() -> void:
	pass
```

## IIncursionController
**Location**: `src/core/simulation/interfaces/iincursion_controller.gd`

```gdscript
class_name IIncursionController
extends RefCounted

## Starts a new incursion session
func start_incursion(duration: float, zone: int) -> void:
	pass

## Updates incursion simulation (fixed tick)
## @param dt Delta time in seconds
func update(dt: float) -> void:
	pass

## Attempts to abduct entity at position
## @param entity_id Entity to abduct
## @return true if abduction successful
func try_abduct(entity_id: StringName) -> bool:
	pass

## Releases entity from beam
## @param entity_id Entity to release
func release_entity(entity_id: StringName) -> void:
	pass

## Checks if incursion has finished
## @return true if time expired or overload
func is_finished() -> bool:
	pass

## Gets remaining incursion time
## @return Seconds remaining
func get_remaining_time() -> float:
	pass

## Gets current overload state
## @return true if overloaded
func is_overloaded() -> bool:
	pass
```

## ISfxManager
**Location**: `src/core/audio/interfaces/isfx_manager.gd`

```gdscript
class_name ISfxManager
extends RefCounted

## Plays a sound effect with pitch variation
## @param sound_name Sound identifier
## @param pitch_variance Random pitch variance (default 0.1)
## @return true if played (under 4-voice polyphony limit)
func play(sound_name: StringName, pitch_variance: float = 0.1) -> bool:
	pass

## Stops a sound effect
## @param sound_name Sound identifier
func stop(sound_name: StringName) -> void:
	pass

## Gets current active voice count
## @return Number of playing voices (max 4)
func get_active_voice_count() -> int:
	pass
```

## Contract Validation Rules

1. **All BigNumber operations**: Must reject NaN, INF, negative values; return normalized results
2. **Fixed tick simulation**: All `update`/`spawn` methods receive `dt` = FIXED_TICK_SECONDS (0.05-0.1s)
3. **Frame delta cap**: MAX_FRAME_DELTA enforced at caller level (not in interfaces)
4. **Determinism**: All random operations use seeded RandomNumberGenerator
5. **Priority rule**: incursion_finished takes priority over entity_processed in same tick
6. **Hatch capture**: Circular radius 24px, lateral centering only below 380 px/s
7. **SFX polyphony**: Maximum 4 simultaneous voices with pitch variation