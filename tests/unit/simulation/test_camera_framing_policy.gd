extends GutTest

# Pure-domain unit tests for CameraFramingPolicy (008-dynamic-camera-ufo-scaling, US1).
# Covers zoom = 1.0 / framing_scale, ground-horizon vertical anchor invariance,
# horizontal deadzone follow, world_bounded clamping, and NaN/INF sanitization.

const POLICY_PATH: String = "res://src/core/simulation/camera_framing_policy.gd"


func _make_policy() -> RefCounted:
	if not ResourceLoader.exists(POLICY_PATH):
		return null
	var script: Script = load(POLICY_PATH)
	if script == null:
		return null
	return script.new()


func test_zoom_is_inverse_of_framing_scale_across_scales_1_to_4() -> void:
	var policy: RefCounted = _make_policy()
	assert_not_null(policy, "CameraFramingPolicy script must exist at %s" % POLICY_PATH)
	if policy == null:
		return

	var scales: Array[float] = [1.0, 1.25, 1.6, 2.1]
	for framing_scale: float in scales:
		var result: Variant = policy.call("compute_framing", 960.0, 960.0, framing_scale, 0.016)
		assert_not_null(result)
		var zoom: Vector2 = result.get("zoom")
		var expected_zoom: float = 1.0 / framing_scale
		assert_almost_eq(zoom.x, expected_zoom, 1e-5, "zoom.x must equal 1.0 / framing_scale")
		assert_almost_eq(zoom.y, expected_zoom, 1e-5, "zoom.y must equal 1.0 / framing_scale")


func test_ground_horizon_vertical_anchor_invariant_across_scales() -> void:
	var policy: RefCounted = _make_policy()
	assert_not_null(policy, "CameraFramingPolicy script must exist at %s" % POLICY_PATH)
	if policy == null:
		return

	var viewport_size: Vector2 = Vector2(1920.0, 1080.0)
	var ground_y: float = 820.0
	var base_camera_y: float = viewport_size.y * 0.5
	var ground_offset_screen_y: float = ground_y - base_camera_y

	var scales: Array[float] = [1.0, 1.25, 1.6, 2.1]
	for framing_scale: float in scales:
		var result: Variant = policy.call("compute_framing", 960.0, 960.0, framing_scale, 0.016)
		assert_not_null(result)
		var cam_pos: Vector2 = result.get("camera_position")
		var expected_y: float = ground_y - (ground_offset_screen_y * framing_scale)
		assert_almost_eq(
			cam_pos.y,
			expected_y,
			1e-3,
			"camera_position.y must anchor ground_y at the lower screen fraction"
		)
		var screen_ground_y: float = (ground_y - cam_pos.y) / framing_scale + base_camera_y
		assert_almost_eq(
			screen_ground_y,
			ground_y,
			1e-3,
			"ground_y must remain anchored at the same screen-space Y across scales"
		)


func test_horizontal_deadzone_follow_and_scroll_active() -> void:
	var policy: RefCounted = _make_policy()
	assert_not_null(policy, "CameraFramingPolicy script must exist at %s" % POLICY_PATH)
	if policy == null:
		return

	# Within central 1/3 deadzone around camera_x = 1920.0 at framing_scale = 1.0
	var idle_result: Variant = policy.call("compute_framing", 1960.0, 1920.0, 1.0, 0.016)
	assert_not_null(idle_result)
	assert_false(bool(idle_result.get("scroll_active")), "target inside deadzone must not scroll")

	# Outside deadzone to the right
	var move_result: Variant = policy.call("compute_framing", 2600.0, 1920.0, 1.0, 0.016)
	assert_not_null(move_result)
	assert_true(bool(move_result.get("scroll_active")), "target outside deadzone must scroll")
	var cam_pos: Vector2 = move_result.get("camera_position")
	assert_gt(cam_pos.x, 1920.0, "camera_position.x must follow target to the right")


func test_world_bounded_clamps_visible_rect_within_stage_limits() -> void:
	var policy: RefCounted = _make_policy()
	assert_not_null(policy, "CameraFramingPolicy script must exist at %s" % POLICY_PATH)
	if policy == null:
		return

	policy.set("world_bounded", true)
	policy.set("world_min_x", 0.0)
	policy.set("world_max_x", 3840.0)
	policy.set("world_min_y", -1600.0)
	policy.set("world_max_y", 1400.0)

	# Attempt to push camera far left
	var left_res: Variant = policy.call("compute_framing", -5000.0, 0.0, 1.25, 0.016)
	assert_not_null(left_res)
	var left_rect: Rect2 = left_res.get("visible_world_rect")
	assert_gte(left_rect.position.x, -1e-3, "left edge must be clamped to world_min_x")

	# Attempt to push camera far right
	var right_res: Variant = policy.call("compute_framing", 9000.0, 3840.0, 1.25, 0.016)
	assert_not_null(right_res)
	var right_rect: Rect2 = right_res.get("visible_world_rect")
	assert_lte(
		right_rect.position.x + right_rect.size.x,
		3840.0 + 1e-3,
		"right edge must be clamped to world_max_x"
	)


func test_sanitizes_nan_inf_and_non_positive_inputs() -> void:
	var policy: RefCounted = _make_policy()
	assert_not_null(policy, "CameraFramingPolicy script must exist at %s" % POLICY_PATH)
	if policy == null:
		return

	var res_nan: Variant = policy.call("compute_framing", NAN, INF, NAN, -INF)
	assert_not_null(res_nan)
	var zoom_nan: Vector2 = res_nan.get("zoom")
	var pos_nan: Vector2 = res_nan.get("camera_position")
	assert_false(is_nan(zoom_nan.x) or is_inf(zoom_nan.x), "zoom.x must be finite")
	assert_gt(zoom_nan.x, 0.0, "zoom.x must be positive")
	assert_false(is_nan(pos_nan.x) or is_inf(pos_nan.x), "camera_position.x must be finite")
	assert_false(is_nan(pos_nan.y) or is_inf(pos_nan.y), "camera_position.y must be finite")

	var res_neg: Variant = policy.call("compute_framing", 960.0, 960.0, -2.0, 0.016)
	assert_not_null(res_neg)
	var zoom_neg: Vector2 = res_neg.get("zoom")
	assert_almost_eq(zoom_neg.x, 1.0, 1e-5, "non-positive framing_scale must fallback to 1.0")
