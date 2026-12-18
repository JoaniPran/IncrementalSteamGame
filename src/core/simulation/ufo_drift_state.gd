class_name UfoDriftState
extends RefCounted

const DAMPING_RATIO: float = 0.6
const NATURAL_FREQUENCY_RAD_PER_S: float = 20.0
const OVERSHOOT_FRACTION: float = 0.20
const DRIFT_ANGLE_GATE_RAD: float = deg_to_rad(10.0)
const MAX_TILT_ANGLE_RAD: float = 0.35
const MAX_DRIFT_LATERAL_FRACTION: float = 0.05
const MAX_DRIFT_LIFT_FRACTION: float = 0.10

var drift_offset: Vector2 = Vector2.ZERO
var drift_velocity: Vector2 = Vector2.ZERO
var visible_width_px: float = 1920.0
var airspace_span_px: float = 580.0


func configure(p_visible_width_px: float, p_airspace_span_px: float) -> void:
	if _is_finite(p_visible_width_px) and p_visible_width_px > 0.0:
		visible_width_px = p_visible_width_px
	if _is_finite(p_airspace_span_px) and p_airspace_span_px > 0.0:
		airspace_span_px = p_airspace_span_px


func compute_target(tilt_angle_rad: float) -> Vector2:
	if not _is_finite(tilt_angle_rad):
		return Vector2.ZERO
	var abs_tilt: float = absf(tilt_angle_rad)
	if abs_tilt <= DRIFT_ANGLE_GATE_RAD:
		return Vector2.ZERO
	var max_lateral_px: float = MAX_DRIFT_LATERAL_FRACTION * visible_width_px
	var max_lift_px: float = MAX_DRIFT_LIFT_FRACTION * airspace_span_px
	var lateral_frac: float = clampf(
		(abs_tilt - DRIFT_ANGLE_GATE_RAD) / (MAX_TILT_ANGLE_RAD - DRIFT_ANGLE_GATE_RAD),
		0.0,
		1.0
	)
	var lift_frac: float = clampf(
		(sin(abs_tilt) - sin(DRIFT_ANGLE_GATE_RAD))
		/ (sin(MAX_TILT_ANGLE_RAD) - sin(DRIFT_ANGLE_GATE_RAD)),
		0.0,
		1.0
	)
	return Vector2(
		signf(tilt_angle_rad) * max_lateral_px * lateral_frac,
		-max_lift_px * lift_frac
	)


func step(target: Vector2, dt: float) -> void:
	if not _is_finite(dt) or dt <= 0.0:
		return
	var safe_dt: float = minf(dt, SimulationEngine.MAX_FRAME_DELTA)
	var max_lateral_px: float = MAX_DRIFT_LATERAL_FRACTION * visible_width_px
	var max_lift_px: float = MAX_DRIFT_LIFT_FRACTION * airspace_span_px

	var target_x: float = _sanitize_component(target.x, -max_lateral_px, max_lateral_px)
	var target_y: float = _sanitize_component(target.y, -max_lift_px, 0.0)

	var x_result: Vector2 = _integrate_axis(
		drift_offset.x, drift_velocity.x, target_x, -max_lateral_px, max_lateral_px, safe_dt
	)
	var y_result: Vector2 = _integrate_axis(
		drift_offset.y, drift_velocity.y, target_y, -max_lift_px, 0.0, safe_dt
	)
	drift_offset = Vector2(x_result.x, y_result.x)
	drift_velocity = Vector2(x_result.y, y_result.y)


func level_to_zero(dt: float) -> void:
	step(Vector2.ZERO, dt)


func reset() -> void:
	drift_offset = Vector2.ZERO
	drift_velocity = Vector2.ZERO


func _integrate_axis(
	offset: float,
	velocity: float,
	target: float,
	min_val: float,
	max_val: float,
	safe_dt: float,
) -> Vector2:
	var zeta: float = DAMPING_RATIO
	var wn: float = NATURAL_FREQUENCY_RAD_PER_S
	var alpha: float = zeta * wn
	var damped_omega: float = wn * sqrt(1.0 - (zeta * zeta))

	var x0: float = offset - target
	var v0: float = velocity
	var amplitude: float = x0
	var phase_amp: float = (v0 + (alpha * x0)) / damped_omega

	var decay: float = exp(-alpha * safe_dt)
	var cos_term: float = cos(damped_omega * safe_dt)
	var sin_term: float = sin(damped_omega * safe_dt)

	var x_t: float = decay * ((amplitude * cos_term) + (phase_amp * sin_term))
	var x_dot_t: float = (
		decay
		* (
			((phase_amp * damped_omega) - (amplitude * alpha)) * cos_term
			- ((amplitude * damped_omega) + (phase_amp * alpha)) * sin_term
		)
	)

	var raw_offset: float = target + x_t
	if raw_offset > max_val or raw_offset < min_val:
		return Vector2(clampf(raw_offset, min_val, max_val), 0.0)
	# FR-007: once the drift falls inside a sub-pixel deadband around its target,
	# snap it to rest (zero velocity) to fully damp residual inertia without
	# sustained micro-oscillation around the target.
	if absf(x_dot_t) < 0.01 and absf(raw_offset - target) < 0.01:
		return Vector2(target, 0.0)
	return Vector2(raw_offset, x_dot_t)


func _sanitize_component(value: float, min_val: float, max_val: float) -> float:
	if not _is_finite(value):
		return 0.0
	return clampf(value, min_val, max_val)


static func _is_finite(value: float) -> bool:
	return not is_nan(value) and not is_inf(value)
