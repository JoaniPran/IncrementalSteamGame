class_name UfoFlightState
extends RefCounted

enum ControlMode {
	MOUSE = 0,
	KEYBOARD = 1,
}

const CURSOR_STOP_THRESHOLD_PX: float = 2.0
const CURSOR_SOFT_ZONE_PX: float = 64.0
const MOUSE_RETAKE_THRESHOLD_PX: float = 4.5
const BASE_KEYBOARD_MAX_SPEED: float = 760.0
const BASE_KEYBOARD_ACCEL: float = 6000.0
const BASE_KEYBOARD_DECEL: float = 4200.0
const MAX_TILT_ANGLE_RAD: float = 0.35
const TILT_PER_SPEED: float = 0.00045
const TILT_SMOOTHNESS: float = 8.0
const SCALE_ALTITUDE_OFFSETS: Dictionary = {
	1: 0.0,
	2: -80.0,
	3: -350.0,
	4: -350.0,
}
const ALTITUDE_SMOOTHNESS: float = 5.0

var position: Vector2 = IncursionSession.ZONE_1_UFO_SPAWN_ANCHOR
var velocity: Vector2 = Vector2.ZERO
var control_mode: ControlMode = ControlMode.MOUSE
var target_world_pos: Vector2 = IncursionSession.ZONE_1_UFO_SPAWN_ANCHOR
var keyboard_entry_mouse_pos: Vector2 = IncursionSession.ZONE_1_UFO_SPAWN_ANCHOR
var tilt_angle_rad: float = 0.0
var framing_scale: float = 1.0
var speed_multiplier: float = 1.0
var current_altitude_offset_y: float = 0.0
var target_altitude_offset_y: float = 0.0


func _init(initial_position: Vector2 = IncursionSession.ZONE_1_UFO_SPAWN_ANCHOR) -> void:
	position = initial_position
	target_world_pos = initial_position
	keyboard_entry_mouse_pos = initial_position


static func derive_tilt_target(velocity_x: float) -> float:
	if is_nan(velocity_x) or is_inf(velocity_x):
		return 0.0
	return clampf(velocity_x * TILT_PER_SPEED, -MAX_TILT_ANGLE_RAD, MAX_TILT_ANGLE_RAD)


static func altitude_offset_for_scale(scale_level: int) -> float:
	var clamped_scale: int = clampi(scale_level, 1, 4)
	var raw: Variant = SCALE_ALTITUDE_OFFSETS.get(clamped_scale, 0.0)
	if raw is float:
		var f: float = raw
		return f
	if raw is int:
		var i: int = raw
		return float(i)
	return 0.0


func set_scale_altitude(scale_level: int, snap: bool = false) -> void:
	target_altitude_offset_y = altitude_offset_for_scale(scale_level)
	if snap:
		var delta_y: float = target_altitude_offset_y - current_altitude_offset_y
		current_altitude_offset_y = target_altitude_offset_y
		position.y += delta_y


func set_tilt_angle(angle_rad: float) -> void:
	if is_nan(angle_rad) or is_inf(angle_rad):
		return
	tilt_angle_rad = clampf(angle_rad, -MAX_TILT_ANGLE_RAD, MAX_TILT_ANGLE_RAD)


func step_tilt_leveling(dt: float) -> void:
	if is_nan(dt) or is_inf(dt) or dt <= 0.0:
		return
	var safe_dt: float = clampf(dt, 0.0, SimulationEngine.MAX_FRAME_DELTA)
	_update_tilt_to_target(safe_dt, 0.0)


func set_framing_scale(scale: float) -> void:
	if is_nan(scale) or is_inf(scale) or scale <= 0.0:
		return
	framing_scale = scale


