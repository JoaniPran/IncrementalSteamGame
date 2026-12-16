extends GutTest

const ScaleEvolutionTransition := preload("res://src/core/simulation/scale_evolution_transition.gd")
const ScaleProgressionConfig := preload("res://src/core/simulation/scale_progression_config.gd")
const SimulationEngine := preload("res://src/core/simulation/simulation_engine.gd")


func test_initial_state_and_default_1000ms_interpolation() -> void:
	var config := ScaleProgressionConfig.new()
	var transition := ScaleEvolutionTransition.new()
	assert_false(transition.is_active)
	assert_almost_eq(ScaleEvolutionTransition.DEFAULT_DURATION_SECONDS, 1.0, 1e-6)
	assert_almost_eq(ScaleEvolutionTransition.MIN_DURATION_SECONDS, 0.8, 1e-6)
	assert_almost_eq(ScaleEvolutionTransition.MAX_DURATION_SECONDS, 1.2, 1e-6)
	assert_almost_eq(transition.duration_seconds, 1.0, 1e-6)

	var reanchored: bool = transition.start(1, 2, config)
	assert_false(reanchored, "Initial start must not report reanchoring")
	assert_true(transition.is_active)
	assert_eq(transition.from_scale, 1)
	assert_eq(transition.to_scale, 2)
	assert_almost_eq(transition.elapsed_seconds, 0.0, 1e-4)
	assert_almost_eq(transition.progress, 0.0, 1e-4)

	# Step 0.5s in clamped increments (10 frames of 0.05s)
	var completed: bool = false
	for _i in range(10):
		completed = transition.step(0.05, false)
	assert_false(completed)
	assert_true(transition.is_active)
	assert_almost_eq(transition.elapsed_seconds, 0.5, 1e-4)
	assert_almost_eq(transition.progress, 0.5, 1e-4)

	# Complete remaining 0.5s
	for _i in range(10):
		completed = transition.step(0.05, false)
	assert_true(completed)
	assert_false(transition.is_active)
	assert_almost_eq(transition.elapsed_seconds, 1.0, 1e-4)
	assert_almost_eq(transition.progress, 1.0, 1e-4)
	var factors := transition.get_current_factors()
	assert_almost_eq(factors.framing_scale, config.get_framing_scale(2), 1e-4)
	assert_almost_eq(factors.ufo_visual_scale, config.get_ufo_visual_scale(2), 1e-4)
	assert_almost_eq(factors.beam_width_mult, config.get_beam_width_mult(2), 1e-4)
	assert_almost_eq(factors.suction_capacity_mult, config.get_suction_capacity_mult(2), 1e-4)
	assert_almost_eq(factors.drone_scale_mult, config.get_drone_scale_mult(2), 1e-4)


func test_duration_clamping_and_sanitization() -> void:
	var transition := ScaleEvolutionTransition.new()
	transition.set_duration(0.2)
	assert_almost_eq(transition.duration_seconds, 0.8, 1e-6)
	transition.set_duration(3.5)
	assert_almost_eq(transition.duration_seconds, 1.2, 1e-6)
	transition.set_duration(0.95)
	assert_almost_eq(transition.duration_seconds, 0.95, 1e-6)
	transition.set_duration(NAN)
	assert_almost_eq(transition.duration_seconds, 1.0, 1e-6)
	transition.set_duration(INF)
	assert_almost_eq(transition.duration_seconds, 1.0, 1e-6)
	transition.set_duration(-1.0)
	assert_almost_eq(transition.duration_seconds, 1.0, 1e-6)


func test_multi_threshold_jump_interpolates_directly_to_target() -> void:
	var config := ScaleProgressionConfig.new()
	var transition := ScaleEvolutionTransition.new()
	var reanchored: bool = transition.start(1, 3, config)
	assert_false(reanchored)
	assert_eq(transition.from_scale, 1)
	assert_eq(transition.to_scale, 3)

	for _i in range(20):
		transition.step(0.05, false)
	assert_false(transition.is_active)
	assert_almost_eq(
		transition.get_current_factors().framing_scale, config.get_framing_scale(3), 1e-4
	)


