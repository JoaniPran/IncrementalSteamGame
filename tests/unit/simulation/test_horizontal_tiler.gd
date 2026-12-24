extends GutTest

# Pure-domain tests for HorizontalTiler (FR-015: infinite horizontal tiling
# of the visual layers via wrap-around copies with no gaps).


func _make_tiler() -> HorizontalTiler:
	return HorizontalTiler.new(3840.0)


func test_wrap_offset_stays_within_tile_width() -> void:
	var tiler: HorizontalTiler = _make_tiler()
	assert_almost_eq(tiler.wrap_offset(500.0), 500.0, 1e-6)
	assert_almost_eq(tiler.wrap_offset(3840.0), 0.0, 1e-6)
	assert_almost_eq(tiler.wrap_offset(5000.0), 1160.0, 1e-6)
	assert_almost_eq(tiler.wrap_offset(-100.0), 3740.0, 1e-6)


func test_wrap_offset_sanitizes_nan_and_inf() -> void:
	var tiler: HorizontalTiler = _make_tiler()
	assert_almost_eq(tiler.wrap_offset(NAN), 0.0, 1e-6)
	assert_almost_eq(tiler.wrap_offset(INF), 0.0, 1e-6)
	assert_almost_eq(tiler.wrap_offset(-INF), 0.0, 1e-6)


func test_tile_positions_world_fixed_cover_visible_range_without_gaps() -> void:
	var tiler: HorizontalTiler = _make_tiler()
	var positions: Array[float] = tiler.tile_positions(0.0, 1920.0, 960.0, 960.0)
	_assert_cover_without_gaps(positions, 960.0, 2880.0, 3840.0)


func test_tile_positions_parallax_cover_visible_range_without_gaps() -> void:
	var tiler: HorizontalTiler = _make_tiler()
	var positions: Array[float] = tiler.tile_positions(0.45, 100000.0, 960.0, 960.0)
	_assert_cover_without_gaps(positions, 99040.0, 100960.0, 3840.0)


func test_tile_positions_parallax_uses_wrapped_factor_offset() -> void:
	var tiler: HorizontalTiler = _make_tiler()
	var positions: Array[float] = tiler.tile_positions(0.45, 100000.0, 960.0, 960.0)
	var expected_offset: float = fposmod(0.45 * (100000.0 - 960.0), 3840.0)
	assert_false(positions.is_empty())
	assert_almost_eq(fposmod(positions[0], 3840.0), expected_offset, 1e-3)


func test_tile_positions_sanitizes_invalid_inputs() -> void:
	var tiler: HorizontalTiler = _make_tiler()
	var positions: Array[float] = tiler.tile_positions(NAN, INF, NAN, -1.0)
	assert_false(positions.is_empty(), "must still return a covering set with sanitized defaults")
	_assert_cover_without_gaps(positions, -960.0, 960.0, 3840.0)


func test_tile_positions_for_framing_covers_scaled_half_view_across_scales_1_to_4() -> void:
	var tiler: HorizontalTiler = _make_tiler()
	assert_true(
		tiler.has_method("tile_positions_for_framing"),
		"HorizontalTiler must expose tile_positions_for_framing for Escala 1..4"
	)
	if not tiler.has_method("tile_positions_for_framing"):
		return

	var viewport_width: float = 1920.0
	var scales: Array[float] = [1.0, 1.25, 1.6, 2.1]
	for framing_scale: float in scales:
		var expected_half_view: float = (viewport_width * 0.5) * framing_scale
		var positions: Array[float] = tiler.tile_positions_for_framing(
			0.45, 5000.0, 960.0, viewport_width, framing_scale
		)
		_assert_cover_without_gaps(
			positions, 5000.0 - expected_half_view, 5000.0 + expected_half_view, 3840.0
		)


func test_tile_positions_for_framing_sanitizes_invalid_framing_scale() -> void:
	var tiler: HorizontalTiler = _make_tiler()
	assert_true(
		tiler.has_method("tile_positions_for_framing"),
		"HorizontalTiler must expose tile_positions_for_framing"
	)
	if not tiler.has_method("tile_positions_for_framing"):
		return

	for bad_scale: float in [NAN, INF, -INF, 0.0, -2.5]:
		var positions_var: Variant = tiler.call(
			"tile_positions_for_framing", 0.0, 1920.0, 960.0, 1920.0, bad_scale
		)
		var positions: Array[float] = []
		for p: Variant in positions_var:
			positions.append(float(p))
		_assert_cover_without_gaps(positions, 960.0, 2880.0, 3840.0)


func test_negative_factor_moves_in_opposite_direction_without_gaps() -> void:
	var tiler: HorizontalTiler = _make_tiler()
	var pos_forward: Array[float] = tiler.tile_positions(0.30, 1960.0, 960.0, 960.0)
	var pos_inverted: Array[float] = tiler.tile_positions(-0.30, 1960.0, 960.0, 960.0)
	assert_almost_eq(
		fposmod(pos_forward[0], 3840.0),
		300.0,
		1e-6,
		"positive factor shifts tile offset by +300"
	)
	assert_almost_eq(
		fposmod(pos_inverted[0], 3840.0),
		3840.0 - 300.0,
		1e-6,
		"negative factor shifts tile offset in opposite direction (-300 mod tile_width)"
	)
	_assert_cover_without_gaps(pos_inverted, 1000.0, 2920.0, 3840.0)


func _assert_cover_without_gaps(
	positions: Array[float], view_min: float, view_max: float, tile_width: float
) -> void:
	var sorted: Array[float] = positions.duplicate()
	sorted.sort()
	assert_false(sorted.is_empty())
	assert_true(sorted[0] <= view_min, "leftmost tile must cover the left view edge")
	assert_true(
		sorted[sorted.size() - 1] + tile_width >= view_max,
		"rightmost tile must cover the right view edge"
	)
	for i: int in range(sorted.size() - 1):
		assert_almost_eq(
			sorted[i + 1] - sorted[i],
			tile_width,
			1e-6,
			"consecutive tiles must be contiguous (no gaps)"
		)
