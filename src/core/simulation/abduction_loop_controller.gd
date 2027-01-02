class_name AbductionLoopController
extends RefCounted

const MAX_SUBSTEP_DT: float = 1.0 / 120.0
const LARGE_PREY_SIZE_THRESHOLD: float = 2.0
const BLENDER_MIN_PITCH: float = 0.92
const BLENDER_MAX_PITCH: float = 1.12
const PANIC_OSCILLATION_SPEED_RAD: float = 14.0
const OVERLOAD_SHAKE_SPEED_RAD: float = 45.0
const MAX_PANIC_ROTATION_RAD: float = deg_to_rad(15.0)
const PANIC_STRETCH_X: float = 0.88
const PANIC_STRETCH_Y: float = 1.15
const INORGANIC_SWAY_SPEED_RAD: float = 4.5
const MAX_INORGANIC_SWAY_RAD: float = 0.10
const INORGANIC_LIFT_SPEED_MULT: float = 0.65
const INORGANIC_GRAVITY_MULT: float = 1.45
const SHAKE_DECAY_RATE: float = 10.0
const SHAKE_BASE_AMPLITUDE: float = 4.0
const SHAKE_MAX_AMPLITUDE: float = 18.0

var entities: Array[TerrainEntityState] = []
var params: IncursionAbductionParams = IncursionAbductionParams.new()
var polyphony: AbductionPolyphonyTracker = AbductionPolyphonyTracker.new()
var manual_streak: int = 0

var _blender_pitch_step: int = 0
var _pending_unpause_release: bool = false
var _shake_amplitude: float = 0.0


func set_params(p_params: IncursionAbductionParams) -> void:
	if p_params != null:
		params = p_params


func register_entity(entity: TerrainEntityState) -> void:
	if entity != null:
		entities.append(entity)


func has_active_abduction() -> bool:
	for entity: TerrainEntityState in entities:
		if (
			entity != null
			and entity.is_active
			and entity.cycle_state == TerrainEntityState.CycleState.ABDUCTING
		):
			return true
	return false


func get_shake_amplitude() -> float:
	return _shake_amplitude


func stop_all_vocals() -> AbductionFrameEvents:
	_pending_unpause_release = true
	var events: AbductionFrameEvents = AbductionFrameEvents.new()
	var stopped: Array[Dictionary] = polyphony.stop_all_vocals()
	for entry: Dictionary in stopped:
		events.vocal_stopped.append(entry)
	var stopped_tension: Array[Dictionary] = polyphony.stop_all_magnetic_tension()
	for entry: Dictionary in stopped_tension:
		events.magnetic_tension_stopped.append(entry)
	for entity: TerrainEntityState in entities:
		if entity != null:
			entity.active_voice_slot = -1
			entity.active_tension_slot = -1
	return events


func step(
	dt: float, _ufo_pos: Vector2, beam_state: TractorBeamState, is_paused: bool
) -> AbductionFrameEvents:
	var events: AbductionFrameEvents = AbductionFrameEvents.new()
	if is_paused or beam_state == null:
		if is_paused:
			_pending_unpause_release = true
		return events

	_pending_unpause_release = false
	var safe_dt: float = minf(_sanitize_dt(dt), SimulationEngine.MAX_FRAME_DELTA)
	polyphony.step_timers(safe_dt)
	_shake_amplitude = maxf(0.0, _shake_amplitude * exp(-SHAKE_DECAY_RATE * safe_dt))

	var substeps: int = 1 if safe_dt <= 0.0 else maxi(1, int(ceilf(safe_dt / MAX_SUBSTEP_DT)))
	var sub_dt: float = safe_dt / float(substeps)
	var any_overloaded: bool = false

	for _step_idx: int in range(substeps):
		var substep_overloaded: bool = _step_substep(sub_dt, beam_state, events)
		if substep_overloaded:
			any_overloaded = true

	beam_state.is_overloaded = any_overloaded
	events.beam_overloaded = any_overloaded
	_update_beam_color_state(beam_state)
	return events


