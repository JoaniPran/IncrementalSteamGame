extends GutTest


func test_default_bounds_satisfy_invariants() -> void:
	var bounds: SafeAirspaceBounds = SafeAirspaceBounds.from_viewport()
	assert_not_null(bounds)
	assert_lt(bounds.min_x, bounds.max_x)
	assert_lt(bounds.min_y, bounds.max_y)
	assert_lt(bounds.max_y, bounds.ground_y)
	assert_almost_eq(bounds.ground_y, 820.0, 1e-6)
	assert_almost_eq(bounds.max_y, 660.0, 1e-6)
	assert_almost_eq(bounds.min_x, 96.0, 1e-6)
	assert_almost_eq(bounds.max_x, 1824.0, 1e-6)
	assert_almost_eq(bounds.min_y, 80.0, 1e-6)


func test_clamp_position_keeps_interior_and_clamps_out_of_bounds_and_underground() -> void:
	var bounds: SafeAirspaceBounds = SafeAirspaceBounds.from_viewport()

	var interior: Vector2 = Vector2(960.0, 300.0)
	assert_eq(bounds.clamp_position(interior), interior)
	assert_true(bounds.contains(interior))

	var left_out: Vector2 = bounds.clamp_position(Vector2(-500.0, 200.0))
	assert_almost_eq(left_out.x, bounds.min_x, 1e-6)
	assert_almost_eq(left_out.y, 200.0, 1e-6)

	var right_out: Vector2 = bounds.clamp_position(Vector2(5000.0, 200.0))
	assert_almost_eq(right_out.x, bounds.max_x, 1e-6)

	var above_ceiling: Vector2 = bounds.clamp_position(Vector2(960.0, -100.0))
	assert_almost_eq(above_ceiling.y, bounds.min_y, 1e-6)

	var underground: Vector2 = bounds.clamp_position(Vector2(960.0, 950.0))
	assert_almost_eq(underground.y, bounds.max_y, 1e-6)
	assert_lt(underground.y, bounds.ground_y)
	assert_false(bounds.contains(Vector2(960.0, 950.0)))


func test_clamp_position_rejects_nan_and_inf_to_safe_center() -> void:
	var bounds: SafeAirspaceBounds = SafeAirspaceBounds.from_viewport()
	var center: Vector2 = bounds.get_safe_center()

	assert_eq(bounds.clamp_position(Vector2(NAN, 300.0)), center)
	assert_eq(bounds.clamp_position(Vector2(300.0, NAN)), center)
	assert_eq(bounds.clamp_position(Vector2(INF, 300.0)), center)
	assert_eq(bounds.clamp_position(Vector2(300.0, -INF)), center)
	assert_false(bounds.contains(Vector2(NAN, 300.0)))
	assert_false(bounds.contains(Vector2(INF, 300.0)))


func test_from_viewport_recalculates_bounds_for_framing_scale() -> void:
	var base: SafeAirspaceBounds = SafeAirspaceBounds.from_viewport(
		Vector2(1920.0, 1080.0), 1.0, 820.0
	)
	var zoomed_out: SafeAirspaceBounds = SafeAirspaceBounds.from_viewport(
		Vector2(1920.0, 1080.0), 0.5, 820.0
	)

	assert_lt(zoomed_out.min_x, base.min_x)
	assert_gt(zoomed_out.max_x, base.max_x)
	assert_lt(zoomed_out.min_y, base.min_y)
	assert_lt(zoomed_out.max_y, zoomed_out.ground_y)
	assert_almost_eq(zoomed_out.ground_y, 820.0, 1e-6)

	var invalid_scale: SafeAirspaceBounds = SafeAirspaceBounds.from_viewport(
		Vector2(1920.0, 1080.0), 0.0, 820.0
	)
	assert_almost_eq(invalid_scale.min_x, base.min_x, 1e-6)
	assert_almost_eq(invalid_scale.max_x, base.max_x, 1e-6)


func test_constructor_enforces_invariants_on_invalid_inputs() -> void:
	var inverted: SafeAirspaceBounds = SafeAirspaceBounds.new(500.0, 100.0, 900.0, 850.0, 820.0)
	assert_lt(inverted.min_x, inverted.max_x)
	assert_lt(inverted.min_y, inverted.max_y)
	assert_lt(inverted.max_y, inverted.ground_y)

	var nan_bounds: SafeAirspaceBounds = SafeAirspaceBounds.new(NAN, INF, -INF, NAN, NAN)
	assert_lt(nan_bounds.min_x, nan_bounds.max_x)
	assert_lt(nan_bounds.min_y, nan_bounds.max_y)
	assert_lt(nan_bounds.max_y, nan_bounds.ground_y)


func test_horizontal_unbounded_passes_x_through_and_clamps_y() -> void:
	var bounds: SafeAirspaceBounds = SafeAirspaceBounds.new(96.0, 1824.0, 80.0, 660.0, 820.0, false)
	assert_false(bounds.horizontal_bounded)

	var far_right: Vector2 = bounds.clamp_position(Vector2(50000.0, 300.0))
	assert_almost_eq(
		far_right.x, 50000.0, 1e-6, "x must pass through when horizontal_bounded = false"
	)
	assert_almost_eq(far_right.y, 300.0, 1e-6)

	var far_left: Vector2 = bounds.clamp_position(Vector2(-50000.0, 950.0))
	assert_almost_eq(far_left.x, -50000.0, 1e-6, "x must pass through on the left too")
	assert_almost_eq(far_left.y, bounds.max_y, 1e-6, "y must still clamp underground")


func test_horizontal_unbounded_contains_ignores_x() -> void:
	var bounds: SafeAirspaceBounds = SafeAirspaceBounds.new(96.0, 1824.0, 80.0, 660.0, 820.0, false)
	assert_true(
		bounds.contains(Vector2(50000.0, 300.0)), "x is ignored when horizontal_bounded = false"
	)
	assert_true(bounds.contains(Vector2(-50000.0, 300.0)), "negative x is also ignored")
	assert_false(bounds.contains(Vector2(0.0, 950.0)), "y still bounds the containment check")


func test_from_viewport_preserves_horizontal_bounded_flag() -> void:
	var unbounded: SafeAirspaceBounds = SafeAirspaceBounds.from_viewport(
		Vector2(1920.0, 1080.0), 1.0, 820.0, 96.0, 80.0, 160.0, false
	)
	assert_false(unbounded.horizontal_bounded)

	var bounded: SafeAirspaceBounds = SafeAirspaceBounds.from_viewport()
	assert_true(bounded.horizontal_bounded)
