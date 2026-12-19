class_name ResidualBatchController
extends RefCounted

const DEFAULT_BATCH_SIZE: int = 8
const DEFAULT_RECYCLE_DISTANCE_SCREENS: float = 2.0
const DEFAULT_MAX_SIMULTANEOUS: int = 4
const DEFAULT_RESPAWN_INTERVAL_SECONDS: float = 5.0
const DEFAULT_RESIDUAL_VISUAL_RATIO: float = 0.25
const FIXED_SUBSTEP_SECONDS: float = 1.0 / 120.0
const SUBSTEP_EPSILON: float = 1e-6
const DEFAULT_GROUND_Y: float = 820.0
const DEFAULT_PATROL_HALF_SPAN: float = 120.0
const RECYCLE_EDGE_OFFSET_PX: float = 40.0

var max_simultaneous: int = DEFAULT_MAX_SIMULTANEOUS
var batch_size: int = DEFAULT_BATCH_SIZE
var respawn_interval_seconds: float = DEFAULT_RESPAWN_INTERVAL_SECONDS
var source_organic_configs: Array[EntitySpeciesConfig] = []
var source_inorganic_configs: Array[EntitySpeciesConfig] = []
var origin_scale_tier: int = 1
var active_scale_tier: int = 1
var _respawn_timer: float = 0.0
var _substep_accumulator: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _tracked_entities: Array[TerrainEntityState] = []
var _active_spawned_count: int = 0
var _spawn_seq: int = 0


func configure(prev_scale: int, prev_zone: ZoneConfig, active_scale: int) -> void:
	origin_scale_tier = clampi(prev_scale, 1, 4)
	active_scale_tier = clampi(active_scale, 1, 4)
	source_organic_configs.clear()
	source_inorganic_configs.clear()
	_respawn_timer = 0.0
	_substep_accumulator = 0.0
	_active_spawned_count = 0

	if prev_zone != null:
		var max_inorg_var: Variant = prev_zone.get(&"max_simultaneous_inorganics")
		if max_inorg_var == null and prev_zone.inorganic_catalog != null:
			max_inorg_var = prev_zone.inorganic_catalog.get(&"max_simultaneous_inorganics")
		if max_inorg_var is int:
			var max_inorg: int = max_inorg_var
			max_simultaneous = maxi(max_inorg, 1)
		else:
			max_simultaneous = DEFAULT_MAX_SIMULTANEOUS

		var respawn_var: Variant = prev_zone.get(&"inorganic_respawn_interval_seconds")
		if respawn_var == null and prev_zone.inorganic_catalog != null:
			respawn_var = prev_zone.inorganic_catalog.get(&"respawn_interval_seconds")
		var respawn_val: float = DEFAULT_RESPAWN_INTERVAL_SECONDS
		if respawn_var is float:
			respawn_val = respawn_var
		elif respawn_var is int:
			var respawn_int: int = respawn_var
			respawn_val = float(respawn_int)
		if _is_finite(respawn_val) and respawn_val > 0.0:
			respawn_interval_seconds = respawn_val
		else:
			respawn_interval_seconds = DEFAULT_RESPAWN_INTERVAL_SECONDS

		var org_list: Variant = prev_zone.get(&"organic_species")
		if org_list is Array:
			var org_arr: Array = org_list
			if not org_arr.is_empty():
				_append_species_configs(source_organic_configs, org_arr)
		if source_organic_configs.is_empty():
			for cfg: EntitySpeciesConfig in prev_zone.organic_configs:
				if cfg != null:
					source_organic_configs.append(cfg)

		var inorg_list: Variant = prev_zone.get(&"inorganic_species")
		if inorg_list is Array:
			var inorg_arr: Array = inorg_list
			_append_species_configs(source_inorganic_configs, inorg_arr)
		elif prev_zone.inorganic_catalog != null:
			var entries_var: Variant = prev_zone.inorganic_catalog.get(&"entries")
			if entries_var is Array:
				var entries_arr: Array = entries_var
				_append_species_configs(source_inorganic_configs, entries_arr)
	else:
		max_simultaneous = DEFAULT_MAX_SIMULTANEOUS
		respawn_interval_seconds = DEFAULT_RESPAWN_INTERVAL_SECONDS

	batch_size = clampi(batch_size, 1, DEFAULT_BATCH_SIZE)


func retain_as_residual(entities: Array) -> int:
	var marked: int = 0
	for item: Variant in entities:
		if not (item is TerrainEntityState):
			continue
		var entity: TerrainEntityState = item
		if (
			entity.cycle_state == TerrainEntityState.CycleState.PROCESSED
			or entity.cycle_state == TerrainEntityState.CycleState.PURGED
			or entity.cycle_state == TerrainEntityState.CycleState.ABDUCTING
		):
			continue
		entity.is_residual = true
		entity.origin_scale_tier = origin_scale_tier
		entity.residual_visual_ratio = DEFAULT_RESIDUAL_VISUAL_RATIO
		if not _tracked_entities.has(entity):
			_tracked_entities.append(entity)
		marked += 1
	return marked


