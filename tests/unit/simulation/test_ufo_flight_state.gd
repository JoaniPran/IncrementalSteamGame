extends GutTest


func _make_default_bounds() -> SafeAirspaceBounds:
	return SafeAirspaceBounds.from_viewport(Vector2(1920.0, 1080.0), 1.0, 820.0)


func test_initial_state_matches_data_model_defaults() -> void:
	var flight: UfoFlightState = UfoFlightState.new()
	assert_not_null(flight)
	assert_eq(flight.position, IncursionSession.ZONE_1_UFO_SPAWN_ANCHOR)
	assert_eq(flight.velocity, Vector2.ZERO)
	assert_eq(flight.control_mode, UfoFlightState.ControlMode.MOUSE)
	assert_eq(flight.target_world_pos, flight.position)
	assert_eq(flight.keyboard_entry_mouse_pos, flight.position)
	assert_almost_eq(flight.tilt_angle_rad, 0.0, 1e-6)
	assert_almost_eq(flight.framing_scale, 1.0, 1e-6)


func test_exponential_cursor_tracking_is_fps_independent_30_vs_144() -> void:
	var bounds: SafeAirspaceBounds = _make_default_bounds()
	var start_pos: Vector2 = Vector2(400.0, 200.0)
	var target_pos: Vector2 = Vector2(1400.0, 500.0)

	var flight_30: UfoFlightState = UfoFlightState.new(start_pos)
	for _i: int in range(15):
		flight_30.step(1.0 / 30.0, target_pos, Vector2.ZERO, bounds)

	var flight_144: UfoFlightState = UfoFlightState.new(start_pos)
	for _i: int in range(72):
		flight_144.step(1.0 / 144.0, target_pos, Vector2.ZERO, bounds)

	var total_distance: float = start_pos.distance_to(target_pos)
	var deviation: float = flight_30.position.distance_to(flight_144.position)
	assert_lt(
		deviation / total_distance, 0.02, "30 FPS vs 144 FPS trajectory deviation must be < 2%"
	)


func test_delta_is_clamped_by_max_frame_delta_on_frame_spike() -> void:
	var bounds: SafeAirspaceBounds = _make_default_bounds()
	var start_pos: Vector2 = Vector2(400.0, 200.0)
	var target_pos: Vector2 = Vector2(1400.0, 200.0)

	var flight_spike: UfoFlightState = UfoFlightState.new(start_pos)
	flight_spike.step(5.0, target_pos, Vector2.ZERO, bounds)

	var flight_clamped: UfoFlightState = UfoFlightState.new(start_pos)
	flight_clamped.step(SimulationEngine.MAX_FRAME_DELTA, target_pos, Vector2.ZERO, bounds)

	assert_almost_eq(flight_spike.position.x, flight_clamped.position.x, 1e-4)
	assert_almost_eq(flight_spike.position.y, flight_clamped.position.y, 1e-4)


func test_cursor_deadzone_under_2px_snaps_velocity_to_exact_zero_without_jitter() -> void:
	var bounds: SafeAirspaceBounds = _make_default_bounds()
	var start_pos: Vector2 = Vector2(960.0, 300.0)
	var flight: UfoFlightState = UfoFlightState.new(start_pos)

	var near_target: Vector2 = start_pos + Vector2(1.5, 0.0)
	flight.step(0.016, near_target, Vector2.ZERO, bounds)
	assert_eq(flight.velocity, Vector2.ZERO, "Velocity must be exact zero inside < 2 px deadzone")

	var pos_after_first: Vector2 = flight.position
	flight.step(0.016, near_target, Vector2.ZERO, bounds)
	assert_eq(flight.position, pos_after_first, "Position must not jitter inside deadzone")
	assert_eq(flight.velocity, Vector2.ZERO)