func _step_substep(
	sub_dt: float, beam_state: TractorBeamState, events: AbductionFrameEvents
) -> bool:
	var hatch_origin: Vector2 = beam_state.hatch_world_origin
	var beam_dir: Vector2 = beam_state.beam_direction
	var beam_enabled: bool = beam_state.is_suction_enabled()
	var capture_radius: float = _sanitize_non_negative(params.hatch_capture_radius)
	var vocal_threshold: float = _sanitize_non_negative(params.liftoff_vocal_threshold_px)
	var any_overloaded: bool = false
	beam_state.has_overloaded_inorganic = false

	var active_abducting_count: int = 0
	var processed_ids: Dictionary = {}

	# Phase 1: resolve existing ABDUCTING entities first (completions/exits free slots in this tick,
	# remaining valid entities retain their slot without eviction).
	for entity: TerrainEntityState in entities:
		if (
			entity == null
			or not entity.is_active
			or entity.config == null
			or entity.cycle_state != TerrainEntityState.CycleState.ABDUCTING
		):
			continue
		processed_ids[entity.get_instance_id()] = true
		var is_inorganic: bool = entity.is_inorganic()
		if (not entity.config.is_organic and not is_inorganic) or entity.config.is_hostile_threat:
			entity.is_overloaded = false
			entity.overload_shake_phase = 0.0
			entity.cycle_state = TerrainEntityState.CycleState.GROUND_PATROL
			_step_ground_patrol(entity, sub_dt)
			continue
		var body_radius: float = _body_radius_for_entity(entity)
		var capture_reach: float = capture_radius + _body_height_for_entity(entity)
		var in_beam: bool = beam_enabled and _within_ground_ellipse(entity, beam_state, body_radius)
		var is_heavy: bool = SuctionPenalty.is_overloaded(
			entity.config.weight_ratio, params.max_weight_capacity
		)
		if (
			beam_enabled
			and not is_heavy
			and entity.position.distance_to(hatch_origin) <= capture_reach
		):
			entity.position = hatch_origin
			_capture_entity(entity, events)
			continue
		if not beam_enabled or not in_beam or is_heavy:
			_release_entity_to_free_fall(entity, events)
			_step_free_fall(entity, sub_dt, events)
			continue
		var suction_eff: float = beam_state.get_suction_effectiveness_at(
			entity.position, params.min_suction_effectiveness, body_radius
		)
		if _step_abducting_entity(
			entity,
			sub_dt,
			beam_state,
			body_radius,
			hatch_origin,
			beam_dir,
			capture_reach,
			vocal_threshold,
			suction_eff,
			events
		):
			active_abducting_count += 1

	# Phase 2: evaluate non-ABDUCTING entities, gather eligible candidates inside the X+Z ellipse.
	var candidates: Array[Dictionary] = []
	for entity: TerrainEntityState in entities:
		if entity == null or not entity.is_active or entity.config == null:
			continue
		if processed_ids.has(entity.get_instance_id()):
			continue
		var is_inorganic: bool = entity.is_inorganic()
		if (not entity.config.is_organic and not is_inorganic) or entity.config.is_hostile_threat:
			entity.is_overloaded = false
			entity.overload_shake_phase = 0.0
			entity.cycle_state = TerrainEntityState.CycleState.GROUND_PATROL
			_step_ground_patrol(entity, sub_dt)
			continue

		_release_entity_voice(entity, events)
		_release_entity_tension(entity, events)

		var body_radius: float = _body_radius_for_entity(entity)
		var capture_reach: float = capture_radius + _body_height_for_entity(entity)
		var in_beam: bool = beam_enabled and _within_ground_ellipse(entity, beam_state, body_radius)
		var is_heavy: bool = SuctionPenalty.is_overloaded(
			entity.config.weight_ratio, params.max_weight_capacity
		)

		if entity.cycle_state == TerrainEntityState.CycleState.GROUND_PATROL:
			if in_beam and is_heavy:
				entity.is_overloaded = true
				entity.overload_shake_phase += sub_dt * OVERLOAD_SHAKE_SPEED_RAD
				entity.velocity = Vector2.ZERO
				entity.position.y = entity.ground_y
				any_overloaded = true
				if is_inorganic:
					beam_state.has_overloaded_inorganic = true
				continue
			entity.is_overloaded = false
			entity.overload_shake_phase = 0.0
			if in_beam and not is_heavy:
				(
					candidates
					. append(
						{
							"entity": entity,
							"dist_sq": _ground_ellipse_dist_sq(entity, beam_state, body_radius),
							"id": String(entity.entity_id),
							"body_radius": body_radius,
							"capture_reach": capture_reach,
						}
					)
				)
			else:
				_step_ground_patrol(entity, sub_dt)
			continue

		if entity.cycle_state == TerrainEntityState.CycleState.FREE_FALL:
			entity.is_overloaded = false
			entity.overload_shake_phase = 0.0
			var near_hatch: bool = (
				beam_enabled
				and entity.position.distance_to(hatch_origin) <= capture_reach
				and (
					absf(entity.position.x - hatch_origin.x)
					<= (beam_state.top_width * 0.5) + maxf(body_radius, 0.0)
				)
			)
			if (in_beam or near_hatch) and not is_heavy:
				(
					candidates
					. append(
						{
							"entity": entity,
							"dist_sq": _ground_ellipse_dist_sq(entity, beam_state, body_radius),
							"id": String(entity.entity_id),
							"body_radius": body_radius,
							"capture_reach": capture_reach,
						}
					)
				)
			else:
				_step_free_fall(entity, sub_dt, events)

	# Phase 3: assign free slots deterministically (lowest ellipse dist_sq, tie-break entity_id).
	var max_targets: int = maxi(params.max_simultaneous_targets, 1)
	var free_slots: int = maxi(0, max_targets - active_abducting_count)
	if candidates.size() > 1:
		candidates.sort_custom(_compare_candidates)

	for idx: int in range(candidates.size()):
		var entry: Dictionary = candidates[idx]
		var cand: TerrainEntityState = entry["entity"]
		if idx < free_slots:
			cand.abduction_elapsed_sec = 0.0
			cand.cycle_state = TerrainEntityState.CycleState.ABDUCTING
			var c_radius: float = entry["body_radius"]
			var c_reach: float = entry["capture_reach"]
			var c_eff: float = beam_state.get_suction_effectiveness_at(
				cand.position, params.min_suction_effectiveness, c_radius
			)
			@warning_ignore("return_value_discarded")
			_step_abducting_entity(
				cand,
				sub_dt,
				beam_state,
				c_radius,
				hatch_origin,
				beam_dir,
				c_reach,
				vocal_threshold,
				c_eff,
				events
			)
		elif cand.cycle_state == TerrainEntityState.CycleState.GROUND_PATROL:
			_step_ground_patrol(cand, sub_dt)
		else:
			_step_free_fall(cand, sub_dt, events)

	return any_overloaded


