extends GutTest


func test_constants_match_data_model() -> void:
	assert_gt(BeamPendulumState.DAMPING_RATIO, 0.0, "damping ratio must be positive")
	assert_lt(BeamPendulumState.DAMPING_RATIO, 1.0, "damping ratio must be underdamped (< 1)")
	assert_gt(
		BeamPendulumState.NATURAL_FREQUENCY_RAD_PER_S, 0.0, "natural frequency must be positive"
	)
	assert_almost_eq(BeamPendulumState.OVERSHOOT_FRACTION, 0.20, 1e-6)
	assert_almost_eq(BeamPendulumState.MIN_ANGLE_RAD, -0.18, 1e-6)
	assert_almost_eq(BeamPendulumState.MAX_ANGLE_RAD, 0.18, 1e-6)


func test_initial_state_is_zero() -> void:
	var pendulum: BeamPendulumState = BeamPendulumState.new()
	assert_not_null(pendulum)
	assert_almost_eq(pendulum.angle_rad, 0.0, 1e-6)
	assert_almost_eq(pendulum.angular_velocity_rad_per_s, 0.0, 1e-6)


func test_step_ignores_non_finite_or_non_positive_dt() -> void:
	var pendulum: BeamPendulumState = BeamPendulumState.new()
	var before_angle: float = pendulum.angle_rad
	var before_vel: float = pendulum.angular_velocity_rad_per_s
	pendulum.step(0.10, NAN)
	pendulum.step(0.10, INF)
	pendulum.step(0.10, 0.0)
	pendulum.step(0.10, -0.1)
	assert_almost_eq(pendulum.angle_rad, before_angle, 1e-12, "invalid dt must be a no-op")
	assert_almost_eq(
		pendulum.angular_velocity_rad_per_s, before_vel, 1e-12, "invalid dt must be a no-op"
	)


func test_step_clamps_dt_to_max_frame_delta() -> void:
	var spike: BeamPendulumState = BeamPendulumState.new()
	spike.step(0.10, 5.0)
	var clamped: BeamPendulumState = BeamPendulumState.new()
	clamped.step(0.10, SimulationEngine.MAX_FRAME_DELTA)
	assert_almost_eq(spike.angle_rad, clamped.angle_rad, 1e-9, "dt must clamp to MAX_FRAME_DELTA")
	assert_almost_eq(spike.angular_velocity_rad_per_s, clamped.angular_velocity_rad_per_s, 1e-9)


func test_step_treats_non_finite_target_as_zero() -> void:
	var nan_target: BeamPendulumState = BeamPendulumState.new()
	nan_target.step(NAN, 0.1)
	var inf_target: BeamPendulumState = BeamPendulumState.new()
	inf_target.step(INF, 0.1)
	var zero_target: BeamPendulumState = BeamPendulumState.new()
	zero_target.step(0.0, 0.1)
	assert_almost_eq(nan_target.angle_rad, zero_target.angle_rad, 1e-9, "NaN target -> 0.0")
	assert_almost_eq(inf_target.angle_rad, zero_target.angle_rad, 1e-9, "INF target -> 0.0")


func test_step_clamps_target_to_bounds() -> void:
	var over: BeamPendulumState = BeamPendulumState.new()
	over.step(0.5, 0.1)
	var at_max: BeamPendulumState = BeamPendulumState.new()
	at_max.step(BeamPendulumState.MAX_ANGLE_RAD, 0.1)
	assert_almost_eq(over.angle_rad, at_max.angle_rad, 1e-9, "target must clamp to +0.18")

	var under: BeamPendulumState = BeamPendulumState.new()
	under.step(-0.5, 0.1)
	var at_min: BeamPendulumState = BeamPendulumState.new()
	at_min.step(BeamPendulumState.MIN_ANGLE_RAD, 0.1)
	assert_almost_eq(under.angle_rad, at_min.angle_rad, 1e-9, "target must clamp to -0.18")


func _closed_form_angle(target: float, t: float) -> float:
	var zeta: float = BeamPendulumState.DAMPING_RATIO
	var wn: float = BeamPendulumState.NATURAL_FREQUENCY_RAD_PER_S
	var alpha: float = zeta * wn
	var wd: float = wn * sqrt(1.0 - zeta * zeta)
	var a: float = -target
	var b: float = (0.0 + alpha * a) / wd
	var x: float = exp(-alpha * t) * (a * cos(wd * t) + b * sin(wd * t))
	return clampf(target + x, BeamPendulumState.MIN_ANGLE_RAD, BeamPendulumState.MAX_ANGLE_RAD)