func test_keyboard_normalized_diagonal_and_opposite_keys_cancel_out() -> void:
	var bounds: SafeAirspaceBounds = _make_default_bounds()
	var start_pos: Vector2 = Vector2(960.0, 400.0)

	var flight_cardinal: UfoFlightState = UfoFlightState.new(start_pos)
	flight_cardinal.step(0.05, start_pos, Vector2(1.0, 0.0), bounds)

	var flight_diag: UfoFlightState = UfoFlightState.new(start_pos)
	flight_diag.step(0.05, start_pos, Vector2(1.0, 1.0), bounds)

	assert_eq(flight_diag.control_mode, UfoFlightState.ControlMode.KEYBOARD)
	assert_almost_eq(
		flight_diag.velocity.length(),
		flight_cardinal.velocity.length(),
		1e-3,
		"Diagonal keyboard input must be normalized to match cardinal speed"
	)

	# Opposite keys (A+D / W+S) cancel to Vector2.ZERO and decelerate smoothly
	var flight_cancel: UfoFlightState = UfoFlightState.new(start_pos)
	flight_cancel.step(0.05, start_pos, Vector2(1.0, 0.0), bounds)
	var speed_before: float = flight_cancel.velocity.length()
	assert_gt(speed_before, 0.0)
	flight_cancel.step(0.05, start_pos, Vector2.ZERO, bounds)
	assert_lt(flight_cancel.velocity.length(), speed_before)


func test_keyboard_release_decelerates_in_place_and_mouse_retakes_only_past_4_5px() -> void:
	var bounds: SafeAirspaceBounds = _make_default_bounds()
	var start_pos: Vector2 = Vector2(960.0, 300.0)
	var cursor_pos: Vector2 = Vector2(300.0, 300.0)
	var flight: UfoFlightState = UfoFlightState.new(start_pos)

	# Move right with keyboard while cursor sits far left
	flight.step(0.1, cursor_pos, Vector2(1.0, 0.0), bounds)
	assert_eq(flight.control_mode, UfoFlightState.ControlMode.KEYBOARD)
	var moved_x: float = flight.position.x
	assert_gt(moved_x, start_pos.x)

	# Release keyboard: decelerates in place, does NOT snap back to cursor_pos
	for _i: int in range(20):
		flight.step(0.05, cursor_pos, Vector2.ZERO, bounds)
	assert_eq(flight.control_mode, UfoFlightState.ControlMode.KEYBOARD)
	assert_eq(flight.velocity, Vector2.ZERO)
	assert_gte(flight.position.x, moved_x)

	# Small mouse jitter (<= 4.5 px) must NOT retake mouse mode
	flight.step(0.016, cursor_pos + Vector2(4.0, 0.0), Vector2.ZERO, bounds)
	assert_eq(flight.control_mode, UfoFlightState.ControlMode.KEYBOARD)

	# Deliberate mouse movement (> 4.5 px) retakes MOUSE mode
	flight.step(0.016, cursor_pos + Vector2(6.0, 0.0), Vector2.ZERO, bounds)
	assert_eq(flight.control_mode, UfoFlightState.ControlMode.MOUSE)


func test_framing_scale_scales_keyboard_speed_proportionally_and_clamps_tilt() -> void:
	var bounds_1x: SafeAirspaceBounds = SafeAirspaceBounds.from_viewport(
		Vector2(1920.0, 1080.0), 1.0, 820.0
	)
	var bounds_2x: SafeAirspaceBounds = SafeAirspaceBounds.from_viewport(
		Vector2(1920.0, 1080.0), 2.0, 820.0
	)

	var flight_1x: UfoFlightState = UfoFlightState.new(Vector2(960.0, 300.0))
	flight_1x.set_framing_scale(1.0)
	for _i: int in range(30):
		flight_1x.step(0.05, Vector2(960.0, 300.0), Vector2(1.0, 0.0), bounds_1x)

	var flight_2x: UfoFlightState = UfoFlightState.new(Vector2(960.0, 300.0))
	flight_2x.set_framing_scale(2.0)
	for _i: int in range(30):
		flight_2x.step(0.05, Vector2(960.0, 300.0), Vector2(1.0, 0.0), bounds_2x)

	assert_almost_eq(
		flight_2x.velocity.length(),
		flight_1x.velocity.length() * 2.0,
		1.0,
		"Doubling framing_scale must double world keyboard speed to keep crossing time constant"
	)

	flight_1x.set_tilt_angle(1.5)
	assert_almost_eq(flight_1x.tilt_angle_rad, 0.35, 1e-6)
	flight_1x.set_tilt_angle(-2.0)
	assert_almost_eq(flight_1x.tilt_angle_rad, -0.35, 1e-6)