func _step_abducting_entity(
	entity: TerrainEntityState,
	sub_dt: float,
	beam_state: TractorBeamState,
	body_radius: float,
	hatch_origin: Vector2,
	beam_dir: Vector2,
	capture_reach: float,
	vocal_threshold: float,
	suction_eff: float,
	events: AbductionFrameEvents
) -> bool:
	var is_inorganic: bool = entity.is_inorganic()
	entity.is_overloaded = false
	entity.overload_shake_phase = 0.0
	var mid_elapsed: float = entity.abduction_elapsed_sec + (sub_dt * 0.5)
	entity.abduction_elapsed_sec += sub_dt
	var prev_pos: Vector2 = entity.position
	var along: float = (entity.position - hatch_origin).dot(beam_dir)
	var axis_point: Vector2 = hatch_origin + (beam_dir * along)
	var lateral_offset: Vector2 = axis_point - entity.position
	var raw_lift_speed: float = (
		params.suction_power
		* (0.5 + suction_eff)
		* SuctionPenalty.lift_speed_multiplier(
			entity.config.weight_ratio, params.max_weight_capacity
		)
	)
	if is_inorganic:
		raw_lift_speed *= INORGANIC_LIFT_SPEED_MULT
	var capped_speed: float = minf(raw_lift_speed, params.max_lift_speed)
	var ramp_t: float = clampf(
		mid_elapsed / IncursionAbductionParams.DEFAULT_LIFT_RAMP_SECONDS, 0.0, 1.0
	)
	var ramp_mult: float = lerpf(IncursionAbductionParams.DEFAULT_LIFT_RAMP_FLOOR, 1.0, ramp_t)
	var lift_speed: float = capped_speed * ramp_mult
	var target_vel: Vector2 = (
		(-beam_dir * lift_speed) + (lateral_offset * params.centering_stiffness)
	)

	# Retention: smooth velocity toward target (exponential damping -> no slingshot).
	var damp_factor: float = 1.0 - exp(-params.drag_response * sub_dt)
	entity.velocity = entity.velocity.lerp(target_vel, damp_factor)

	# Cap the lateral/tangential speed so turning the ship never flings prey out.
	var perp_dir: Vector2 = Vector2(-beam_dir.y, beam_dir.x)
	var lateral_cap: float = params.suction_power * params.lateral_speed_cap_factor
	var axial_speed: float = entity.velocity.dot(beam_dir)
	var lateral_speed: float = entity.velocity.dot(perp_dir)
	var clamped_lateral: float = clampf(lateral_speed, -lateral_cap, lateral_cap)
	entity.velocity = (beam_dir * axial_speed) + (perp_dir * clamped_lateral)

	var next_pos: Vector2 = entity.position + (entity.velocity * sub_dt)
	if next_pos.y > entity.ground_y:
		next_pos.y = entity.ground_y

	var dist_to_hatch: float = _distance_point_to_segment(hatch_origin, prev_pos, next_pos)
	if dist_to_hatch <= capture_reach:
		entity.position = hatch_origin
		_capture_entity(entity, events)
		return false

	if next_pos.y <= hatch_origin.y:
		var hatch_half: float = (beam_state.top_width * 0.5) + maxf(body_radius, 0.0)
		if absf(next_pos.x - hatch_origin.x) <= hatch_half:
			entity.position = hatch_origin
			_capture_entity(entity, events)
		else:
			entity.position = Vector2(next_pos.x, hatch_origin.y)
			_release_entity_to_free_fall(entity, events)
			_step_free_fall(entity, sub_dt, events)
		return false

	entity.position = next_pos
	if not beam_state.is_point_in_beam_volume(entity.position, entity.ground_y, body_radius):
		_release_entity_to_free_fall(entity, events)
		_step_free_fall(entity, sub_dt, events)
		return false
	if is_inorganic:
		entity.panic_phase_rad += sub_dt * INORGANIC_SWAY_SPEED_RAD
		entity.visual_rotation_rad = sin(entity.panic_phase_rad) * MAX_INORGANIC_SWAY_RAD
		entity.visual_scale = Vector2.ONE
	else:
		entity.panic_phase_rad += sub_dt * PANIC_OSCILLATION_SPEED_RAD
		entity.visual_rotation_rad = sin(entity.panic_phase_rad) * MAX_PANIC_ROTATION_RAD
		entity.visual_scale = Vector2(PANIC_STRETCH_X, PANIC_STRETCH_Y)

	var height_above_ground: float = entity.ground_y - entity.position.y
	if height_above_ground >= vocal_threshold:
		if is_inorganic and entity.active_tension_slot == -1:
			var acquired_tension: Dictionary = polyphony.try_acquire_magnetic_tension(
				entity.entity_id
			)
			if not acquired_tension.is_empty():
				var slot_var: Variant = acquired_tension.get("slot_index", -1)
				if slot_var is int:
					entity.active_tension_slot = slot_var
				events.magnetic_tension_started.append(acquired_tension)
		elif not is_inorganic and entity.active_voice_slot == -1:
			var acquired: Dictionary = polyphony.try_acquire_voice(
				entity.entity_id, int(entity.config.species_category)
			)
			if not acquired.is_empty():
				var slot_var: Variant = acquired.get("slot_index", -1)
				if slot_var is int:
					entity.active_voice_slot = slot_var
				events.vocal_started.append(acquired)

	return true


