extends GutTest


func _make_state() -> UfoDriftState:
	return UfoDriftState.new()


func _max_lateral(state: UfoDriftState) -> float:
	return UfoDriftState.MAX_DRIFT_LATERAL_FRACTION * state.visible_width_px


func _max_lift(state: UfoDriftState) -> float:
	return UfoDriftState.MAX_DRIFT_LIFT_FRACTION * state.airspace_span_px


func _closed_form_component(target: float, t: float, min_val: float, max_val: float) -> float:
	var zeta: float = UfoDriftState.DAMPING_RATIO
	var wn: float = UfoDriftState.NATURAL_FREQUENCY_RAD_PER_S
	var alpha: float = zeta * wn
	var wd: float = wn * sqrt(1.0 - zeta * zeta)
	var a: float = -target
	var b: float = (0.0 + alpha * a) / wd
	var x: float = exp(-alpha * t) * (a * cos(wd * t) + b * sin(wd * t))
	return clampf(target + x, min_val, max_val)


func test_constants_match_data_model() -> void:
	assert_almost_eq(UfoDriftState.DAMPING_RATIO, 0.6, 1e-6)
	assert_gt(UfoDriftState.DAMPING_RATIO, 0.0, "damping ratio must be positive")
	assert_lt(UfoDriftState.DAMPING_RATIO, 1.0, "damping ratio must be underdamped (< 1)")
	assert_almost_eq(UfoDriftState.NATURAL_FREQUENCY_RAD_PER_S, 20.0, 1e-6)
	assert_gt(UfoDriftState.NATURAL_FREQUENCY_RAD_PER_S, 0.0, "natural frequency must be positive")
	assert_almost_eq(UfoDriftState.OVERSHOOT_FRACTION, 0.20, 1e-6)
	assert_almost_eq(UfoDriftState.DRIFT_ANGLE_GATE_RAD, deg_to_rad(10.0), 1e-6)
	assert_almost_eq(UfoDriftState.MAX_TILT_ANGLE_RAD, 0.35, 1e-6)
	assert_almost_eq(UfoDriftState.MAX_DRIFT_LATERAL_FRACTION, 0.05, 1e-6)
	assert_almost_eq(UfoDriftState.MAX_DRIFT_LIFT_FRACTION, 0.10, 1e-6)


func test_initial_state_matches_data_model_defaults() -> void:
	var drift: UfoDriftState = _make_state()
	assert_not_null(drift)
	assert_eq(drift.drift_offset, Vector2.ZERO)
	assert_eq(drift.drift_velocity, Vector2.ZERO)
	assert_almost_eq(drift.visible_width_px, 1920.0, 1e-6)
	assert_almost_eq(drift.airspace_span_px, 580.0, 1e-6)


func test_configure_sets_valid_bounds_and_recomputes_caps() -> void:
	var drift: UfoDriftState = _make_state()
	drift.configure(1000.0, 500.0)
	assert_almost_eq(drift.visible_width_px, 1000.0, 1e-6)
	assert_almost_eq(drift.airspace_span_px, 500.0, 1e-6)

	# MAX_LATERAL_PX = 5% of width = 50; MAX_LIFT_PX = 10% of span = 50
	var target: Vector2 = drift.compute_target(UfoDriftState.MAX_TILT_ANGLE_RAD)
	assert_almost_eq(target.x, 50.0, 1e-6)
	assert_almost_eq(target.y, -50.0, 1e-6)