func test_mouse_and_keyboard_share_identical_physics_pipeline_and_tilt() -> void:
	var bounds: SafeAirspaceBounds = SafeAirspaceBounds.new(
		80.0, 3760.0, 340.0, 740.0, 960.0, false
	)
	var start_pos: Vector2 = Vector2(960.0, 500.0)
	var mouse_flight: UfoFlightState = UfoFlightState.new(start_pos)
	var key_flight: UfoFlightState = UfoFlightState.new(start_pos)

	var far_right_target: Vector2 = Vector2(5000.0, 500.0)
	for _i: int in range(20):
		mouse_flight.step(0.016, far_right_target, Vector2.ZERO, bounds)
		key_flight.step(0.016, start_pos, Vector2.RIGHT, bounds)

	assert_almost_eq(
		mouse_flight.position.x,
		key_flight.position.x,
		1e-2,
		"Mouse and keyboard must travel identically under the unified physics pipeline"
	)
	assert_almost_eq(
		mouse_flight.velocity.length(),
		key_flight.velocity.length(),
		1e-3,
		"Mouse and keyboard must share identical acceleration and max speed"
	)
	assert_almost_eq(
		mouse_flight.tilt_angle_rad,
		key_flight.tilt_angle_rad,
		1e-4,
		"Mouse and keyboard must produce identical visual hull tilt"
	)
	assert_gt(mouse_flight.tilt_angle_rad, 0.0, "Moving right must tilt hull positively")


func test_mouse_smooth_deadzone_scales_direction_and_beam_activation_never_recenters() -> void:
	var start_pos: Vector2 = Vector2(1800.0, 500.0)
	var flight: UfoFlightState = UfoFlightState.new(start_pos)

	assert_eq(
		flight.compute_mouse_input_direction(start_pos + Vector2(1.5, 0.0)),
		Vector2.ZERO,
		"Inside inner deadzone (<= 2px), input_direction must be ZERO"
	)
	var mid_dir: Vector2 = flight.compute_mouse_input_direction(start_pos + Vector2(33.0, 0.0))
	assert_gt(mid_dir.x, 0.0)
	assert_lt(mid_dir.x, 1.0)
	var full_dir: Vector2 = flight.compute_mouse_input_direction(start_pos + Vector2(200.0, 0.0))
	assert_almost_eq(full_dir.x, 1.0, 1e-5)

	# Activating tractor beam (Spacebar) at an off-center position must never recenter UFO
	var session: IncursionSession = IncursionSession.create_zone_1()
	session.airspace_bounds = SafeAirspaceBounds.new(80.0, 3760.0, 340.0, 740.0, 960.0, false)
	session.belt_scroller_hover_altitude = 220.0
	session.flight_state.position = Vector2(2100.0, 520.0)
	session.flight_state.keyboard_entry_mouse_pos = Vector2(2100.0, 520.0)
	session.flight_state.control_mode = UfoFlightState.ControlMode.KEYBOARD

	var first_events: Array[StringName] = session.step_frame(
		0.016, Vector2(2100.0, 520.0), Vector2.ZERO, false
	)
	var second_events: Array[StringName] = session.step_frame(
		0.1, Vector2(2100.0, 520.0), Vector2.ZERO, true
	)
	assert_not_null(first_events)
	assert_not_null(second_events)

	assert_true(session.tractor_beam_active, "Beam must activate on fresh press")
	assert_almost_eq(
		session.flight_state.position.x, 2100.0, 1e-3, "Pressing Spacebar must never recenter UFO X"
	)
	assert_almost_eq(
		session.beam_state.ground_contact_point.x,
		2100.0,
		1e-3,
		"Beam ground contact must stay at current shadow X"
	)