func test_mid_transition_reanchoring_preserves_continuous_factors() -> void:
	var config := ScaleProgressionConfig.new()
	var transition := ScaleEvolutionTransition.new()
	transition.start(1, 2, config)

	# Advance halfway through 1 -> 2
	for _i in range(10):
		transition.step(0.05, false)
	var mid_framing: float = transition.get_current_factors().framing_scale
	var mid_ufo: float = transition.get_current_factors().ufo_visual_scale
	assert_gt(mid_framing, config.get_framing_scale(1))
	assert_lt(mid_framing, config.get_framing_scale(2))

	# Re-anchor to scale 3 while active
	var reanchored: bool = transition.start(2, 3, config)
	assert_true(reanchored, "Mid-transition upgrade must report reanchored == true")
	assert_true(transition.is_active)
	assert_eq(transition.from_scale, 2)
	assert_eq(transition.to_scale, 3)
	assert_almost_eq(transition.elapsed_seconds, 0.0, 1e-6)
	assert_almost_eq(transition.progress, 0.0, 1e-6)
	assert_almost_eq(transition.start_factors.framing_scale, mid_framing, 1e-6)
	assert_almost_eq(transition.current_factors.framing_scale, mid_framing, 1e-6)
	assert_almost_eq(transition.current_factors.ufo_visual_scale, mid_ufo, 1e-6)


func test_pause_freezes_elapsed_and_progress_and_resumes_cleanly() -> void:
	var config := ScaleProgressionConfig.new()
	var transition := ScaleEvolutionTransition.new()
	transition.start(1, 2, config)
	for _i in range(6):
		transition.step(0.05, false)
	var paused_elapsed: float = transition.elapsed_seconds
	var paused_progress: float = transition.progress
	var paused_framing: float = transition.get_current_factors().framing_scale

	var completed: bool = transition.step(0.5, true)
	assert_false(completed)
	assert_true(transition.is_active)
	assert_almost_eq(transition.elapsed_seconds, paused_elapsed, 1e-6)
	assert_almost_eq(transition.progress, paused_progress, 1e-6)
	assert_almost_eq(transition.get_current_factors().framing_scale, paused_framing, 1e-6)

	for _i in range(14):
		completed = transition.step(0.05, false)
	assert_true(completed)
	assert_false(transition.is_active)
	assert_almost_eq(transition.progress, 1.0, 1e-6)


func test_30fps_vs_144fps_equivalence_within_2_percent() -> void:
	var config := ScaleProgressionConfig.new()
	var t30 := ScaleEvolutionTransition.new()
	var t144 := ScaleEvolutionTransition.new()
	t30.start(1, 3, config)
	t144.start(1, 3, config)

	# Simulate 0.5s at 30 FPS (15 frames) vs 144 FPS (72 frames)
	for _i in range(15):
		t30.step(1.0 / 30.0, false)
	for _i in range(72):
		t144.step(1.0 / 144.0, false)

	assert_almost_eq(
		t30.progress, t144.progress, 0.02, "30 FPS vs 144 FPS progress must be within 2%"
	)
	assert_almost_eq(
		t30.get_current_factors().framing_scale,
		t144.get_current_factors().framing_scale,
		0.02,
		"30 FPS vs 144 FPS framing_scale must be within 2%"
	)


func test_max_frame_delta_clamps_spike() -> void:
	var config := ScaleProgressionConfig.new()
	var transition := ScaleEvolutionTransition.new()
	transition.start(1, 2, config)

	var completed: bool = transition.step(5.0, false)
	assert_false(completed, "A single frame spike must be clamped by MAX_FRAME_DELTA")
	assert_true(transition.is_active)
	assert_almost_eq(
		transition.elapsed_seconds,
		SimulationEngine.MAX_FRAME_DELTA,
		1e-6,
		"Elapsed time must advance by at most MAX_FRAME_DELTA"
	)


func test_snap_to_scale_sets_factors_immediately_without_animation() -> void:
	var config := ScaleProgressionConfig.new()
	var transition := ScaleEvolutionTransition.new()
	transition.start(1, 2, config)
	transition.step(0.05, false)

	transition.snap_to_scale(3, config)
	assert_false(transition.is_active)
	assert_eq(transition.from_scale, 3)
	assert_eq(transition.to_scale, 3)
	assert_almost_eq(transition.progress, 1.0, 1e-6)
	assert_almost_eq(
		transition.get_current_factors().framing_scale, config.get_framing_scale(3), 1e-6
	)
	assert_almost_eq(
		transition.start_factors.framing_scale, config.get_framing_scale(3), 1e-6
	)
	assert_almost_eq(
		transition.target_factors.framing_scale, config.get_framing_scale(3), 1e-6
	)