func test_configure_ignores_non_finite_or_non_positive_values() -> void:
	var drift: UfoDriftState = _make_state()
	drift.configure(1000.0, 500.0)

	drift.configure(NAN, 300.0)
	assert_almost_eq(drift.visible_width_px, 1000.0, 1e-6, "NaN width must be a no-op")
	assert_almost_eq(drift.airspace_span_px, 300.0, 1e-6)

	drift.configure(INF, 0.0)
	assert_almost_eq(drift.visible_width_px, 1000.0, 1e-6, "INF width must be a no-op")
	assert_almost_eq(drift.airspace_span_px, 300.0, 1e-6, "zero span must be a no-op")

	drift.configure(0.0, -5.0)
	assert_almost_eq(drift.visible_width_px, 1000.0, 1e-6, "zero width must be a no-op")
	assert_almost_eq(drift.airspace_span_px, 300.0, 1e-6, "negative span must be a no-op")

	drift.configure(-1.0, NAN)
	assert_almost_eq(drift.visible_width_px, 1000.0, 1e-6, "negative width must be a no-op")
	assert_almost_eq(drift.airspace_span_px, 300.0, 1e-6, "NaN span must be a no-op")


func test_compute_target_zero_within_angle_gate() -> void:
	var drift: UfoDriftState = _make_state()
	assert_eq(drift.compute_target(0.0), Vector2.ZERO)
	assert_eq(drift.compute_target(deg_to_rad(5.0)), Vector2.ZERO)
	assert_eq(drift.compute_target(deg_to_rad(10.0)), Vector2.ZERO)
	assert_eq(drift.compute_target(-deg_to_rad(10.0)), Vector2.ZERO)


func test_compute_target_non_finite_tilt_returns_zero() -> void:
	var drift: UfoDriftState = _make_state()
	assert_eq(drift.compute_target(NAN), Vector2.ZERO)
	assert_eq(drift.compute_target(INF), Vector2.ZERO)
	assert_eq(drift.compute_target(-INF), Vector2.ZERO)


func test_compute_target_saturates_at_max_tilt() -> void:
	var drift: UfoDriftState = _make_state()
	var max_lateral: float = _max_lateral(drift)
	var max_lift: float = _max_lift(drift)

	var target: Vector2 = drift.compute_target(UfoDriftState.MAX_TILT_ANGLE_RAD)
	assert_almost_eq(target.x, max_lateral, 1e-6)
	assert_almost_eq(target.y, -max_lift, 1e-6)

	var beyond: Vector2 = drift.compute_target(0.8)
	assert_almost_eq(beyond.x, max_lateral, 1e-6, "beyond max tilt must saturate laterally")
	assert_almost_eq(beyond.y, -max_lift, 1e-6, "beyond max tilt must saturate lift")

	var negative: Vector2 = drift.compute_target(-UfoDriftState.MAX_TILT_ANGLE_RAD)
	assert_almost_eq(negative.x, -max_lateral, 1e-6)
	assert_almost_eq(
		negative.y, -max_lift, 1e-6, "lift must stay upward (negative) for negative tilt"
	)


func test_compute_target_matches_contract_formula() -> void:
	var drift: UfoDriftState = _make_state()
	var tilt: float = 0.26
	var gate: float = UfoDriftState.DRIFT_ANGLE_GATE_RAD
	var max_tilt: float = UfoDriftState.MAX_TILT_ANGLE_RAD
	var max_lateral: float = _max_lateral(drift)
	var max_lift: float = _max_lift(drift)

	var lateral_frac: float = clampf((absf(tilt) - gate) / (max_tilt - gate), 0.0, 1.0)
	var lift_frac: float = clampf(
		(sin(absf(tilt)) - sin(gate)) / (sin(max_tilt) - sin(gate)), 0.0, 1.0
	)
	var expected: Vector2 = Vector2(signf(tilt) * max_lateral * lateral_frac, -max_lift * lift_frac)

	var target: Vector2 = drift.compute_target(tilt)
	assert_almost_eq(target.x, expected.x, 1e-6)
	assert_almost_eq(target.y, expected.y, 1e-6)


func test_step_ignores_non_finite_or_non_positive_dt() -> void:
	var drift: UfoDriftState = _make_state()
	drift.step(Vector2(50.0, -30.0), NAN)
	drift.step(Vector2(50.0, -30.0), INF)
	drift.step(Vector2(50.0, -30.0), 0.0)
	drift.step(Vector2(50.0, -30.0), -0.1)
	assert_eq(drift.drift_offset, Vector2.ZERO, "invalid dt must be a no-op")
	assert_eq(drift.drift_velocity, Vector2.ZERO, "invalid dt must be a no-op")