func test_derive_tilt_target_proportional_and_clamped() -> void:
	assert_almost_eq(UfoFlightState.derive_tilt_target(0.0), 0.0, 1e-6)
	# 760 px/s * 0.00045 = 0.342 rad (below the 0.35 bound)
	assert_almost_eq(UfoFlightState.derive_tilt_target(760.0), 0.342, 1e-6)
	# Above the 0.35 rad bound clamps
	assert_almost_eq(UfoFlightState.derive_tilt_target(1000.0), 0.35, 1e-6)
	assert_almost_eq(UfoFlightState.derive_tilt_target(-1000.0), -0.35, 1e-6)


func test_step_derives_tilt_angle_from_horizontal_velocity() -> void:
	var bounds: SafeAirspaceBounds = _make_default_bounds()
	var start_pos: Vector2 = Vector2(400.0, 400.0)
	var flight: UfoFlightState = UfoFlightState.new(start_pos)
	for _i: int in range(60):
		flight.step(0.05, start_pos, Vector2(1.0, 0.0), bounds)
	assert_gt(flight.tilt_angle_rad, 0.0, "Moving right must bank the hull positive")
	assert_almost_eq(
		flight.tilt_angle_rad,
		UfoFlightState.derive_tilt_target(flight.velocity.x),
		0.01,
		"Tilt must converge to the velocity-derived target"
	)

	# Moving left banks negative
	var left_flight: UfoFlightState = UfoFlightState.new(start_pos)
	for _i: int in range(60):
		left_flight.step(0.05, start_pos, Vector2(-1.0, 0.0), bounds)
	assert_lt(left_flight.tilt_angle_rad, 0.0, "Moving left must bank the hull negative")


func test_speed_multiplier_slows_keyboard_and_restores() -> void:
	var bounds: SafeAirspaceBounds = _make_default_bounds()
	var start_pos: Vector2 = Vector2(400.0, 400.0)

	var full: UfoFlightState = UfoFlightState.new(start_pos)
	for _i: int in range(60):
		full.step(0.05, start_pos, Vector2(1.0, 0.0), bounds)

	var braked: UfoFlightState = UfoFlightState.new(start_pos)
	braked.speed_multiplier = 0.40
	for _i: int in range(60):
		braked.step(0.05, start_pos, Vector2(1.0, 0.0), bounds)

	assert_almost_eq(braked.velocity.x, full.velocity.x * 0.40, 1.0)
	assert_almost_eq(braked.speed_multiplier, 0.40, 1e-6)


func test_speed_multiplier_slows_mouse_approach() -> void:
	var bounds: SafeAirspaceBounds = _make_default_bounds()
	var start_pos: Vector2 = Vector2(400.0, 200.0)
	var target_pos: Vector2 = Vector2(1400.0, 200.0)

	var full: UfoFlightState = UfoFlightState.new(start_pos)
	full.step(0.05, target_pos, Vector2.ZERO, bounds)

	var braked: UfoFlightState = UfoFlightState.new(start_pos)
	braked.speed_multiplier = 0.40
	braked.step(0.05, target_pos, Vector2.ZERO, bounds)

	assert_lt(
		braked.position.x, full.position.x, "Braking multiplier must slow cursor-follow approach"
	)


func test_set_tilt_angle_clamps_strictly_to_unified_max() -> void:
	var flight: UfoFlightState = UfoFlightState.new()
	flight.set_tilt_angle(0.35)
	assert_almost_eq(flight.tilt_angle_rad, 0.35, 1e-6)
	flight.set_tilt_angle(-0.35)
	assert_almost_eq(flight.tilt_angle_rad, -0.35, 1e-6)
	flight.set_tilt_angle(1.5)
	assert_almost_eq(flight.tilt_angle_rad, 0.35, 1e-6, "set_tilt_angle must clamp hard to +0.35")
	flight.set_tilt_angle(-2.0)
	assert_almost_eq(flight.tilt_angle_rad, -0.35, 1e-6, "set_tilt_angle must clamp hard to -0.35")


func test_set_tilt_angle_ignores_non_finite_input() -> void:
	var flight: UfoFlightState = UfoFlightState.new()
	flight.set_tilt_angle(0.2)
	flight.set_tilt_angle(NAN)
	assert_almost_eq(flight.tilt_angle_rad, 0.2, 1e-6, "NaN must be a no-op")
	flight.set_tilt_angle(INF)
	assert_almost_eq(flight.tilt_angle_rad, 0.2, 1e-6, "INF must be a no-op")