static func _compare_candidates(a: Dictionary, b: Dictionary) -> bool:
	var da: float = a["dist_sq"]
	var db: float = b["dist_sq"]
	if not is_equal_approx(da, db):
		return da < db
	var id_a: String = a["id"]
	var id_b: String = b["id"]
	return id_a < id_b


func _step_ground_patrol(entity: TerrainEntityState, sub_dt: float) -> void:
	if entity.is_inorganic() or entity.config.is_static_ground:
		entity.velocity = Vector2.ZERO
		entity.position.y = entity.ground_y
		entity.visual_rotation_rad = 0.0
		entity.visual_scale = Vector2.ONE
		return
	var speed: float = _sanitize_non_negative(entity.config.patrol_speed)
	if speed > 0.0 and entity.patrol_max_x > entity.patrol_min_x:
		var next_x: float = entity.position.x + (entity.patrol_dir * speed * sub_dt)
		if next_x >= entity.patrol_max_x:
			next_x = entity.patrol_max_x
			entity.patrol_dir = -1.0
		elif next_x <= entity.patrol_min_x:
			next_x = entity.patrol_min_x
			entity.patrol_dir = 1.0
		entity.position.x = next_x
		entity.velocity = Vector2(entity.patrol_dir * speed, 0.0)
	else:
		entity.velocity = Vector2.ZERO
	entity.position.y = entity.ground_y
	entity.visual_rotation_rad = 0.0
	entity.visual_scale = Vector2.ONE