func step(
	dt: float,
	mouse_world_pos: Vector2,
	keyboard_dir: Vector2,
	bounds: SafeAirspaceBounds,
) -> void:
	if is_nan(dt) or is_inf(dt) or dt <= 0.0:
		return

	var safe_dt: float = clampf(dt, 0.0, SimulationEngine.MAX_FRAME_DELTA)
	var clamped_mouse: Vector2 = bounds.clamp_position(mouse_world_pos)
	var safe_mouse: Vector2 = clamped_mouse
	if (
		not is_nan(mouse_world_pos.x)
		and not is_nan(mouse_world_pos.y)
		and not is_inf(mouse_world_pos.x)
		and not is_inf(mouse_world_pos.y)
	):
		safe_mouse = mouse_world_pos

	var has_keyboard_input: bool = (
		not is_nan(keyboard_dir.x)
		and not is_nan(keyboard_dir.y)
		and not is_inf(keyboard_dir.x)
		and not is_inf(keyboard_dir.y)
		and keyboard_dir.length_squared() > 0.0
	)

	if has_keyboard_input:
		if control_mode != ControlMode.KEYBOARD:
			control_mode = ControlMode.KEYBOARD
			keyboard_entry_mouse_pos = safe_mouse
	elif control_mode == ControlMode.KEYBOARD:
		if safe_mouse.distance_to(keyboard_entry_mouse_pos) > MOUSE_RETAKE_THRESHOLD_PX:
			control_mode = ControlMode.MOUSE

	var input_direction: Vector2 = Vector2.ZERO
	if control_mode == ControlMode.MOUSE:
		target_world_pos = clamped_mouse
		input_direction = compute_mouse_input_direction(target_world_pos)
	elif has_keyboard_input:
		input_direction = keyboard_dir.normalized()

	_apply_movement_physics(safe_dt, input_direction, bounds)

	if control_mode == ControlMode.KEYBOARD:
		target_world_pos = position


func compute_mouse_input_direction(target_pos: Vector2) -> Vector2:
	var delta_pos: Vector2 = target_pos - position
	var dist: float = delta_pos.length()
	if dist <= CURSOR_STOP_THRESHOLD_PX:
		return Vector2.ZERO
	var ramp_span: float = maxf(CURSOR_SOFT_ZONE_PX - CURSOR_STOP_THRESHOLD_PX, 1.0)
	var strength: float = clampf((dist - CURSOR_STOP_THRESHOLD_PX) / ramp_span, 0.0, 1.0)
	return (delta_pos / dist) * strength


func _apply_movement_physics(
	safe_dt: float,
	input_direction: Vector2,
	bounds: SafeAirspaceBounds,
) -> void:
	var max_speed: float = BASE_KEYBOARD_MAX_SPEED * framing_scale * speed_multiplier
	var accel: float = BASE_KEYBOARD_ACCEL * framing_scale * speed_multiplier
	var decel: float = BASE_KEYBOARD_DECEL * framing_scale

	var input_len: float = input_direction.length()
	if input_len > 0.0:
		var clamped_dir: Vector2 = (
			input_direction / input_len if input_len > 1.0 else input_direction
		)
		var desired_velocity: Vector2 = clamped_dir * max_speed
		if desired_velocity.x * velocity.x < 0.0:
			var turn_accel_x: float = decel + (accel * 0.5)
			velocity.x = move_toward(velocity.x, desired_velocity.x, turn_accel_x * safe_dt)
			velocity.y = move_toward(velocity.y, desired_velocity.y, accel * safe_dt)
		else:
			velocity = velocity.move_toward(desired_velocity, accel * safe_dt)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, decel * safe_dt)

	var alt_delta_y: float = 0.0
	if not is_equal_approx(current_altitude_offset_y, target_altitude_offset_y):
		var alt_k: float = 1.0 - exp(-ALTITUDE_SMOOTHNESS * safe_dt)
		var next_alt_y: float = lerpf(current_altitude_offset_y, target_altitude_offset_y, alt_k)
		if absf(target_altitude_offset_y - next_alt_y) < 0.05:
			next_alt_y = target_altitude_offset_y
		alt_delta_y = next_alt_y - current_altitude_offset_y
		current_altitude_offset_y = next_alt_y

	position = bounds.clamp_position(position + (velocity * safe_dt) + Vector2(0.0, alt_delta_y))
	_update_tilt(safe_dt)


func _update_tilt(dt: float) -> void:
	_update_tilt_to_target(dt, derive_tilt_target(velocity.x))


func _update_tilt_to_target(dt: float, target: float) -> void:
	var k: float = 1.0 - exp(-TILT_SMOOTHNESS * dt)
	tilt_angle_rad = lerpf(tilt_angle_rad, target, k)