func test_derive_tilt_target_sanitizes_non_finite_velocity() -> void:
	assert_almost_eq(UfoFlightState.derive_tilt_target(NAN), 0.0, 1e-6)
	assert_almost_eq(UfoFlightState.derive_tilt_target(INF), 0.0, 1e-6)
	assert_almost_eq(UfoFlightState.derive_tilt_target(-INF), 0.0, 1e-6)


func test_step_tilt_leveling_converges_to_zero_without_moving_position() -> void:
	var flight: UfoFlightState = UfoFlightState.new(Vector2(960.0, 300.0))
	flight.set_tilt_angle(0.3)
	flight.velocity = Vector2(200.0, 0.0)
	var start_pos: Vector2 = flight.position
	for _i: int in range(60):
		flight.step_tilt_leveling(0.05)
	assert_almost_eq(flight.tilt_angle_rad, 0.0, 1e-3, "leveling must converge tilt to 0")
	assert_eq(flight.position, start_pos, "leveling must not move position")
	assert_eq(flight.velocity, Vector2(200.0, 0.0), "leveling must not touch velocity")


func test_framing_scale_gt_one_scales_speed_accel_decel_proportionally() -> void:
	var wide_bounds: SafeAirspaceBounds = SafeAirspaceBounds.new(
		-10000.0, 10000.0, -2000.0, 660.0, 820.0, true
	)
	var start_pos: Vector2 = Vector2(960.0, 300.0)

	# Single-step acceleration comparison
	var accel_1x: UfoFlightState = UfoFlightState.new(start_pos)
	accel_1x.set_framing_scale(1.0)
	accel_1x.step(0.05, start_pos, Vector2.RIGHT, wide_bounds)

	var accel_scale4: UfoFlightState = UfoFlightState.new(start_pos)
	accel_scale4.set_framing_scale(2.1)
	accel_scale4.step(0.05, start_pos, Vector2.RIGHT, wide_bounds)

	assert_almost_eq(
		accel_scale4.velocity.x,
		accel_1x.velocity.x * 2.1,
		1.0,
		"Acceleration must scale proportionally with framing_scale = 2.1"
	)

	# Steady-state max speed comparison
	for _i: int in range(30):
		accel_1x.step(0.05, start_pos, Vector2.RIGHT, wide_bounds)
		accel_scale4.step(0.05, start_pos, Vector2.RIGHT, wide_bounds)

	assert_almost_eq(
		accel_scale4.velocity.x,
		accel_1x.velocity.x * 2.1,
		1.0,
		"Max speed must scale proportionally with framing_scale = 2.1"
	)

	# Single-step deceleration comparison from steady-state speed
	var speed_1x_before: float = accel_1x.velocity.x
	var speed_s4_before: float = accel_scale4.velocity.x
	accel_1x.step(0.05, start_pos, Vector2.ZERO, wide_bounds)
	accel_scale4.step(0.05, start_pos, Vector2.ZERO, wide_bounds)
	var decel_1x_drop: float = speed_1x_before - accel_1x.velocity.x
	var decel_s4_drop: float = speed_s4_before - accel_scale4.velocity.x
	assert_almost_eq(
		decel_s4_drop,
		decel_1x_drop * 2.1,
		1.0,
		"Deceleration must scale proportionally with framing_scale = 2.1"
	)


func test_scaled_flight_clamps_delta_with_max_frame_delta() -> void:
	var wide_bounds: SafeAirspaceBounds = SafeAirspaceBounds.new(
		-10000.0, 10000.0, -2000.0, 660.0, 820.0, true
	)
	var start_pos: Vector2 = Vector2(960.0, 300.0)

	var spike_flight: UfoFlightState = UfoFlightState.new(start_pos)
	spike_flight.set_framing_scale(1.6)
	spike_flight.step(5.0, start_pos, Vector2.RIGHT, wide_bounds)

	var clamped_flight: UfoFlightState = UfoFlightState.new(start_pos)
	clamped_flight.set_framing_scale(1.6)
	clamped_flight.step(SimulationEngine.MAX_FRAME_DELTA, start_pos, Vector2.RIGHT, wide_bounds)

	assert_almost_eq(spike_flight.position.x, clamped_flight.position.x, 1e-4)
	assert_almost_eq(spike_flight.velocity.x, clamped_flight.velocity.x, 1e-4)


