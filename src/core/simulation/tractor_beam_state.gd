class_name TractorBeamState
extends RefCounted

enum BeamPhase { OFF = 0, DEPLOYING = 1, ACTIVE = 2, RETRACTING = 3 }

const DEPLOY_DURATION_SEC: float = 0.06
const RETRACT_DURATION_SEC: float = 0.05
const DEFAULT_HATCH_LOCAL_OFFSET: Vector2 = Vector2(0.0, 24.0)
const DEFAULT_TOP_WIDTH: float = 88.0
const DEFAULT_EFFECTIVE_WIDTH: float = DEFAULT_TOP_WIDTH
const DEFAULT_TOP_DEPTH: float = 72.0
const DEFAULT_GROUND_Z_SPAN: float = 400.0
const DEFAULT_EFFECTIVE_VERTICAL_REACH: float = 720.0
const BASE_VIEWPORT_WIDTH_PX: float = 1920.0
const DEFAULT_MAX_SCREEN_WIDTH_RATIO: float = 0.45

const BEAM_TILT_COUPLING: float = 0.5
const MAX_BEAM_TILT_RAD: float = 0.18
const RADIAL_EDGE_FLOOR: float = 0.25
const RADIAL_FALLOFF_EXPONENT: float = 2.0
const SUCTION_COLOR_ORANGE: Color = Color(1.0, 0.45, 0.10)
const SUCTION_COLOR_YELLOW: Color = Color(1.0, 0.90, 0.15)
const SUCTION_COLOR_GREEN: Color = Color(0.20, 0.95, 0.55)
const OVERLOAD_COLOR: Color = Color(1.0, 0.25, 0.18)

var phase: BeamPhase = BeamPhase.OFF
var phase_progress: float = 0.0
var auto_fire_enabled: bool = false
var require_fresh_press: bool = true
var hatch_local_offset: Vector2 = DEFAULT_HATCH_LOCAL_OFFSET
var effective_width: float = DEFAULT_EFFECTIVE_WIDTH
var top_width: float = DEFAULT_TOP_WIDTH
var top_depth: float = DEFAULT_TOP_DEPTH
var effective_depth: float = DEFAULT_TOP_DEPTH
var effective_vertical_reach: float = DEFAULT_EFFECTIVE_VERTICAL_REACH
var beam_tilt_angle_rad: float = 0.0
var pendulum: BeamPendulumState = null
var hatch_world_origin: Vector2 = Vector2(960.0, 164.0)
var beam_direction: Vector2 = Vector2.DOWN
var ground_contact_point: Vector2 = Vector2(960.0, 820.0)
var beam_axis_ground_intersect: Vector2 = Vector2(960.0, 820.0)
var beam_length: float = 656.0
var captured_entity_ids: Array[StringName] = []
var is_overloaded: bool = false
var has_overloaded_inorganic: bool = false
var has_active_prey: bool = false
var active_radial_efficiency: float = 1.0
var heaviest_abducting_weight_ratio: float = 0.0
var heaviest_weight_efficiency: float = 1.0


func _init() -> void:
	pendulum = BeamPendulumState.new()


func reset_pendulum() -> void:
	pendulum.reset()


## Computes multiplicative beam width per data-model.md
## (TractorBeamState.effective_width, GameState.upgrade_levels) without mutating
## Mothership upgrade levels: base_width * beam_width_mult * upgrade_width_mult.
static func compute_effective_width(
	base_width: float,
	beam_width_mult: float,
	upgrade_width_mult: float = 1.0,
	visible_world_width: float = 0.0,
	max_screen_ratio: float = DEFAULT_MAX_SCREEN_WIDTH_RATIO
) -> float:
	var safe_base_width: float = _sanitize_positive(base_width, DEFAULT_EFFECTIVE_WIDTH)
	var safe_beam_mult: float = _sanitize_positive(beam_width_mult, 1.0)
	var safe_upgrade_mult: float = _sanitize_positive(upgrade_width_mult, 1.0)
	var raw_width: float = safe_base_width * safe_beam_mult * safe_upgrade_mult
	var safe_visible: float = _sanitize_positive(visible_world_width, 0.0)
	var safe_ratio: float = (
		clampf(max_screen_ratio, 0.0, 1.0)
		if (not is_nan(max_screen_ratio) and not is_inf(max_screen_ratio))
		else DEFAULT_MAX_SCREEN_WIDTH_RATIO
	)
	if safe_visible > 0.0 and safe_ratio > 0.0:
		return minf(raw_width, safe_visible * safe_ratio)
	return raw_width


