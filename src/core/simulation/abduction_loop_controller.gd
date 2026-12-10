class_name AbductionLoopController
extends RefCounted

const MAX_SUBSTEP_DT: float = 1.0 / 120.0
const LARGE_PREY_SIZE_THRESHOLD: float = 2.0
const BLENDER_MIN_PITCH: float = 0.92
const BLENDER_MAX_PITCH: float = 1.12
const PANIC_OSCILLATION_SPEED_RAD: float = 14.0
const MAX_PANIC_ROTATION_RAD: float = deg_to_rad(15.0)
const PANIC_STRETCH_X: float = 0.88
const PANIC_STRETCH_Y: float = 1.15

var entities: Array[TerrainEntityState] = []
var params: IncursionAbductionParams = IncursionAbductionParams.new()
var polyphony: AbductionPolyphonyTracker = AbductionPolyphonyTracker.new()
var manual_streak: int = 0

var _blender_pitch_step: int = 0
var _pending_unpause_release: bool = false


func set_params(p_params: IncursionAbductionParams) -> void:
	if p_params != null:
		params = p_params


func register_entity(entity: TerrainEntityState) -> void:
	if entity != null:
		entities.append(entity)


func stop_all_vocals() -> AbductionFrameEvents:
	_pending_unpause_release = true
	var events: AbductionFrameEvents = AbductionFrameEvents.new()
	var stopped: Array[Dictionary] = polyphony.stop_all_vocals()
	for entry: Dictionary in stopped:
		events.vocal_stopped.append(entry)
	for entity: TerrainEntityState in entities:
		if entity != null:
			entity.active_voice_slot = -1
	return events


func step(
	dt: float,
	_ufo_pos: Vector2,
	beam_state: TractorBeamState,
	is_paused: bool
) -> AbductionFrameEvents:
	var events: AbductionFrameEvents = AbductionFrameEvents.new()
	if is_paused or beam_state == null:
		if is_paused:
			_pending_unpause_release = true
		return events

	var release_after_pause: bool = _pending_unpause_release
	_pending_unpause_release = false
	var safe_dt: float = _sanitize_dt(dt)
	polyphony.step_timers(safe_dt)
	var hatch_origin: Vector2 = beam_state.hatch_world_origin
	var capture_radius: float = _sanitize_non_negative(params.hatch_capture_radius)
	var vocal_threshold: float = _sanitize_non_negative(params.liftoff_vocal_threshold_px)

	for entity: TerrainEntityState in entities:
		if entity == null or not entity.is_active or entity.config == null:
			continue
		if entity.cycle_state != TerrainEntityState.CycleState.ABDUCTING:
			if entity.active_voice_slot != -1:
				var freed_slot: int = polyphony.release_voice(entity.entity_id)
				entity.active_voice_slot = -1
				if freed_slot >= 0:
					events.vocal_stopped.append(
						{"entity_id": entity.entity_id, "slot_index": freed_slot}
					)
			if entity.cycle_state == TerrainEntityState.CycleState.GROUND_PATROL:
				entity.visual_rotation_rad = 0.0
				entity.visual_scale = Vector2.ONE
			continue

		if not beam_state.is_suction_enabled():
			if entity.active_voice_slot != -1:
				var freed_on_beam_off: int = polyphony.release_voice(entity.entity_id)
				entity.active_voice_slot = -1
				if freed_on_beam_off >= 0:
					events.vocal_stopped.append(
						{"entity_id": entity.entity_id, "slot_index": freed_on_beam_off}
					)
			if release_after_pause:
				entity.cycle_state = TerrainEntityState.CycleState.FREE_FALL
				events.released_entity_ids.append(entity.entity_id)
			continue

		var prev_pos: Vector2 = entity.position
		var next_pos: Vector2 = entity.position + (entity.velocity * safe_dt)
		var dist_to_hatch: float = _distance_point_to_segment(hatch_origin, prev_pos, next_pos)
		if dist_to_hatch <= capture_radius:
			_capture_entity(entity, events)
			continue

		entity.panic_phase_rad += safe_dt * PANIC_OSCILLATION_SPEED_RAD
		entity.visual_rotation_rad = sin(entity.panic_phase_rad) * MAX_PANIC_ROTATION_RAD
		entity.visual_scale = Vector2(PANIC_STRETCH_X, PANIC_STRETCH_Y)

		var height_above_ground: float = entity.ground_y - entity.position.y
		if height_above_ground >= vocal_threshold and entity.active_voice_slot == -1:
			var acquired: Dictionary = polyphony.try_acquire_voice(
				entity.entity_id, int(entity.config.species_category)
			)
			if not acquired.is_empty():
				var slot_var: Variant = acquired.get("slot_index", -1)
				if slot_var is int:
					entity.active_voice_slot = slot_var
				events.vocal_started.append(acquired)

	return events


func _capture_entity(entity: TerrainEntityState, events: AbductionFrameEvents) -> void:
	var freed_slot: int = polyphony.release_voice(entity.entity_id)
	if freed_slot >= 0:
		events.vocal_stopped.append({"entity_id": entity.entity_id, "slot_index": freed_slot})

	entity.cycle_state = TerrainEntityState.CycleState.PROCESSED
	entity.is_active = false
	entity.velocity = Vector2.ZERO
	entity.is_overloaded = false
	entity.active_voice_slot = -1

	var reward: BigNumber = _compute_biomass_reward(entity.config)
	var size_mult: float = _sanitize_non_negative(entity.config.size_multiplier)
	manual_streak += 1

	events.captured_events.append(
		{
			"entity_id": entity.entity_id,
			"reward": reward,
			"reward_display": reward.format_display(),
			"world_pos": entity.position,
			"size_multiplier": size_mult,
			"is_large": size_mult >= LARGE_PREY_SIZE_THRESHOLD,
		}
	)
	if polyphony.try_acquire_blender_layer():
		events.blender_bursts.append(
			{
				"pitch_scale": _next_blender_pitch(),
				"size_multiplier": size_mult,
			}
		)


func _compute_biomass_reward(cfg: EntitySpeciesConfig) -> BigNumber:
	if cfg == null or cfg.base_biomass == null:
		return BigNumber.zero()
	var after_size: BigNumber = cfg.base_biomass.mul_scalar(cfg.size_multiplier)
	if after_size == null:
		return BigNumber.zero()
	var after_metabolism: BigNumber = after_size.mul_scalar(params.metabolism_multiplier)
	if after_metabolism == null:
		return BigNumber.zero()
	return after_metabolism


func _next_blender_pitch() -> float:
	var t: float = float(_blender_pitch_step % 5) / 4.0
	_blender_pitch_step += 1
	return lerpf(BLENDER_MIN_PITCH, BLENDER_MAX_PITCH, t)


static func _distance_point_to_segment(point: Vector2, seg_a: Vector2, seg_b: Vector2) -> float:
	var ab: Vector2 = seg_b - seg_a
	var ab_len_sq: float = ab.length_squared()
	if ab_len_sq <= 0.000001:
		return point.distance_to(seg_a)
	var t: float = clampf((point - seg_a).dot(ab) / ab_len_sq, 0.0, 1.0)
	var closest: Vector2 = seg_a + (ab * t)
	return point.distance_to(closest)


static func _sanitize_dt(dt: float) -> float:
	if is_nan(dt) or is_inf(dt) or dt < 0.0:
		return 0.0
	return dt


static func _sanitize_non_negative(value: float) -> float:
	if is_nan(value) or is_inf(value) or value < 0.0:
		return 0.0
	return value
