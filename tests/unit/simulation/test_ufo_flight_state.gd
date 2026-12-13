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
	var bounds_half: SafeAirspaceBounds = SafeAirspaceBounds.from_viewport(
		Vector2(1920.0, 1080.0), 0.5, 820.0
	)

	var flight_1x: UfoFlightState = UfoFlightState.new(Vector2(960.0, 300.0))
	flight_1x.set_framing_scale(1.0)
	for _i: int in range(30):
		flight_1x.step(0.05, Vector2(960.0, 300.0), Vector2(1.0, 0.0), bounds_1x)

	var flight_half: UfoFlightState = UfoFlightState.new(Vector2(960.0, 300.0))
	flight_half.set_framing_scale(0.5)
	for _i: int in range(30):
		flight_half.step(0.05, Vector2(960.0, 300.0), Vector2(1.0, 0.0), bounds_half)

	assert_almost_eq(
		flight_half.velocity.length(),
		flight_1x.velocity.length() * 2.0,
		1.0,
		"Halving framing_scale must double world keyboard speed to keep crossing time constant"
	)

	flight_1x.set_tilt_angle(1.5)
	assert_almost_eq(flight_1x.tilt_angle_rad, 0.6, 1e-6)
	flight_1x.set_tilt_angle(-2.0)
	assert_almost_eq(flight_1x.tilt_angle_rad, -0.6, 1e-6)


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
		braked.position.x,
		full.position.x,
		"Braking multiplier must slow cursor-follow approach"
	)