func test_step_matches_closed_form_analytical_solution() -> void:
	var pendulum: BeamPendulumState = BeamPendulumState.new()
	var target: float = 0.10
	var dt: float = 0.1
	pendulum.step(target, dt)
	var expected: float = _closed_form_angle(target, dt)
	assert_almost_eq(
		pendulum.angle_rad, expected, 1e-4, "step must use the closed-form analytical solution"
	)


func test_30fps_vs_144fps_equivalence() -> void:
	var target_a: float = 0.12
	var target_b: float = -0.05

	var p30: BeamPendulumState = BeamPendulumState.new()
	for _i: int in range(15):
		p30.step(target_a, 1.0 / 30.0)
	for _i: int in range(15):
		p30.step(target_b, 1.0 / 30.0)

	var p144: BeamPendulumState = BeamPendulumState.new()
	for _i: int in range(72):
		p144.step(target_a, 1.0 / 144.0)
	for _i: int in range(72):
		p144.step(target_b, 1.0 / 144.0)

	assert_almost_eq(p30.angle_rad, p144.angle_rad, 1e-3, "30 vs 144 FPS must be equivalent")
	assert_almost_eq(p30.angular_velocity_rad_per_s, p144.angular_velocity_rad_per_s, 1e-3)


func test_step_overshoot_stays_within_fraction() -> void:
	var target: float = 0.10
	var pendulum: BeamPendulumState = BeamPendulumState.new()
	var peak: float = 0.0
	for _i: int in range(60):
		pendulum.step(target, 0.005)
		peak = maxf(peak, pendulum.angle_rad)
	assert_gt(peak, target, "underdamped pendulum must overshoot a positive step")
	assert_lte(
		peak,
		target * (1.0 + BeamPendulumState.OVERSHOOT_FRACTION),
		"overshoot must stay within OVERSHOOT_FRACTION of the target"
	)


func test_step_overshoot_symmetric_for_negative_target() -> void:
	var target: float = -0.10
	var pendulum: BeamPendulumState = BeamPendulumState.new()
	var trough: float = 0.0
	for _i: int in range(60):
		pendulum.step(target, 0.005)
		trough = minf(trough, pendulum.angle_rad)
	assert_lt(trough, target, "underdamped pendulum must overshoot a negative step")
	assert_gte(
		trough,
		target * (1.0 + BeamPendulumState.OVERSHOOT_FRACTION),
		"negative overshoot must stay within OVERSHOOT_FRACTION"
	)


func test_hard_clamp_pins_angle_and_zeroes_velocity() -> void:
	var positive: BeamPendulumState = BeamPendulumState.new()
	for _i: int in range(60):
		positive.step(BeamPendulumState.MAX_ANGLE_RAD, 0.005)
	assert_almost_eq(positive.angle_rad, BeamPendulumState.MAX_ANGLE_RAD, 1e-6)
	assert_almost_eq(
		positive.angular_velocity_rad_per_s, 0.0, 1e-6, "clamp must zero angular velocity"
	)

	var negative: BeamPendulumState = BeamPendulumState.new()
	for _i: int in range(60):
		negative.step(BeamPendulumState.MIN_ANGLE_RAD, 0.005)
	assert_almost_eq(negative.angle_rad, BeamPendulumState.MIN_ANGLE_RAD, 1e-6)
	assert_almost_eq(
		negative.angular_velocity_rad_per_s, 0.0, 1e-6, "clamp must zero angular velocity"
	)


func test_reset_returns_angle_and_velocity_to_zero() -> void:
	var pendulum: BeamPendulumState = BeamPendulumState.new()
	for _i: int in range(30):
		pendulum.step(0.10, 0.01)
	pendulum.reset()
	assert_almost_eq(pendulum.angle_rad, 0.0, 1e-6)
	assert_almost_eq(pendulum.angular_velocity_rad_per_s, 0.0, 1e-6)


func test_level_to_zero_drives_angle_toward_zero() -> void:
	var pendulum: BeamPendulumState = BeamPendulumState.new()
	for _i: int in range(30):
		pendulum.step(0.10, 0.01)
	for _i: int in range(100):
		pendulum.level_to_zero(0.01)
	assert_almost_eq(pendulum.angle_rad, 0.0, 1e-3, "level_to_zero must converge to zero")
	assert_almost_eq(pendulum.angular_velocity_rad_per_s, 0.0, 1e-3)