static func compute_effective_depth(
	base_depth: float,
	ufo_visual_scale: float,
	upgrade_width_mult: float = 1.0,
	ground_z_span: float = DEFAULT_GROUND_Z_SPAN
) -> float:
	var safe_base: float = _sanitize_positive(base_depth, DEFAULT_TOP_DEPTH)
	var safe_scale: float = _sanitize_positive(ufo_visual_scale, 1.0)
	var safe_upgrade: float = _sanitize_positive(upgrade_width_mult, 1.0)
	var raw_depth: float = safe_base * safe_scale * safe_upgrade
	var safe_span: float = _sanitize_positive(ground_z_span, 0.0)
	if safe_span > 0.0:
		return minf(raw_depth, safe_span)
	return raw_depth


func apply_scale_factors(
	ufo_visual_scale: float,
	_beam_width_mult: float,
	framing_scale: float,
	upgrade_width_mult: float = 1.0,
	base_width: float = DEFAULT_EFFECTIVE_WIDTH,
	min_sky_y: float = 80.0,
	ground_y: float = 820.0,
	visible_world_width: float = 0.0,
	ground_z_span: float = DEFAULT_GROUND_Z_SPAN
) -> void:
	var safe_ufo_scale: float = _sanitize_positive(ufo_visual_scale, 1.0)
	var safe_framing: float = _sanitize_positive(framing_scale, 1.0)
	var safe_min_sky_y: float = 80.0 if (is_nan(min_sky_y) or is_inf(min_sky_y)) else min_sky_y
	var safe_ground_y: float = 820.0 if (is_nan(ground_y) or is_inf(ground_y)) else ground_y
	var safe_base_top: float = _sanitize_positive(base_width, DEFAULT_TOP_WIDTH)
	var resolved_visible: float = (
		visible_world_width
		if (
			not is_nan(visible_world_width)
			and not is_inf(visible_world_width)
			and visible_world_width > 0.0
		)
		else BASE_VIEWPORT_WIDTH_PX * safe_framing
	)

	hatch_local_offset = DEFAULT_HATCH_LOCAL_OFFSET * safe_ufo_scale
	top_width = safe_base_top * safe_ufo_scale
	effective_width = compute_effective_width(
		top_width, 1.0, upgrade_width_mult, resolved_visible, DEFAULT_MAX_SCREEN_WIDTH_RATIO
	)
	top_depth = DEFAULT_TOP_DEPTH * safe_ufo_scale
	effective_depth = compute_effective_depth(
		DEFAULT_TOP_DEPTH, safe_ufo_scale, upgrade_width_mult, ground_z_span
	)
	var altitude_span: float = maxf(0.0, safe_ground_y - safe_min_sky_y)
	effective_vertical_reach = maxf(
		DEFAULT_EFFECTIVE_VERTICAL_REACH * safe_framing, altitude_span * 1.15
	)


static func coupled_beam_angle(tilt: float) -> float:
	if is_nan(tilt) or is_inf(tilt):
		return 0.0
	return clampf(tilt * BEAM_TILT_COUPLING, -MAX_BEAM_TILT_RAD, MAX_BEAM_TILT_RAD)


static func radial_efficiency(effort: float) -> float:
	var t: float = clampf(_sanitize_effort(effort), 0.0, 1.0)
	return RADIAL_EDGE_FLOOR + ((1.0 - RADIAL_EDGE_FLOOR) * pow(1.0 - t, RADIAL_FALLOFF_EXPONENT))


static func suction_color(efficiency: float) -> Color:
	var e: float = clampf(_sanitize_effort(efficiency), RADIAL_EDGE_FLOOR, 1.0)
	if e >= 1.0:
		return SUCTION_COLOR_GREEN
	var mid: float = (RADIAL_EDGE_FLOOR + 1.0) * 0.5
	if e <= mid:
		var lower_t: float = (e - RADIAL_EDGE_FLOOR) / (mid - RADIAL_EDGE_FLOOR)
		return SUCTION_COLOR_ORANGE.lerp(SUCTION_COLOR_YELLOW, lower_t)
	var upper_t: float = (e - mid) / (1.0 - mid)
	return SUCTION_COLOR_YELLOW.lerp(SUCTION_COLOR_GREEN, upper_t)


func is_suction_enabled() -> bool:
	return phase == BeamPhase.DEPLOYING or phase == BeamPhase.ACTIVE


func force_off() -> Array[StringName]:
	phase = BeamPhase.OFF
	phase_progress = 0.0
	require_fresh_press = true
	is_overloaded = false
	heaviest_abducting_weight_ratio = 0.0
	heaviest_weight_efficiency = 1.0
	has_active_prey = false
	return _release_captured_entities()