func step(
	delta: float,
	is_paused: bool,
	camera_x: float,
	visible_half_width: float,
	active: bool,
) -> ResidualFrameEvents:
	var events: ResidualFrameEvents = ResidualFrameEvents.new()
	if is_paused or not active:
		return events
	if not _is_finite(delta) or delta <= 0.0:
		return events
	if not _is_finite(camera_x) or not _is_finite(visible_half_width) or visible_half_width <= 0.0:
		return events

	var safe_dt: float = minf(delta, SimulationEngine.MAX_FRAME_DELTA)
	_substep_accumulator += safe_dt
	while _substep_accumulator + SUBSTEP_EPSILON >= FIXED_SUBSTEP_SECONDS:
		_substep_accumulator = maxf(_substep_accumulator - FIXED_SUBSTEP_SECONDS, 0.0)
		_respawn_timer += FIXED_SUBSTEP_SECONDS
		if _respawn_timer + SUBSTEP_EPSILON >= respawn_interval_seconds:
			_respawn_timer = maxf(_respawn_timer - respawn_interval_seconds, 0.0)
			_emit_spawn_batch(events, camera_x, visible_half_width)

	var recycle_dist: float = visible_half_width * (1.0 + DEFAULT_RECYCLE_DISTANCE_SCREENS)
	var min_x: float = camera_x - recycle_dist
	var max_x: float = camera_x + recycle_dist
	for entity: TerrainEntityState in _tracked_entities:
		if (
			entity.cycle_state == TerrainEntityState.CycleState.PURGED
			or entity.cycle_state == TerrainEntityState.CycleState.PROCESSED
			or entity.cycle_state == TerrainEntityState.CycleState.ABDUCTING
		):
			continue
		if entity.position.x < min_x:
			entity.position.x = camera_x + visible_half_width + RECYCLE_EDGE_OFFSET_PX
			events.recycled.append(entity.entity_id)
		elif entity.position.x > max_x:
			entity.position.x = camera_x - visible_half_width - RECYCLE_EDGE_OFFSET_PX
			events.recycled.append(entity.entity_id)

	return events


func purge_older_than(active_scale: int) -> Array[StringName]:
	var purged_ids: Array[StringName] = []
	var threshold: int = active_scale - 2
	var remaining: Array[TerrainEntityState] = []
	for entity: TerrainEntityState in _tracked_entities:
		if entity.origin_scale_tier <= threshold:
			entity.cycle_state = TerrainEntityState.CycleState.PURGED
			purged_ids.append(entity.entity_id)
		else:
			remaining.append(entity)
	_tracked_entities = remaining
	if origin_scale_tier <= threshold:
		_active_spawned_count = 0
	return purged_ids


func _emit_spawn_batch(
	events: ResidualFrameEvents, camera_x: float, visible_half_width: float
) -> void:
	var pool: Array[EntitySpeciesConfig] = _combined_source_pool()
	if pool.is_empty():
		return

	var current_active: int = _count_active_tracked() + _active_spawned_count
	var available_slots: int = maxi(max_simultaneous - current_active, 0)
	if available_slots <= 0:
		return

	var count_to_spawn: int = mini(available_slots, clampi(batch_size, 1, DEFAULT_BATCH_SIZE))
	for _i: int in range(count_to_spawn):
		var pick_idx: int = _rng.randi_range(0, pool.size() - 1)
		var cfg: EntitySpeciesConfig = pool[pick_idx]
		var offset_x: float = _rng.randf_range(-visible_half_width, visible_half_width)
		var world_x: float = camera_x + offset_x
		_spawn_seq += 1
		var entry: Dictionary = {
			"species_id": cfg.species_id,
			"config": cfg,
			"world_x": world_x,
			"ground_y": DEFAULT_GROUND_Y,
			"patrol_min_x": world_x - DEFAULT_PATROL_HALF_SPAN,
			"patrol_max_x": world_x + DEFAULT_PATROL_HALF_SPAN,
			"origin_scale_tier": origin_scale_tier,
			"residual_visual_ratio": DEFAULT_RESIDUAL_VISUAL_RATIO,
		}
		events.spawn_batch.append(entry)
		_active_spawned_count += 1


func _combined_source_pool() -> Array[EntitySpeciesConfig]:
	var pool: Array[EntitySpeciesConfig] = []
	for cfg: EntitySpeciesConfig in source_organic_configs:
		pool.append(cfg)
	for cfg: EntitySpeciesConfig in source_inorganic_configs:
		pool.append(cfg)
	return pool


func _count_active_tracked() -> int:
	var count: int = 0
	for entity: TerrainEntityState in _tracked_entities:
		if (
			entity.cycle_state != TerrainEntityState.CycleState.PURGED
			and entity.cycle_state != TerrainEntityState.CycleState.PROCESSED
		):
			count += 1
	return count


static func _append_species_configs(
	target: Array[EntitySpeciesConfig], source: Array
) -> void:
	for item: Variant in source:
		if item is EntitySpeciesConfig:
			var cfg: EntitySpeciesConfig = item
			target.append(cfg)
		elif item is Object:
			var obj: Object = item
			if obj.has_method(&"to_config"):
				var cfg_var: Variant = obj.call(&"to_config")
				if cfg_var is EntitySpeciesConfig:
					var cfg: EntitySpeciesConfig = cfg_var
					target.append(cfg)


static func _is_finite(value: float) -> bool:
	return not is_nan(value) and not is_inf(value)
