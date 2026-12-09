# Data Model - Feature 003: Abduction Loop & Base HUD

## Entities

### OrganicEntityDefinition (Resource - static data)
**Location**: `src/data/organic_entity_definition.gd`

| Field | Type | Constraints | Description |
|-------|------|-------------|-------------|
| `base_biomass` | `BigNumber` | Required, > 0, no NaN/INF | Base biomass value for this entity type |
| `size_multiplier` | `float` | Required, > 0.0 | Visual/physical size scaling factor |
| `weight_ratio` | `float` | Required, > 0.0 | Mass ratio affecting abduction physics |
| `entity_type` | `StringName` | Required, unique | Type identifier (e.g., "chicken", "cow", "ant") |

### GroundEntitySpawnerDefinition (Resource - static data)
**Location**: `src/data/ground_entity_spawner_definition.gd`

| Field | Type | Constraints | Description |
|-------|------|-------------|-------------|
| `spawn_interval` | `float` | Required, > 0.0, default 2.0 | Seconds between spawn attempts |
| `max_active` | `int` | Required, ≥ 1, default 50 | Maximum concurrent ground entities |
| `spawn_radius` | `float` | Required, > 0.0, default 200.0 | Radius around beam cone boundary for spawns |
| `velocity_variance` | `float` | Required, ≥ 0.0, default 50.0 | Random velocity variance for spawned entities |
| `entity_type` | `StringName` | Required | Entity type to spawn (references OrganicEntityDefinition) |

### OrganicEntityState (RefCounted - runtime state)
**Location**: `src/core/simulation/organic_entity_state.gd`

| Field | Type | Constraints | Description |
|-------|------|-------------|-------------|
| `id` | `StringName` | Required, unique | Unique entity instance ID |
| `position` | `Vector2` | Required | Current world position |
| `velocity` | `Vector2` | Required | Current velocity vector |
| `size_multiplier` | `float` | Required, > 0.0 | From definition |
| `weight_ratio` | `float` | Required, > 0.0 | From definition |
| `base_biomass` | `BigNumber` | Required, > 0 | From definition |
| `state` | `EntityState` | Required | Enum: GROUND, ABDUCTING, FALLING, PROCESSED |
| `processed` | `bool` | Default false | Whether biomass has been awarded |

```gdscript
enum EntityState { GROUND, ABDUCTING, FALLING, PROCESSED }
```

### GroundEntitySpawner (RefCounted - runtime simulation)
**Location**: `src/core/simulation/ground_entity_spawner.gd`

| Field | Type | Constraints | Description |
|-------|------|-------------|-------------|
| `spawner_definition` | `GroundEntitySpawnerDefinition` | Required | Static configuration |
| `active_entities` | `Array[OrganicEntityState]` | Default [] | Currently spawned entities |
| `timer` | `float` | Default 0.0 | Accumulated time since last spawn |
| `zone_bounds` | `Rect2` | Required | Spawn zone boundaries (beam cone vicinity) |
| `rng` | `RandomNumberGenerator` | Required | Seeded RNG for determinism |

### HatchCaptureResolver (RefCounted - pure logic)
**Location**: `src/core/simulation/hatch_capture_resolver.gd`

| Field | Type | Constraints | Description |
|-------|------|-------------|-------------|
| `capture_radius` | `float` | Default 24.0 px | Circular capture radius |

### BiomassRewardCalculator (RefCounted - pure logic)
**Location**: `src/core/economy/biomass_reward_calculator.gd`

| Field | Type | Constraints | Description |
|-------|------|-------------|-------------|
| (stateless) | | | Pure function: `compute(base: BigNumber, size: float, metabolism: float) -> BigNumber` |

### MagnitudeFormatter (RefCounted - pure logic)
**Location**: `src/core/math/magnitude_formatter.gd`

| Field | Type | Constraints | Description |
|-------|------|-------------|-------------|
| (stateless) | | | Pure function: `format(value: float) -> String` (K/M, one decimal) |

## Relationships

```
GroundEntitySpawnerDefinition (1) ── spawns ──> (N) OrganicEntityDefinition
GroundEntitySpawner (1) ── manages ──> (N) OrganicEntityState
OrganicEntityState (N) ── references ──> (1) OrganicEntityDefinition
HatchCaptureResolver ── processes ──> OrganicEntityState
BiomassRewardCalculator ── computes reward for ──> OrganicEntityState
```

## Constraints & Invariants

1. **Biomass Integrity**: All `BigNumber` values must be normalized, finite, positive (no NaN/INF/negative)
2. **Spawn Limits**: `GroundEntitySpawner.active_entities.size() ≤ spawner_definition.max_active`
3. **Spawn Zone**: Entities spawn within `spawn_radius` of beam cone boundary, inside `zone_bounds`
4. **State Machine**: `OrganicEntityState.state` transitions: GROUND → ABDUCTING → (FALLING | PROCESSED)
5. **Incursion Priority**: In same simulation step, `incursion_finished` takes priority over hatch contact
6. **Velocity Cap**: Ground entity velocity variance bounded by `velocity_variance`
7. **Determinism**: All spawning uses seeded `RandomNumberGenerator` for reproducibility