func update_beam_color_state(
	p_has_active_prey: bool,
	p_heaviest_weight_ratio: float,
	p_radial_efficiency: float,
	p_weight_efficiency: float = -1.0
) -> void:
	has_active_prey = p_has_active_prey
	if not p_has_active_prey:
		heaviest_abducting_weight_ratio = 0.0
		active_radial_efficiency = 1.0
		heaviest_weight_efficiency = 1.0
		return
	heaviest_abducting_weight_ratio = (
		0.0
		if (
			is_nan(p_heaviest_weight_ratio)
			or is_inf(p_heaviest_weight_ratio)
			or p_heaviest_weight_ratio < 0.0
		)
		else p_heaviest_weight_ratio
	)
	active_radial_efficiency = clampf(_sanitize_effort(p_radial_efficiency), RADIAL_EDGE_FLOOR, 1.0)
	if p_weight_efficiency < 0.0 or is_nan(p_weight_efficiency) or is_inf(p_weight_efficiency):
		heaviest_weight_efficiency = active_radial_efficiency
	else:
		heaviest_weight_efficiency = clampf(p_weight_efficiency, RADIAL_EDGE_FLOOR, 1.0)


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
	ground_y: float,
	freeze_only: bool = false
) -> Array[StringName]:
	var safe_dt: float = (
		0.0
		if (is_nan(dt) or is_inf(dt) or dt < 0.0)
		else minf(dt, SimulationEngine.MAX_FRAME_DELTA)
	)

	if freeze_only:
		# Pause freeze path: preserve beam phase, cone geometry, pendulum, and captures.
		return []

	if blocked:
		# Non-pause block path (finish/depletion/abort): force beam off without resetting pendulum.
		return force_off()

	# Normal path: drive the pendulum toward the coupled hull tilt, then mirror
	# its angle as the source of truth for the beam geometry.
	pendulum.step(coupled_beam_angle(tilt_angle_rad), safe_dt)
	beam_tilt_angle_rad = pendulum.angle_rad
	_update_geometry(ufo_pos, ground_y)

	if not input_held:
		require_fresh_press = false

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


func width_at_height_t(height_t: float) -> float:
	var t: float = 0.0 if (is_nan(height_t) or is_inf(height_t)) else clampf(height_t, 0.0, 1.0)
	return lerpf(effective_width, top_width, t)


func beam_volume_distance_sq(
	world_point: Vector2, ground_z: float, body_radius: float = 0.0
) -> float:
	if (
		not is_suction_enabled()
		or beam_length <= 0.0
		or effective_width <= 0.0
		or effective_depth <= 0.0
		or is_nan(world_point.x)
		or is_inf(world_point.x)
		or is_nan(world_point.y)
		or is_inf(world_point.y)
		or is_nan(ground_z)
		or is_inf(ground_z)
	):
		return INF
	if world_point.y < hatch_world_origin.y:
		return INF
	var rel: Vector2 = world_point - hatch_world_origin
	var along: float = rel.dot(beam_direction)
	if along < 0.0:
		return INF
	var total_span: float = maxf(ground_z - hatch_world_origin.y, 1.0)
	var height_above_ground: float = maxf(ground_z - world_point.y, 0.0)
	var height_t: float = clampf(height_above_ground / total_span, 0.0, 1.0)
	var width_at_h: float = width_at_height_t(height_t)
	if width_at_h <= 0.0:
		return INF
	var safe_body: float = (
		maxf(body_radius, 0.0) if (not is_nan(body_radius) and not is_inf(body_radius)) else 0.0
	)
	var perp_dir: Vector2 = Vector2(-beam_direction.y, beam_direction.x)
	var dx: float = absf(rel.dot(perp_dir))
	var dz: float = absf(ground_z - ground_contact_point.y)
	var rx: float = (width_at_h * 0.5) + safe_body
	var rz: float = effective_depth * 0.5
	var nx: float = dx / rx
	var nz: float = dz / rz
	return (nx * nx) + (nz * nz)


func is_point_in_beam_volume(
	world_point: Vector2, ground_z: float, body_radius: float = 0.0
) -> bool:
	return beam_volume_distance_sq(world_point, ground_z, body_radius) <= 1.0


func ground_ellipse_distance_sq(dx: float, dz: float, body_radius: float = 0.0) -> float:
	if (
		is_nan(dx)
		or is_inf(dx)
		or is_nan(dz)
		or is_inf(dz)
		or effective_width <= 0.0
		or effective_depth <= 0.0
	):
		return INF
	var safe_body: float = (
		maxf(body_radius, 0.0) if (not is_nan(body_radius) and not is_inf(body_radius)) else 0.0
	)
	var rx: float = (effective_width * 0.5) + safe_body
	var rz: float = effective_depth * 0.5
	var nx: float = dx / rx
	var nz: float = dz / rz
	return (nx * nx) + (nz * nz)