func _step_free_fall(
	entity: TerrainEntityState, sub_dt: float, events: AbductionFrameEvents = null
) -> void:
	var grav_mult: float = INORGANIC_GRAVITY_MULT if entity.is_inorganic() else 1.0
	entity.velocity.y += params.gravity_accel * grav_mult * sub_dt
	entity.position += entity.velocity * sub_dt
	if entity.position.y >= entity.ground_y:
		entity.position.y = entity.ground_y
		entity.velocity = Vector2.ZERO
		entity.cycle_state = TerrainEntityState.CycleState.GROUND_PATROL
		entity.visual_rotation_rad = 0.0
		entity.visual_scale = Vector2.ONE
		entity.panic_phase_rad = 0.0
		if entity.is_inorganic():
			if events != null:
				(
					events
					. metallic_landings
					. append(
						{
							"entity_id": entity.entity_id,
							"position": entity.position,
							"mass_category": int(entity.config.mass_category),
						}
					)
				)
		else:
			_recenter_patrol_bounds_at(entity)


func _release_entity_to_free_fall(entity: TerrainEntityState, events: AbductionFrameEvents) -> void:
	_release_entity_voice(entity, events)
	_release_entity_tension(entity, events)
	entity.cycle_state = TerrainEntityState.CycleState.FREE_FALL
	entity.is_overloaded = false
	entity.overload_shake_phase = 0.0
	if not events.released_entity_ids.has(entity.entity_id):
		events.released_entity_ids.append(entity.entity_id)
	if manual_streak > 0:
		manual_streak = 0
		events.streak_reset = true


func _recenter_patrol_bounds_at(entity: TerrainEntityState) -> void:
	if entity.position.x < entity.patrol_min_x or entity.position.x > entity.patrol_max_x:
		var half_span: float = (entity.patrol_max_x - entity.patrol_min_x) * 0.5
		entity.patrol_min_x = entity.position.x - half_span
		entity.patrol_max_x = entity.position.x + half_span


func _update_beam_color_state(beam_state: TractorBeamState) -> void:
	var min_efficiency: float = 1.0
	var any_abducting: bool = false
	var heaviest_ratio: float = 0.0
	for entity: TerrainEntityState in entities:
		if (
			entity != null
			and entity.is_active
			and entity.cycle_state == TerrainEntityState.CycleState.ABDUCTING
		):
			any_abducting = true
			min_efficiency = minf(
				min_efficiency, beam_state.get_radial_effectiveness_at(entity.position)
			)
			var w_ratio: float = (
				_sanitize_non_negative(entity.config.weight_ratio) if entity.config != null else 0.0
			)
			if w_ratio > heaviest_ratio:
				heaviest_ratio = w_ratio
	var weight_eff: float = (
		SuctionPenalty.lift_speed_multiplier(heaviest_ratio, params.max_weight_capacity)
		if any_abducting
		else 1.0
	)
	beam_state.update_beam_color_state(any_abducting, heaviest_ratio, min_efficiency, weight_eff)


func _release_entity_voice(entity: TerrainEntityState, events: AbductionFrameEvents) -> void:
	if entity.active_voice_slot != -1:
		var freed_slot: int = polyphony.release_voice(entity.entity_id)
		entity.active_voice_slot = -1
		if freed_slot >= 0:
			events.vocal_stopped.append({"entity_id": entity.entity_id, "slot_index": freed_slot})


func _release_entity_tension(entity: TerrainEntityState, events: AbductionFrameEvents) -> void:
	if entity.active_tension_slot != -1:
		var freed_slot: int = polyphony.release_magnetic_tension(entity.entity_id)
		entity.active_tension_slot = -1
		if freed_slot >= 0:
			events.magnetic_tension_stopped.append(
				{"entity_id": entity.entity_id, "slot_index": freed_slot}
			)