func test_step_clamps_dt_to_max_frame_delta() -> void:
	var spike: UfoDriftState = _make_state()
	spike.step(Vector2(50.0, -30.0), 5.0)
	var clamped: UfoDriftState = _make_state()
	clamped.step(Vector2(50.0, -30.0), SimulationEngine.MAX_FRAME_DELTA)
	assert_almost_eq(spike.drift_offset.x, clamped.drift_offset.x, 1e-9)
	assert_almost_eq(spike.drift_offset.y, clamped.drift_offset.y, 1e-9)
	assert_almost_eq(spike.drift_velocity.x, clamped.drift_velocity.x, 1e-9)
	assert_almost_eq(spike.drift_velocity.y, clamped.drift_velocity.y, 1e-9)


func test_step_treats_non_finite_target_component_as_zero() -> void:
	var nan_x: UfoDriftState = _make_state()
	nan_x.step(Vector2(NAN, -30.0), 0.1)
	var zero_x: UfoDriftState = _make_state()
	zero_x.step(Vector2(0.0, -30.0), 0.1)
	assert_almost_eq(nan_x.drift_offset.x, zero_x.drift_offset.x, 1e-9, "NaN target.x -> 0.0")

	var inf_y: UfoDriftState = _make_state()
	inf_y.step(Vector2(50.0, INF), 0.1)
	var zero_y: UfoDriftState = _make_state()
	zero_y.step(Vector2(50.0, 0.0), 0.1)
	assert_almost_eq(inf_y.drift_offset.y, zero_y.drift_offset.y, 1e-9, "INF target.y -> 0.0")


func test_step_clamps_target_to_bounds() -> void:
	var over_x: UfoDriftState = _make_state()
	over_x.step(Vector2(500.0, 0.0), 0.1)
	var at_max_x: UfoDriftState = _make_state()
	at_max_x.step(Vector2(_max_lateral(at_max_x), 0.0), 0.1)
	assert_almost_eq(
		over_x.drift_offset.x, at_max_x.drift_offset.x, 1e-9, "target.x clamps to +5% width"
	)

	var over_y: UfoDriftState = _make_state()
	over_y.step(Vector2(0.0, 100.0), 0.1)
	assert_almost_eq(
		over_y.drift_offset.y, 0.0, 1e-9, "positive target.y clamps to 0 (lift is upward-only)"
	)

	var under_y: UfoDriftState = _make_state()
	under_y.step(Vector2(0.0, -500.0), 0.1)
	var at_min_y: UfoDriftState = _make_state()
	at_min_y.step(Vector2(0.0, -_max_lift(at_min_y)), 0.1)
	assert_almost_eq(
		under_y.drift_offset.y, at_min_y.drift_offset.y, 1e-9, "target.y clamps to -10% span"
	)


func test_step_matches_closed_form_analytical_solution() -> void:
	var drift: UfoDriftState = _make_state()
	var target: Vector2 = Vector2(50.0, -30.0)
	var dt: float = 0.1
	drift.step(target, dt)

	var min_lateral: float = -_max_lateral(drift)
	var max_lateral: float = _max_lateral(drift)
	var min_lift: float = -_max_lift(drift)

	var expected_x: float = _closed_form_component(target.x, dt, min_lateral, max_lateral)
	var expected_y: float = _closed_form_component(target.y, dt, min_lift, 0.0)
	assert_almost_eq(
		drift.drift_offset.x, expected_x, 1e-4, "step must use closed-form solution (x)"
	)
	assert_almost_eq(
		drift.drift_offset.y, expected_y, 1e-4, "step must use closed-form solution (y)"
	)