func test_scaled_flight_30_vs_144_fps_equivalence_under_two_percent() -> void:
	var wide_bounds: SafeAirspaceBounds = SafeAirspaceBounds.new(
		-10000.0, 10000.0, -2000.0, 660.0, 820.0, true
	)
	var start_pos: Vector2 = Vector2(400.0, 200.0)
	var target_pos: Vector2 = Vector2(2800.0, 500.0)

	var flight_30: UfoFlightState = UfoFlightState.new(start_pos)
	flight_30.set_framing_scale(2.1)
	for _i: int in range(15):
		flight_30.step(1.0 / 30.0, target_pos, Vector2.ZERO, wide_bounds)

	var flight_144: UfoFlightState = UfoFlightState.new(start_pos)
	flight_144.set_framing_scale(2.1)
	for _i: int in range(72):
		flight_144.step(1.0 / 144.0, target_pos, Vector2.ZERO, wide_bounds)

	var total_distance: float = start_pos.distance_to(target_pos)
	var deviation: float = flight_30.position.distance_to(flight_144.position)
	assert_lt(
		deviation / total_distance,
		0.02,
		"30 FPS vs 144 FPS scaled trajectory deviation must be < 2%"
	)
	assert_gt(
		flight_144.position.x - start_pos.x,
		500.0,
		"framing_scale = 2.1 must cover scaled distance proportionally"
	)


func test_drift_constants_match_data_model() -> void:
	assert_almost_eq(UfoFlightState.DRIFT_ACTIVATION_FRACTION, 0.25, 1e-6)
	assert_almost_eq(UfoFlightState.DRIFT_REST_FRACTION, 0.05, 1e-6)
	assert_almost_eq(UfoFlightState.DRIFT_ANGLE_GATE_RAD, deg_to_rad(10.0), 1e-6)


func test_initial_drift_state_is_configured() -> void:
	var flight: UfoFlightState = UfoFlightState.new()
	assert_not_null(flight.drift, "drift must be constructed in _init")
	assert_almost_eq(flight.drift_activation_fraction, 0.25, 1e-6)
	assert_almost_eq(flight.drift_rest_fraction, 0.05, 1e-6)


func test_configure_drift_delegates_to_drift_state() -> void:
	var flight: UfoFlightState = UfoFlightState.new()
	flight.configure_drift(1000.0, 500.0)
	assert_almost_eq(flight.drift.visible_width_px, 1000.0, 1e-6)
	assert_almost_eq(flight.drift.airspace_span_px, 500.0, 1e-6)


func test_no_drift_below_velocity_threshold_keeps_straight_trajectory() -> void:
	var bounds: SafeAirspaceBounds = _make_default_bounds()
	var start_pos: Vector2 = Vector2(960.0, 400.0)
	var flight: UfoFlightState = UfoFlightState.new(start_pos)
	flight.speed_multiplier = 0.1
	for _i: int in range(60):
		flight.step(0.05, start_pos, Vector2.RIGHT, bounds)
	assert_eq(flight.drift.drift_offset, Vector2.ZERO, "no drift below velocity threshold (FR-001)")
	assert_eq(flight.drift.drift_velocity, Vector2.ZERO)


func test_no_drift_when_tilt_below_angle_gate_even_if_velocity_high() -> void:
	var bounds: SafeAirspaceBounds = _make_default_bounds()
	var start_pos: Vector2 = Vector2(960.0, 400.0)
	var flight: UfoFlightState = UfoFlightState.new(start_pos)
	flight.speed_multiplier = 0.3
	for _i: int in range(120):
		flight.step(0.05, start_pos, Vector2.RIGHT, bounds)
	assert_gt(
		flight.velocity.x,
		UfoFlightState.DRIFT_ACTIVATION_FRACTION * UfoFlightState.BASE_KEYBOARD_MAX_SPEED,
		"velocity must exceed the activation threshold"
	)
	assert_lt(
		absf(flight.tilt_angle_rad),
		UfoFlightState.DRIFT_ANGLE_GATE_RAD,
		"tilt must remain below the angle gate"
	)
	assert_eq(flight.drift.drift_offset, Vector2.ZERO, "tilt gate must block drift (FR-002)")


