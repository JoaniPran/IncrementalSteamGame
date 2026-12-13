extends GutTest

# Pure-domain tests for CameraHorizontalFollow (FR-014: central one-third
# horizontal deadzone + procedural terrain generation gate).
#
# Note on the vertical axis: the class operates exclusively on the `x`
# coordinate; it has no `y` field or method, so the vertical camera axis is
# never touched by the deadzone rule.


func _make_follow() -> CameraHorizontalFollow:
	return CameraHorizontalFollow.new(960.0, 8.0, 0.0, 3840.0)


func test_deadzone_half_width_is_one_sixth_of_visible_width() -> void:
	var follow: CameraHorizontalFollow = _make_follow()
	# visible width = 2 * 960 = 1920; deadzone = central third = 640; half = 320.
	assert_almost_eq(follow.get_deadzone_half_width(), 320.0, 1e-6)


func test_central_third_keeps_camera_immobile_and_no_scroll() -> void:
	var follow: CameraHorizontalFollow = _make_follow()
	var camera_x: float = 1920.0
	# Deadzone is [1600, 2240]; boundaries are inclusive.
	var targets: Array[float] = [1920.0, 1600.0, 2240.0, 1700.0, 2100.0]
	for target_x: float in targets:
		assert_true(follow.is_within_deadzone(target_x, camera_x))
		var result: CameraHorizontalFollow.StepResult = follow.step(target_x, camera_x, 0.016)
		assert_almost_eq(result.camera_x, camera_x, 1e-6, "camera must stay still inside deadzone")
		assert_false(result.scroll_active, "no terrain generation inside central third")


func test_crossing_left_edge_scrolls_and_moves_camera_left() -> void:
	var follow: CameraHorizontalFollow = _make_follow()
	var camera_x: float = 1920.0
	var target_x: float = 1500.0  # < 1600 (left threshold)
	assert_false(follow.is_within_deadzone(target_x, camera_x))
	assert_almost_eq(follow.get_scroll_target_x(target_x, camera_x), 1820.0, 1e-6)
	var result: CameraHorizontalFollow.StepResult = follow.step(target_x, camera_x, 0.016)
	assert_true(result.scroll_active, "crossing left threshold must trigger terrain generation")
	assert_lt(result.camera_x, camera_x, "camera must move left past the left threshold")


func test_crossing_right_edge_scrolls_and_moves_camera_right() -> void:
	var follow: CameraHorizontalFollow = _make_follow()
	var camera_x: float = 1920.0
	var target_x: float = 2400.0  # > 2240 (right threshold)
	assert_false(follow.is_within_deadzone(target_x, camera_x))
	assert_almost_eq(follow.get_scroll_target_x(target_x, camera_x), 2080.0, 1e-6)
	var result: CameraHorizontalFollow.StepResult = follow.step(target_x, camera_x, 0.016)
	assert_true(result.scroll_active, "crossing right threshold must trigger terrain generation")
	assert_gt(result.camera_x, camera_x, "camera must move right past the right threshold")


func test_camera_clamps_to_world_bounds() -> void:
	var follow: CameraHorizontalFollow = _make_follow()
	# min_cam_x = 0 + 960 = 960; max_cam_x = 3840 - 960 = 2880.
	assert_almost_eq(follow.get_clamped_camera_x(-500.0), 960.0, 1e-6)
	assert_almost_eq(follow.get_clamped_camera_x(99999.0), 2880.0, 1e-6)
	assert_almost_eq(follow.get_clamped_camera_x(1920.0), 1920.0, 1e-6)


func test_step_sanitizes_nan_inf_and_negative_delta() -> void:
	var follow: CameraHorizontalFollow = _make_follow()
	var camera_x: float = 1920.0

	var nan_result: CameraHorizontalFollow.StepResult = follow.step(NAN, camera_x, 0.016)
	assert_almost_eq(nan_result.camera_x, camera_x, 1e-6)
	assert_false(nan_result.scroll_active)

	var inf_result: CameraHorizontalFollow.StepResult = follow.step(INF, camera_x, 0.016)
	assert_almost_eq(inf_result.camera_x, camera_x, 1e-6)
	assert_false(inf_result.scroll_active)

	var negative_delta: CameraHorizontalFollow.StepResult = follow.step(1500.0, camera_x, -0.5)
	assert_almost_eq(negative_delta.camera_x, camera_x, 1e-6, "negative delta must not move camera")
	assert_true(negative_delta.scroll_active)


func test_is_within_deadzone_and_scroll_target_treat_nan_as_within() -> void:
	var follow: CameraHorizontalFollow = _make_follow()
	assert_true(follow.is_within_deadzone(NAN, 1920.0))
	assert_true(follow.is_within_deadzone(INF, 1920.0))
	assert_almost_eq(follow.get_scroll_target_x(NAN, 1920.0), 1920.0, 1e-6)


func test_repeated_steps_converge_to_scroll_target() -> void:
	var follow: CameraHorizontalFollow = _make_follow()
	var camera_x: float = 1920.0
	var target_x: float = 2400.0
	var expected: float = follow.get_clamped_camera_x(
		follow.get_scroll_target_x(target_x, camera_x)
	)
	assert_almost_eq(expected, 2080.0, 1e-6)

	var iterations: int = 0
	while iterations < 120:
		camera_x = follow.step(target_x, camera_x, 0.1).camera_x
		iterations += 1
	assert_almost_eq(camera_x, expected, 0.5, "camera must converge to the clamped scroll target")


func test_world_unbounded_does_not_clamp_camera_x() -> void:
	var follow: CameraHorizontalFollow = CameraHorizontalFollow.new(960.0, 8.0, 0.0, 3840.0, false)
	assert_false(follow.world_bounded)
	assert_almost_eq(follow.get_clamped_camera_x(-500.0), -500.0, 1e-6)
	assert_almost_eq(follow.get_clamped_camera_x(99999.0), 99999.0, 1e-6)
	assert_almost_eq(follow.get_clamped_camera_x(1920.0), 1920.0, 1e-6)


func test_world_unbounded_step_follows_far_target() -> void:
	var follow: CameraHorizontalFollow = CameraHorizontalFollow.new(960.0, 8.0, 0.0, 3840.0, false)
	var camera_x: float = 49000.0
	var target_x: float = 50000.0
	var result: CameraHorizontalFollow.StepResult = follow.step(target_x, camera_x, 0.016)
	assert_gt(result.camera_x, camera_x, "camera must move right without world clamp")
	assert_true(result.scroll_active)