func test_step_hard_clamp_pins_offset_and_zeroes_velocity_per_axis() -> void:
	var max_lateral: float = UfoDriftState.MAX_DRIFT_LATERAL_FRACTION * 1920.0
	var max_lift: float = UfoDriftState.MAX_DRIFT_LIFT_FRACTION * 580.0

	var lateral: UfoDriftState = _make_state()
	for _i: int in range(120):
		lateral.step(Vector2(max_lateral, 0.0), 0.005)
	assert_almost_eq(
		lateral.drift_offset.x, max_lateral, 1e-6, "lateral clamp pins exact +5% width"
	)
	assert_almost_eq(lateral.drift_velocity.x, 0.0, 1e-6, "clamped lateral axis must zero velocity")

	var lift: UfoDriftState = _make_state()
	for _i: int in range(120):
		lift.step(Vector2(0.0, -max_lift), 0.005)
	assert_almost_eq(lift.drift_offset.y, -max_lift, 1e-6, "lift clamp pins exact -10% span")
	assert_almost_eq(lift.drift_velocity.y, 0.0, 1e-6, "clamped lift axis must zero velocity")
	assert_lte(lift.drift_offset.y, 0.0, "drift lift must never become positive")


func test_step_overshoot_stays_within_fraction() -> void:
	var target_x: float = 50.0
	var drift: UfoDriftState = _make_state()
	var peak: float = 0.0
	for _i: int in range(80):
		drift.step(Vector2(target_x, 0.0), 0.005)
		peak = maxf(peak, drift.drift_offset.x)
	assert_gt(peak, target_x, "underdamped drift must overshoot a positive step")
	assert_lte(
		peak,
		target_x * (1.0 + UfoDriftState.OVERSHOOT_FRACTION),
		"overshoot must stay within OVERSHOOT_FRACTION of the target"
	)


func test_step_settles_within_declared_time() -> void:
	var drift: UfoDriftState = _make_state()
	var target: Vector2 = Vector2(50.0, -30.0)
	for _i: int in range(7):
		drift.step(target, 0.05)
	assert_lt(
		absf(drift.drift_offset.x - target.x),
		0.05 * absf(target.x),
		"lateral drift must settle within 0.35s (FR-007)"
	)
	assert_lt(
		absf(drift.drift_offset.y - target.y),
		0.05 * absf(target.y),
		"lift drift must settle within 0.35s (FR-007)"
	)


func test_30fps_vs_144fps_equivalence_under_two_percent() -> void:
	var target_a: Vector2 = Vector2(50.0, -30.0)
	var target_b: Vector2 = Vector2(-40.0, -20.0)

	var d30: UfoDriftState = _make_state()
	for _i: int in range(15):
		d30.step(target_a, 1.0 / 30.0)
	for _i: int in range(15):
		d30.step(target_b, 1.0 / 30.0)

	var d144: UfoDriftState = _make_state()
	for _i: int in range(72):
		d144.step(target_a, 1.0 / 144.0)
	for _i: int in range(72):
		d144.step(target_b, 1.0 / 144.0)

	var deviation: float = d30.drift_offset.distance_to(d144.drift_offset)
	var tolerance: float = 0.02 * d30.visible_width_px
	assert_lt(
		deviation,
		tolerance,
		"30 vs 144 FPS drift deviation must be < 2% of visible width (FR-009/SC-003)"
	)


func test_reset_returns_offset_and_velocity_to_zero() -> void:
	var drift: UfoDriftState = _make_state()
	for _i: int in range(30):
		drift.step(Vector2(50.0, -30.0), 0.01)
	drift.reset()
	assert_eq(drift.drift_offset, Vector2.ZERO)
	assert_eq(drift.drift_velocity, Vector2.ZERO)


func test_level_to_zero_drives_offset_toward_zero() -> void:
	var drift: UfoDriftState = _make_state()
	for _i: int in range(30):
		drift.step(Vector2(50.0, -30.0), 0.01)
	for _i: int in range(100):
		drift.level_to_zero(0.01)
	assert_almost_eq(drift.drift_offset.x, 0.0, 1e-3)
	assert_almost_eq(drift.drift_offset.y, 0.0, 1e-3)
	assert_almost_eq(drift.drift_velocity.x, 0.0, 1e-3)
	assert_almost_eq(drift.drift_velocity.y, 0.0, 1e-3)