func _capture_entity(entity: TerrainEntityState, events: AbductionFrameEvents) -> void:
	_release_entity_tension(entity, events)
	var freed_slot: int = polyphony.release_voice(entity.entity_id)
	if freed_slot >= 0:
		events.vocal_stopped.append({"entity_id": entity.entity_id, "slot_index": freed_slot})

	entity.cycle_state = TerrainEntityState.CycleState.PROCESSED
	entity.is_active = false
	entity.velocity = Vector2.ZERO
	entity.is_overloaded = false
	entity.active_voice_slot = -1

	var is_inorganic: bool = (
		entity.config != null and entity.config.kind == EntitySpeciesConfig.EntityKind.INORGANIC
	)
	var size_mult: float = _sanitize_non_negative(entity.config.size_multiplier)
	var reward: BigNumber = (
		_compute_scrap_reward(entity.config)
		if is_inorganic
		else _compute_biomass_reward(entity.config)
	)
	if is_inorganic:
		manual_streak = 0
		events.streak_reset = true
		var impact_amp: float = SHAKE_BASE_AMPLITUDE * clampf(size_mult, 0.5, 4.0)
		_shake_amplitude = minf(SHAKE_MAX_AMPLITUDE, maxf(_shake_amplitude, impact_amp))
	else:
		manual_streak += 1

	(
		events
		. captured_events
		. append(
			{
				"entity_id": entity.entity_id,
				"is_inorganic": is_inorganic,
				"reward": reward,
				"reward_display": reward.format_display(),
				"world_pos": entity.position,
				"size_multiplier": size_mult,
				"is_large": size_mult >= LARGE_PREY_SIZE_THRESHOLD,
			}
		)
	)
	if is_inorganic:
		if polyphony.try_acquire_metallic_impact():
			(
				events
				. metallic_impacts
				. append(
					{
						"pitch_scale": _next_blender_pitch(),
						"size_multiplier": size_mult,
					}
				)
			)
	elif polyphony.try_acquire_blender_layer():
		(
			events
			. blender_bursts
			. append(
				{
					"pitch_scale": _next_blender_pitch(),
					"size_multiplier": size_mult,
				}
			)
		)


func _compute_scrap_reward(cfg: EntitySpeciesConfig) -> BigNumber:
	if cfg == null or cfg.scrap_base == null:
		return BigNumber.zero()
	var bonus: float = _sanitize_non_negative(params.active_inorganic_bonuses)
	var total: BigNumber = cfg.scrap_base.mul_scalar(bonus)
	if total == null:
		return BigNumber.zero()
	return total


func _compute_biomass_reward(cfg: EntitySpeciesConfig) -> BigNumber:
	if cfg == null or cfg.base_biomass == null or cfg.base_biomass.is_zero():
		return BigNumber.zero()
	var after_size: BigNumber = cfg.base_biomass.mul_scalar(cfg.size_multiplier)
	if after_size == null or after_size.is_zero():
		return BigNumber.zero()
	var after_metabolism: BigNumber = after_size.mul_scalar(params.metabolism_multiplier)
	if after_metabolism == null or after_metabolism.is_zero():
		return BigNumber.zero()
	var after_streak: BigNumber = after_metabolism.mul_scalar(params.streak_multiplier)
	if after_streak == null or after_streak.is_zero():
		return BigNumber.zero()
	var after_chromosomes: BigNumber = after_streak.mul_scalar(params.chromosome_multiplier)
	if after_chromosomes == null or after_chromosomes.is_zero():
		return BigNumber.zero()
	return after_chromosomes.rounded_min_one()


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


static func _body_radius_for_entity(entity: TerrainEntityState) -> float:
	if entity == null or entity.config == null:
		return 0.0
	var base_size: Vector2 = entity.config.visual_size
	return maxf(base_size.x, base_size.y) * 0.5


static func _body_height_for_entity(entity: TerrainEntityState) -> float:
	if entity == null or entity.config == null:
		return 0.0
	return maxf(entity.config.visual_size.y, 0.0)


## Elliptical membership on the 2.5D ground footprint:
## (dx / rx)^2 + (dz / rz)^2 <= 1.0, matching BeamGroundRing 1:1 in X and Z.
static func _ground_ellipse_dist_sq(
	entity: TerrainEntityState, beam_state: TractorBeamState, body_radius: float
) -> float:
	if entity == null or beam_state == null:
		return INF
	return beam_state.beam_volume_distance_sq(entity.position, entity.ground_y, body_radius)


static func _within_ground_ellipse(
	entity: TerrainEntityState, beam_state: TractorBeamState, body_radius: float
) -> bool:
	if entity == null or beam_state == null:
		return false
	return beam_state.is_point_in_beam_volume(entity.position, entity.ground_y, body_radius)
