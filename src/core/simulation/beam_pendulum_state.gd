class_name BeamPendulumState
extends RefCounted

const DAMPING_RATIO: float = 0.6
const NATURAL_FREQUENCY_RAD_PER_S: float = 14.0
const OVERSHOOT_FRACTION: float = 0.20
const MIN_ANGLE_RAD: float = -0.18
const MAX_ANGLE_RAD: float = 0.18

var angle_rad: float = 0.0
var angular_velocity_rad_per_s: float = 0.0


func step(target_angle_rad: float, dt: float) -> void:
	if is_nan(dt) or is_inf(dt) or dt <= 0.0:
		return
	var safe_dt: float = minf(dt, SimulationEngine.MAX_FRAME_DELTA)
	var target: float = (
		0.0 if (is_nan(target_angle_rad) or is_inf(target_angle_rad)) else target_angle_rad
	)
	target = clampf(target, MIN_ANGLE_RAD, MAX_ANGLE_RAD)

	var zeta: float = DAMPING_RATIO
	var wn: float = NATURAL_FREQUENCY_RAD_PER_S
	var alpha: float = zeta * wn
	var damped_omega: float = wn * sqrt(1.0 - (zeta * zeta))

	var x0: float = angle_rad - target
	var v0: float = angular_velocity_rad_per_s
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

	var raw_angle: float = target + x_t
	if raw_angle > MAX_ANGLE_RAD or raw_angle < MIN_ANGLE_RAD:
		angle_rad = clampf(raw_angle, MIN_ANGLE_RAD, MAX_ANGLE_RAD)
		angular_velocity_rad_per_s = 0.0
	else:
		angle_rad = raw_angle
		angular_velocity_rad_per_s = x_dot_t


func level_to_zero(dt: float) -> void:
	step(0.0, dt)


func reset() -> void:
	angle_rad = 0.0
	angular_velocity_rad_per_s = 0.0