func is_in_ground_ellipse(dx: float, dz: float, body_radius: float = 0.0) -> bool:
	return ground_ellipse_distance_sq(dx, dz, body_radius) <= 1.0


func is_point_in_beam(world_point: Vector2, body_radius: float = 0.0) -> bool:
	if not is_suction_enabled() or beam_length <= 0.0 or effective_width <= 0.0:
		return false
	var rel: Vector2 = world_point - hatch_world_origin
	var along: float = rel.dot(beam_direction)
	if along < 0.0 or along > beam_length:
		return false
	var perp_dir: Vector2 = Vector2(-beam_direction.y, beam_direction.x)
	var lateral: float = absf(rel.dot(perp_dir))
	return lateral <= (effective_width * 0.5) + maxf(body_radius, 0.0)


func get_suction_effectiveness_at(
	world_point: Vector2, min_floor: float = 0.20, body_radius: float = 0.0
) -> float:
	if not is_point_in_beam(world_point, body_radius) or effective_vertical_reach <= 0.0:
		return 0.0
	var rel: Vector2 = world_point - hatch_world_origin
	var along: float = rel.dot(beam_direction)
	var clamped_floor: float = clampf(min_floor, 0.0, 1.0)
	var vertical: float = clampf(1.0 - (along / effective_vertical_reach), clamped_floor, 1.0)
	var radial: float = get_radial_effectiveness_at(world_point)
	return clampf(vertical * radial, 0.0, 1.0)


func get_radial_effort(world_point: Vector2) -> float:
	var half_width: float = effective_width * 0.5
	if half_width <= 0.0:
		return 0.0
	var rel: Vector2 = world_point - hatch_world_origin
	var perp_dir: Vector2 = Vector2(-beam_direction.y, beam_direction.x)
	var lateral: float = absf(rel.dot(perp_dir))
	return clampf(minf(lateral, half_width) / half_width, 0.0, 1.0)


func get_radial_effectiveness_at(world_point: Vector2) -> float:
	return radial_efficiency(get_radial_effort(world_point))


func get_beam_trapezoid_vertices() -> PackedVector2Array:
	if beam_length <= 0.0 or effective_width <= 0.0 or top_width <= 0.0:
		return PackedVector2Array()
	var progress: float = clampf(phase_progress, 0.0, 1.0)
	var right_dir: Vector2 = Vector2(beam_direction.y, -beam_direction.x)
	var top_half: float = top_width * 0.5
	var bottom_half: float = lerpf(top_half, effective_width * 0.5, progress)
	var top_center: Vector2 = hatch_world_origin
	var bottom_center: Vector2 = top_center.lerp(beam_axis_ground_intersect, progress)
	var top_left: Vector2 = top_center - (right_dir * top_half)
	var top_right: Vector2 = top_center + (right_dir * top_half)
	var bottom_left: Vector2 = bottom_center + Vector2(-bottom_half, 0.0)
	var bottom_right: Vector2 = bottom_center + Vector2(bottom_half, 0.0)
	return PackedVector2Array([top_left, top_right, bottom_right, bottom_left])


func _update_geometry(ufo_pos: Vector2, ground_y: float) -> void:
	hatch_world_origin = ufo_pos + hatch_local_offset.rotated(beam_tilt_angle_rad)
	beam_direction = Vector2.DOWN.rotated(beam_tilt_angle_rad)
	# Shadow/ring/camera anchor stays vertical, independent of the tilted beam axis.
	ground_contact_point = Vector2(ufo_pos.x, ground_y)
	if ground_y > hatch_world_origin.y and beam_direction.y > 0.0001:
		beam_length = (ground_y - hatch_world_origin.y) / beam_direction.y
		beam_axis_ground_intersect = hatch_world_origin + (beam_direction * beam_length)
	else:
		beam_length = 0.0
		beam_axis_ground_intersect = hatch_world_origin


func _release_captured_entities() -> Array[StringName]:
	var released: Array[StringName] = []
	for entity_id: StringName in captured_entity_ids:
		released.append(entity_id)
	captured_entity_ids.clear()
	return released


static func _sanitize_effort(value: float) -> float:
	if is_nan(value) or is_inf(value):
		return 0.0
	return value


static func _sanitize_positive(value: float, fallback: float) -> float:
	if is_nan(value) or is_inf(value) or value <= 0.0:
		return fallback
	return value
