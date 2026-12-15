extends GutTest

const ScaleEvolutionTransition := preload("res://src/core/simulation/scale_evolution_transition.gd")


func test_initial_state_and_600ms_interpolation() -> void:
	var transition := ScaleEvolutionTransition.new()
	assert_false(transition.is_active)
	assert_eq(ScaleEvolutionTransition.DURATION_SECONDS, 0.6)

	transition.start(1, 2)
	assert_true(transition.is_active)
	assert_eq(transition.from_scale, 1)
	assert_eq(transition.to_scale, 2)
	assert_almost_eq(transition.elapsed_seconds, 0.0, 0.0001)
	assert_almost_eq(transition.progress, 0.0, 0.0001)

	var completed := transition.step(0.3, false)
	assert_false(completed)
	assert_true(transition.is_active)
	assert_almost_eq(transition.elapsed_seconds, 0.3, 0.0001)
	assert_true(transition.progress > 0.0 and transition.progress < 1.0)

	completed = transition.step(0.3, false)
	assert_true(completed)
	assert_false(transition.is_active)
	assert_almost_eq(transition.elapsed_seconds, 0.6, 0.0001)
	assert_almost_eq(transition.progress, 1.0, 0.0001)


func test_multi_scale_jump_extends_target_without_restarting_or_corrupting() -> void:
	var transition := ScaleEvolutionTransition.new()
	transition.start(1, 2)
	transition.step(0.2, false)
	transition.start(1, 3)
	assert_true(transition.is_active)
	assert_eq(transition.from_scale, 1)
	assert_eq(transition.to_scale, 3)


func test_pause_freezes_elapsed_and_progress_and_resumes_cleanly() -> void:
	var transition := ScaleEvolutionTransition.new()
	transition.start(1, 2)
	transition.step(0.2, false)
	var paused_elapsed := transition.elapsed_seconds
	var paused_progress := transition.progress

	var completed := transition.step(0.5, true)
	assert_false(completed)
	assert_true(transition.is_active)
	assert_almost_eq(transition.elapsed_seconds, paused_elapsed, 0.0001)
	assert_almost_eq(transition.progress, paused_progress, 0.0001)

	completed = transition.step(0.4, false)
	assert_true(completed)
	assert_false(transition.is_active)
	assert_almost_eq(transition.progress, 1.0, 0.0001)


func test_30fps_vs_144fps_equivalence_within_2_percent() -> void:
	var t30 := ScaleEvolutionTransition.new()
	var t144 := ScaleEvolutionTransition.new()
	t30.start(1, 3)
	t144.start(1, 3)

	# Simulate 0.3s at 30 FPS (9 frames) vs 144 FPS (43 frames)
	for i in range(9):
		t30.step(1.0 / 30.0, false)
	for i in range(43):
		t144.step(1.0 / 144.0, false)

	assert_almost_eq(
		t30.progress, t144.progress, 0.02, "30 FPS vs 144 FPS progress must be within 2%"
	)
