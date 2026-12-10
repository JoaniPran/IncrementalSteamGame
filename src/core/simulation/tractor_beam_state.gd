class_name TractorBeamState
extends RefCounted

enum BeamPhase { OFF = 0, DEPLOYING = 1, ACTIVE = 2, RETRACTING = 3 }

const DEPLOY_DURATION_SEC: float = 0.06
const RETRACT_DURATION_SEC: float = 0.05
const DEFAULT_HATCH_LOCAL_OFFSET: Vector2 = Vector2(0.0, 24.0)
const DEFAULT_EFFECTIVE_WIDTH: float = 120.0
const DEFAULT_EFFECTIVE_VERTICAL_REACH: float = 720.0

var phase: BeamPhase = BeamPhase.OFF
var phase_progress: float = 0.0
var auto_fire_enabled: bool = false
var require_fresh_press: bool = true
var hatch_local_offset: Vector2 = DEFAULT_HATCH_LOCAL_OFFSET
var effective_width: float = DEFAULT_EFFECTIVE_WIDTH
var effective_vertical_reach: float = DEFAULT_EFFECTIVE_VERTICAL_REACH
var hatch_world_origin: Vector2 = Vector2(960.0, 164.0)
var beam_direction: Vector2 = Vector2.DOWN
var ground_contact_point: Vector2 = Vector2(960.0, 820.0)
var beam_length: float = 656.0
var captured_entity_ids: Array[StringName] = []
var is_overloaded: bool = false


func is_suction_enabled() -> bool:
	return phase == BeamPhase.DEPLOYING or phase == BeamPhase.ACTIVE


func force_off() -> Array[StringName]:
	phase = BeamPhase.OFF
	phase_progress = 0.0
	require_fresh_press = true
	is_overloaded = false
	return _release_captured_entities()


func register_detected_entities(entity_ids: Array[StringName]) -> void:
	captured_entity_ids.clear()
	if not is_suction_enabled():
		return
	for entity_id: StringName in entity_ids:
		captured_entity_ids.append(entity_id)


func step(
	dt: float,
	input_held: bool,
	blocked: bool,
	ufo_pos: Vector2,
	tilt_angle_rad: float,
	ground_y: float
) -> Array[StringName]:
	_update_geometry(ufo_pos, tilt_angle_rad, ground_y)

	if blocked:
		return force_off()

	if not input_held:
		require_fresh_press = false

	var safe_dt: float = 0.0 if (is_nan(dt) or is_inf(dt) or dt < 0.0) else dt
	var wants_active: bool = auto_fire_enabled or (input_held and not require_fresh_press)
	var released: Array[StringName] = []

	if wants_active:
		if phase == BeamPhase.OFF or phase == BeamPhase.RETRACTING:
			phase = BeamPhase.DEPLOYING
		if phase == BeamPhase.DEPLOYING:
			phase_progress = minf(1.0, phase_progress + (safe_dt / DEPLOY_DURATION_SEC))
			if phase_progress >= 1.0:
				phase_progress = 1.0
				phase = BeamPhase.ACTIVE
	else:
		if phase == BeamPhase.DEPLOYING or phase == BeamPhase.ACTIVE:
			phase = BeamPhase.RETRACTING
			is_overloaded = false
			released = _release_captured_entities()
		if phase == BeamPhase.RETRACTING:
			phase_progress = maxf(0.0, phase_progress - (safe_dt / RETRACT_DURATION_SEC))
			if phase_progress <= 0.0:
				phase_progress = 0.0
				phase = BeamPhase.OFF

	return released


func is_point_in_beam(world_point: Vector2) -> bool:
	if not is_suction_enabled() or beam_length <= 0.0 or effective_width <= 0.0:
		return false
	var rel: Vector2 = world_point - hatch_world_origin
	var along: float = rel.dot(beam_direction)
	if along < 0.0 or along > beam_length:
		return false
	var perp_dir: Vector2 = Vector2(-beam_direction.y, beam_direction.x)
	var lateral: float = absf(rel.dot(perp_dir))
	return lateral <= (effective_width * 0.5)


func get_suction_effectiveness_at(world_point: Vector2, min_floor: float = 0.20) -> float:
	if not is_point_in_beam(world_point) or effective_vertical_reach <= 0.0:
		return 0.0
	var along: float = (world_point - hatch_world_origin).dot(beam_direction)
	var clamped_floor: float = clampf(min_floor, 0.0, 1.0)
	return clampf(1.0 - (along / effective_vertical_reach), clamped_floor, 1.0)


func _update_geometry(ufo_pos: Vector2, tilt_angle_rad: float, ground_y: float) -> void:
	hatch_world_origin = ufo_pos + hatch_local_offset.rotated(tilt_angle_rad)
	beam_direction = Vector2.DOWN.rotated(tilt_angle_rad).normalized()
	if beam_direction.y > 1e-5 and ground_y > hatch_world_origin.y:
		beam_length = (ground_y - hatch_world_origin.y) / beam_direction.y
		ground_contact_point = hatch_world_origin + beam_direction * beam_length
	else:
		beam_length = 0.0
		ground_contact_point = hatch_world_origin


func _release_captured_entities() -> Array[StringName]:
	var released: Array[StringName] = []
	for entity_id: StringName in captured_entity_ids:
		released.append(entity_id)
	captured_entity_ids.clear()
	return released
