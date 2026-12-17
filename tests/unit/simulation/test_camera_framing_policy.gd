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


func test_screen_to_world_projects_pointer_accurately_during_mid_transition_expansion() -> void:
	var policy: RefCounted = _make_policy()
	assert_not_null(policy, "CameraFramingPolicy script must exist at %s" % POLICY_PATH)
	if policy == null:
		return

	assert_true(
		policy.has_method("screen_to_world"),
		"CameraFramingPolicy must implement screen_to_world(screen_pos, camera_position, framing_scale)"
	)
	if not policy.has_method("screen_to_world"):
		return

	var viewport_half: Vector2 = Vector2(960.0, 540.0)
	var mid_transition_scales: Array[float] = [1.0, 1.125, 1.425, 1.85, 2.1]
	for framing_scale: float in mid_transition_scales:
		var framing: Variant = policy.call("compute_framing", 1920.0, 1920.0, framing_scale, 0.016)
		var cam_pos: Vector2 = framing.get("camera_position")

		# Screen center must always project to camera_position
		var center_world: Vector2 = policy.call(
			"screen_to_world", viewport_half, cam_pos, framing_scale
		)
		assert_almost_eq(center_world.x, cam_pos.x, 1e-3)
		assert_almost_eq(center_world.y, cam_pos.y, 1e-3)

		# Screen point on ground horizon (y = 820) must project back to world ground_y = 820
		var ground_world: Vector2 = policy.call(
			"screen_to_world", Vector2(960.0, 820.0), cam_pos, framing_scale
		)
		assert_almost_eq(
			ground_world.y,
			820.0,
			1e-3,
			"Ground horizon pointer must remain synced to world ground_y during expansion"
		)

		# Arbitrary off-center screen pointer must project linearly with framing_scale
		var screen_ptr: Vector2 = Vector2(1440.0, 270.0)
		var expected_world: Vector2 = cam_pos + (screen_ptr - viewport_half) * framing_scale
		var projected: Vector2 = policy.call("screen_to_world", screen_ptr, cam_pos, framing_scale)
		assert_almost_eq(projected.x, expected_world.x, 1e-3)
		assert_almost_eq(projected.y, expected_world.y, 1e-3)


func test_screen_to_world_sanitizes_nan_inf_and_non_positive_framing_scale() -> void:
	var policy: RefCounted = _make_policy()
	assert_not_null(policy, "CameraFramingPolicy script must exist at %s" % POLICY_PATH)
	if policy == null:
		return

	assert_true(
		policy.has_method("screen_to_world"),
		"CameraFramingPolicy must implement screen_to_world(screen_pos, camera_position, framing_scale)"
	)
	if not policy.has_method("screen_to_world"):
		return

	var res_nan: Vector2 = policy.call(
		"screen_to_world", Vector2(NAN, INF), Vector2(960.0, 540.0), -1.0
	)
	assert_false(is_nan(res_nan.x) or is_inf(res_nan.x), "projected x must be finite")
	assert_false(is_nan(res_nan.y) or is_inf(res_nan.y), "projected y must be finite")


func test_compute_framing_direct_typed_call_returns_ground_anchored_result() -> void:
	var policy: CameraFramingPolicy = CameraFramingPolicy.new()
	var result: CameraFramingPolicy.FramingResult = policy.compute_framing(960.0, 960.0, 1.6, 0.016)
	assert_not_null(result)
	assert_almost_eq(result.zoom.x, 1.0 / 1.6, 1e-4)
	assert_almost_eq(result.zoom.y, 1.0 / 1.6, 1e-4)


func test_zoom_out_scales_1_to_4_never_expose_void_below_world_max_y() -> void:
	var config: ScaleProgressionConfig = ScaleProgressionConfig.new()
	for bounded: bool in [true, false]:
		var policy: CameraFramingPolicy = CameraFramingPolicy.new(
			Vector2(1920.0, 1080.0), 820.0, 0.0, 3840.0, -1600.0, 1080.0, bounded
		)
		for scale_level: int in [1, 2, 3, 4]:
			var framing_scale: float = config.get_framing_scale(scale_level)
			var res: CameraFramingPolicy.FramingResult = policy.compute_framing(
				960.0, 960.0, framing_scale, 0.016
			)
			assert_lte(
				res.visible_world_rect.end.y,
				1080.0 + 1e-3,
				(
					"Scale %d (bounded=%s) must not expose void below world_max_y=1080"
					% [scale_level, str(bounded)]
				)
			)
			assert_gte(
				res.visible_world_rect.position.y,
				-1600.0 - 1e-3,
				(
					"Scale %d (bounded=%s) must stay within sky world_min_y=-1600"
					% [scale_level, str(bounded)]
				)
			)
