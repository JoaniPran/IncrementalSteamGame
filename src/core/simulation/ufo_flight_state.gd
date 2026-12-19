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
const DRIFT_ACTIVATION_FRACTION: float = 0.25
const DRIFT_REST_FRACTION: float = 0.05
const DRIFT_ANGLE_GATE_RAD: float = deg_to_rad(10.0)
const MAX_DRIFT_SPEED_FRACTION: float = 0.15

var position: Vector2 = IncursionSession.ZONE_1_UFO_SPAWN_ANCHOR
var velocity: Vector2 = Vector2.ZERO
var control_mode: ControlMode = ControlMode.MOUSE
var target_world_pos: Vector2 = IncursionSession.ZONE_1_UFO_SPAWN_ANCHOR
var keyboard_entry_mouse_pos: Vector2 = IncursionSession.ZONE_1_UFO_SPAWN_ANCHOR
var tilt_angle_rad: float = 0.0
var framing_scale: float = 1.0
var speed_multiplier: float = 1.0
var drift: UfoDriftState = UfoDriftState.new()
var drift_activation_fraction: float = 0.25
var drift_rest_fraction: float = 0.05


func _init(initial_position: Vector2 = IncursionSession.ZONE_1_UFO_SPAWN_ANCHOR) -> void:
	position = initial_position
	target_world_pos = initial_position
	keyboard_entry_mouse_pos = initial_position


static func derive_tilt_target(velocity_x: float) -> float:
	if is_nan(velocity_x) or is_inf(velocity_x):
		return 0.0
	return clampf(velocity_x * TILT_PER_SPEED, -MAX_TILT_ANGLE_RAD, MAX_TILT_ANGLE_RAD)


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
	_apply_drift(safe_dt, bounds)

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

	position = bounds.clamp_position(position + velocity * safe_dt)
	_update_tilt(safe_dt)


func _update_tilt(dt: float) -> void:
	_update_tilt_to_target(dt, derive_tilt_target(velocity.x))


func _update_tilt_to_target(dt: float, target: float) -> void:
	var k: float = 1.0 - exp(-TILT_SMOOTHNESS * dt)
	tilt_angle_rad = lerpf(tilt_angle_rad, target, k)


func configure_drift(visible_width_px: float, airspace_span_px: float) -> void:
	drift.configure(visible_width_px, airspace_span_px)


func _apply_drift(safe_dt: float, bounds: SafeAirspaceBounds) -> void:
	var max_h_speed: float = BASE_KEYBOARD_MAX_SPEED * framing_scale * maxf(speed_multiplier, 1.0)
	var activation_speed: float = DRIFT_ACTIVATION_FRACTION * max_h_speed
	var speed_blend: float = (
		smoothstep(activation_speed, max_h_speed, absf(velocity.x))
		if max_h_speed > activation_speed
		else 0.0
	)
	var tilt_blend: float = smoothstep(
		DRIFT_ANGLE_GATE_RAD, MAX_TILT_ANGLE_RAD, absf(tilt_angle_rad)
	)
	var blend: float = speed_blend * tilt_blend
	var target: Vector2 = drift.compute_target(tilt_angle_rad) * blend
	drift.step(target, safe_dt)

	# Keep lateral drift velocity subtle (<= 15% of max_h_speed) and never fighting
	# active horizontal velocity or yanking the UFO backward when stopping/reversing.
	var max_drift_vx: float = MAX_DRIFT_SPEED_FRACTION * max_h_speed
	drift.drift_velocity.x = clampf(drift.drift_velocity.x, -max_drift_vx, max_drift_vx)
	var applied_vx: float = drift.drift_velocity.x
	if applied_vx * velocity.x < 0.0:
		applied_vx = 0.0
	else:
		var rest_speed: float = DRIFT_REST_FRACTION * max_h_speed
		if rest_speed > 0.0 and absf(velocity.x) < rest_speed:
			applied_vx *= absf(velocity.x) / rest_speed

	position = bounds.clamp_position(
		position + Vector2(applied_vx, drift.drift_velocity.y) * safe_dt
	)


func step_drift_leveling(dt: float) -> void:
	drift.level_to_zero(dt)


func reset_drift() -> void:
	drift.reset()
