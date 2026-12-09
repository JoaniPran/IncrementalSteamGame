# GameSession Typed Signal Contracts
# Location: src/core/session/game_session_signals.gd (as typed signal declarations)

## Entity Lifecycle Signals

```gdscript
# Emitted when a ground entity enters beam detection range
signal entity_detected(entity_id: StringName, entity_type: StringName, position: Vector2)

# Emitted when entity begins abduction (beam capture)
signal entity_abducted(entity_id: StringName, entity_type: StringName)

# Emitted when entity is released from beam (free fall)
signal entity_released(entity_id: StringName, entity_type: StringName, position: Vector2, velocity: Vector2)

# Emitted when entity reaches hatch and is processed for biomass
# biomass_amount is a BigNumber (normalized, finite, positive)
signal entity_processed(entity_id: StringName, entity_type: StringName, biomass_amount: BigNumber)

# Emitted when beam overload begins (too many entities)
signal overload_started(entity_id: StringName)

# Emitted when beam overload clears
signal overload_cleared()

# Emitted when incursion ends - takes priority over entity_processed in same tick
signal incursion_finished(final_biomass: BigNumber, entities_processed: int, duration: float)
```

## Ground Entity Spawner Signals

```gdscript
# Emitted when new ground entities are spawned
signal ground_entities_spawned(new_entities: Array[OrganicEntityState])

# Emitted when ground entity count changes
signal ground_entity_count_changed(current_count: int, max_active: int)
```

## HUD Update Signals

```gdscript
# Biomass display update (formatted string with K/M suffix, one decimal)
signal biomass_display_updated(formatted_biomass: String)

# Beam status update
signal beam_status_updated(is_active: bool, overload: bool, entities_in_beam: int)

# Incursion timer update
signal incursion_timer_updated(remaining_seconds: float)

# Zone indicator update (Zone 1: ants, Zone 2: chickens, Zone 3: cows)
signal zone_indicator_updated(active_zone: int, zone_name: String)
```

## SFX Signals

```gdscript
# Request SFX playback with pitch variation (max 4 simultaneous voices)
signal sfx_requested(sound_name: StringName, pitch_variance: float = 0.1)

# Request SFX stop
signal sfx_stopped(sound_name: StringName)
```