func test_drift_activates_when_velocity_and_tilt_exceed_gates() -> void:
	var bounds: SafeAirspaceBounds = _make_default_bounds()
	var start_pos: Vector2 = Vector2(960.0, 400.0)
	var flight: UfoFlightState = UfoFlightState.new(start_pos)
	for _i: int in range(120):
		flight.step(0.05, start_pos, Vector2.RIGHT, bounds)
	assert_gt(
		flight.velocity.x,
		UfoFlightState.DRIFT_ACTIVATION_FRACTION * UfoFlightState.BASE_KEYBOARD_MAX_SPEED,
		"velocity must exceed the activation threshold"
	)
	assert_gt(absf(flight.tilt_angle_rad), UfoFlightState.DRIFT_ANGLE_GATE_RAD)
	assert_gt(flight.drift.drift_offset.x, 0.0, "drift must accumulate laterally at high speed")
	assert_lte(flight.drift.drift_offset.x, 0.05 * flight.drift.visible_width_px + 1e-6)


func test_step_drift_leveling_converges_drift_to_zero() -> void:
	var flight: UfoFlightState = UfoFlightState.new()
	flight.drift.drift_offset = Vector2(40.0, -20.0)
	flight.drift.drift_velocity = Vector2(10.0, -5.0)
	for _i: int in range(100):
		flight.step_drift_leveling(0.01)
	assert_almost_eq(flight.drift.drift_offset.x, 0.0, 1e-3)
	assert_almost_eq(flight.drift.drift_offset.y, 0.0, 1e-3)
	assert_almost_eq(flight.drift.drift_velocity.x, 0.0, 1e-3)
	assert_almost_eq(flight.drift.drift_velocity.y, 0.0, 1e-3)


func test_reset_drift_zeroes_drift_state() -> void:
	var flight: UfoFlightState = UfoFlightState.new()
	flight.drift.drift_offset = Vector2(40.0, -20.0)
	flight.drift.drift_velocity = Vector2(10.0, -5.0)
	flight.reset_drift()
	assert_eq(flight.drift.drift_offset, Vector2.ZERO)
	assert_eq(flight.drift.drift_velocity, Vector2.ZERO)


func test_drift_velocity_stays_bounded_and_never_fights_reversal() -> void:
	var bounds: SafeAirspaceBounds = _make_default_bounds()
	var start_pos: Vector2 = Vector2(960.0, 400.0)
	var flight: UfoFlightState = UfoFlightState.new(start_pos)
	var max_allowed_vx: float = (
		UfoFlightState.MAX_DRIFT_SPEED_FRACTION * UfoFlightState.BASE_KEYBOARD_MAX_SPEED
	)

	# Full speed left so drift accumulates negatively
	for _i: int in range(60):
		flight.step(1.0 / 60.0, start_pos, Vector2.LEFT, bounds)
		assert_lte(
			absf(flight.drift.drift_velocity.x),
			max_allowed_vx + 1e-3,
			"drift_velocity.x must stay bounded during acceleration"
		)

	# Sudden reversal right: drift_vx must stay bounded and never freeze/reverse pos_x
	for _i: int in range(40):
		var prev_x: float = flight.position.x
		flight.step(1.0 / 60.0, start_pos, Vector2.RIGHT, bounds)
		assert_lte(
			absf(flight.drift.drift_velocity.x),
			max_allowed_vx + 1e-3,
			"drift_velocity.x must stay bounded during hard reversal"
		)
		if flight.velocity.x < -10.0:
			assert_lt(flight.position.x, prev_x, "drift must not cancel negative velocity")
		elif flight.velocity.x > 10.0:
			assert_gt(flight.position.x, prev_x, "drift must not cancel positive velocity")
