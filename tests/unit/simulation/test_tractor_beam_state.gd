# gdlint:disable=max-public-methods
extends GutTest


func test_initial_state_is_off_with_fresh_press_required() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	assert_not_null(beam)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.OFF)
	assert_almost_eq(beam.phase_progress, 0.0, 1e-6)
	assert_false(beam.is_suction_enabled())
	assert_false(beam.auto_fire_enabled)
	assert_true(beam.require_fresh_press)
	assert_eq(beam.hatch_local_offset, Vector2(0.0, 24.0))
	assert_almost_eq(beam.effective_width, 180.0, 1e-6)
	assert_almost_eq(beam.effective_vertical_reach, 720.0, 1e-6)
	assert_almost_eq(beam.beam_tilt_angle_rad, 0.0, 1e-6)
	assert_eq(beam.captured_entity_ids.size(), 0)


func test_require_fresh_press_ignores_held_input_until_released() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)

	# Held on first frame while require_fresh_press is true -> stays OFF
	@warning_ignore("return_value_discarded")
	beam.step(0.05, true, false, ufo_pos, 0.0, 820.0)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.OFF)
	assert_true(beam.require_fresh_press)
	assert_false(beam.is_suction_enabled())

	# Release clears require_fresh_press
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, 820.0)
	assert_false(beam.require_fresh_press)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.OFF)

	# Fresh press starts DEPLOYING
	@warning_ignore("return_value_discarded")
	beam.step(0.02, true, false, ufo_pos, 0.0, 820.0)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.DEPLOYING)
	assert_true(beam.is_suction_enabled())


func test_deploy_and_retract_timings_respect_spec_thresholds() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)

	# Clear fresh-press guard
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, 820.0)

	# Deploy must complete in < 0.1 s
	@warning_ignore("return_value_discarded")
	beam.step(0.03, true, false, ufo_pos, 0.0, 820.0)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.DEPLOYING)
	assert_gt(beam.phase_progress, 0.0)
	assert_lt(beam.phase_progress, 1.0)
	assert_true(beam.is_suction_enabled())

	@warning_ignore("return_value_discarded")
	beam.step(0.07, true, false, ufo_pos, 0.0, 820.0)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.ACTIVE)
	assert_almost_eq(beam.phase_progress, 1.0, 1e-6)
	assert_true(beam.is_suction_enabled())

	# Retract must complete in < 0.08 s
	@warning_ignore("return_value_discarded")
	beam.step(0.02, false, false, ufo_pos, 0.0, 820.0)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.RETRACTING)
	assert_false(beam.is_suction_enabled())

	@warning_ignore("return_value_discarded")
	beam.step(0.06, false, false, ufo_pos, 0.0, 820.0)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.OFF)
	assert_almost_eq(beam.phase_progress, 0.0, 1e-6)


func test_geometry_follows_tilt_with_vertical_shadow_anchor_and_clips_at_ground() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var tilt: float = 0.25
	var ground_y: float = 820.0

	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, tilt, ground_y)
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ufo_pos, tilt, ground_y)
	for _i: int in range(30):
		@warning_ignore("return_value_discarded")
		beam.step(0.016, true, false, ufo_pos, tilt, ground_y)

	# Beam axis converges to coupled_beam_angle(tilt) = clamp(0.25 * 0.5, ±0.18) = 0.125
	var expected_angle: float = TractorBeamState.coupled_beam_angle(tilt)
	assert_almost_eq(beam.beam_tilt_angle_rad, expected_angle, 0.01)
	assert_almost_eq(beam.beam_direction.x, Vector2.DOWN.rotated(expected_angle).x, 0.01)
	assert_almost_eq(beam.beam_direction.y, Vector2.DOWN.rotated(expected_angle).y, 0.01)

	var expected_origin: Vector2 = ufo_pos + beam.hatch_local_offset.rotated(expected_angle)
	assert_almost_eq(beam.hatch_world_origin.x, expected_origin.x, 0.05)
	assert_almost_eq(beam.hatch_world_origin.y, expected_origin.y, 0.05)

	# Shadow/ring anchor stays vertical (ufo.position.x, ground_y), not following tilt
	assert_almost_eq(beam.ground_contact_point.x, ufo_pos.x, 1e-4)
	assert_almost_eq(beam.ground_contact_point.y, ground_y, 1e-4)

	# The tilted beam axis intersects ground_y cleanly
	assert_almost_eq(beam.beam_axis_ground_intersect.y, ground_y, 0.01)
	assert_gt(beam.beam_length, 0.0)


func test_uniform_rectangular_column_detection_and_suction_effectiveness() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	beam.effective_width = 120.0
	beam.effective_vertical_reach = 400.0
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var ground_y: float = 820.0

	# Inactive beam never detects points
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, ground_y)
	assert_false(beam.is_point_in_beam(Vector2(960.0, 500.0)))
	assert_almost_eq(beam.get_suction_effectiveness_at(Vector2(960.0, 500.0)), 0.0, 1e-6)

	# Activate beam
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ufo_pos, 0.0, ground_y)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.ACTIVE)

	# Visual beam still reaches ground_y even when effective_vertical_reach < beam_length
	assert_almost_eq(beam.ground_contact_point.y, ground_y, 1e-4)
	assert_almost_eq(beam.beam_length, 656.0, 1e-3)

	# Uniform width = 120 px -> half_width = 60 px at any height
	assert_true(beam.is_point_in_beam(Vector2(960.0, 300.0)))
	assert_true(beam.is_point_in_beam(Vector2(960.0 + 59.0, 750.0)))
	assert_true(beam.is_point_in_beam(Vector2(960.0 - 59.0, 200.0)))
	assert_false(beam.is_point_in_beam(Vector2(960.0 + 61.0, 500.0)))
	assert_false(beam.is_point_in_beam(Vector2(960.0, 150.0)))  # Above hatch_world_origin (164.0)
	assert_false(beam.is_point_in_beam(Vector2(960.0, 825.0)))  # Below ground_y (820.0)

	# Suction effectiveness is in [0.20, 1.0] within the beam OBB (clamped to min_floor = 0.20)
	var near_eff: float = beam.get_suction_effectiveness_at(Vector2(960.0, 200.0))
	var mid_eff: float = beam.get_suction_effectiveness_at(Vector2(960.0, 464.0))
	var beyond_reach_eff: float = beam.get_suction_effectiveness_at(Vector2(960.0, 700.0))
	var outside_obb_eff: float = beam.get_suction_effectiveness_at(Vector2(960.0 + 80.0, 500.0))
	assert_gt(near_eff, mid_eff)
	assert_lte(near_eff, 1.0)
	assert_gt(mid_eff, 0.20)
	assert_almost_eq(beyond_reach_eff, 0.20, 1e-6)
	assert_almost_eq(outside_obb_eff, 0.0, 1e-6)


func test_suction_effectiveness_respects_min_floor_at_max_altitude_and_overload_flag() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	assert_false(beam.is_overloaded)
	beam.effective_width = 120.0
	beam.effective_vertical_reach = 720.0
	# Maximum UFO altitude (y = 80.0) over ground_y = 820.0 -> along = 716.0
	var max_alt_ufo: Vector2 = Vector2(960.0, 80.0)
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, max_alt_ufo, 0.0, 820.0)
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, max_alt_ufo, 0.0, 820.0)

	var ground_eff: float = beam.get_suction_effectiveness_at(Vector2(960.0, 820.0))
	assert_almost_eq(ground_eff, 0.20, 1e-6)
	assert_almost_eq(beam.get_suction_effectiveness_at(Vector2(960.0, 820.0), 0.35), 0.35, 1e-6)
	assert_almost_eq(beam.get_suction_effectiveness_at(Vector2(960.0 + 70.0, 820.0)), 0.0, 1e-6)

	beam.is_overloaded = true
	assert_true(beam.is_overloaded)
	@warning_ignore("return_value_discarded")
	beam.force_off()
	assert_false(beam.is_overloaded)


func test_captured_entities_released_on_retract_and_block_and_auto_fire() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)

	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, 820.0)
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ufo_pos, 0.0, 820.0)

	var detected: Array[StringName] = [&"cow_01", &"sheep_02"]
	beam.register_detected_entities(detected)
	assert_eq(beam.captured_entity_ids.size(), 2)

	# Releasing input transitions to RETRACTING and returns released entity IDs
	var released: Array[StringName] = beam.step(0.016, false, false, ufo_pos, 0.0, 820.0)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.RETRACTING)
	assert_eq(released.size(), 2)
	assert_true(released.has(&"cow_01"))
	assert_true(released.has(&"sheep_02"))
	assert_eq(beam.captured_entity_ids.size(), 0)

	# Auto-fire keeps beam active without held input
	beam.auto_fire_enabled = true
	@warning_ignore("return_value_discarded")
	beam.step(0.1, false, false, ufo_pos, 0.0, 820.0)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.ACTIVE)
	beam.register_detected_entities([&"cow_03"])

	# Blocking forces immediate OFF, releases entities, and re-arms require_fresh_press
	var blocked_released: Array[StringName] = beam.step(0.016, true, true, ufo_pos, 0.0, 820.0)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.OFF)
	assert_almost_eq(beam.phase_progress, 0.0, 1e-6)
	assert_true(beam.require_fresh_press)
	assert_eq(blocked_released.size(), 1)
	assert_eq(blocked_released[0], &"cow_03")
	assert_eq(beam.captured_entity_ids.size(), 0)

	# Direct force_off() contract resets phase, progress, and require_fresh_press
	@warning_ignore("return_value_discarded")
	beam.step(0.1, false, false, ufo_pos, 0.0, 820.0)
	beam.register_detected_entities([&"cow_04"])
	var forced_released: Array[StringName] = beam.force_off()
	assert_eq(beam.phase, TractorBeamState.BeamPhase.OFF)
	assert_almost_eq(beam.phase_progress, 0.0, 1e-6)
	assert_true(beam.require_fresh_press)
	assert_eq(forced_released.size(), 1)
	assert_eq(forced_released[0], &"cow_04")


func test_coupled_beam_angle_clamps_to_half_tilt_with_bounded_max() -> void:
	assert_almost_eq(TractorBeamState.coupled_beam_angle(0.0), 0.0, 1e-6)
	assert_almost_eq(TractorBeamState.coupled_beam_angle(0.2), 0.1, 1e-6)
	# 0.25 rad tilt -> 0.125 rad beam (below the 0.18 bound)
	assert_almost_eq(TractorBeamState.coupled_beam_angle(0.25), 0.125, 1e-6)
	# Large tilt clamps to the ±0.18 rad bound
	assert_almost_eq(TractorBeamState.coupled_beam_angle(1.0), 0.18, 1e-6)
	assert_almost_eq(TractorBeamState.coupled_beam_angle(-1.0), -0.18, 1e-6)


func test_radial_efficiency_quadratic_with_edge_floor() -> void:
	assert_almost_eq(TractorBeamState.radial_efficiency(0.0), 1.0, 1e-6)
	assert_almost_eq(TractorBeamState.radial_efficiency(1.0), 0.25, 1e-6)
	# (0.5, 0.5): 0.25 + 0.75 * (1 - 0.5)^2 = 0.25 + 0.75 * 0.25 = 0.4375
	assert_almost_eq(TractorBeamState.radial_efficiency(0.5), 0.4375, 1e-6)
	# Clamped outside [0, 1]
	assert_almost_eq(TractorBeamState.radial_efficiency(-1.0), 1.0, 1e-6)
	assert_almost_eq(TractorBeamState.radial_efficiency(2.0), 0.25, 1e-6)
	# Strictly greater near the center than at the edge
	assert_gt(TractorBeamState.radial_efficiency(0.25), TractorBeamState.radial_efficiency(0.75))


func _assert_color_almost_eq(got: Color, expected: Color, tolerance: float = 1e-4) -> void:
	assert_almost_eq(got.r, expected.r, tolerance)
	assert_almost_eq(got.g, expected.g, tolerance)
	assert_almost_eq(got.b, expected.b, tolerance)


func test_suction_color_three_point_gradient_over_efficiency() -> void:
	# Endpoints (orange edge / yellow mid / green center)
	_assert_color_almost_eq(TractorBeamState.suction_color(0.25), Color(1.0, 0.45, 0.10))
	_assert_color_almost_eq(TractorBeamState.suction_color(0.625), Color(1.0, 0.90, 0.15))
	_assert_color_almost_eq(TractorBeamState.suction_color(1.0), Color(0.20, 0.95, 0.55))
	# Clamp outside [0.25, 1.0]
	_assert_color_almost_eq(TractorBeamState.suction_color(0.0), Color(1.0, 0.45, 0.10))
	_assert_color_almost_eq(TractorBeamState.suction_color(2.0), Color(0.20, 0.95, 0.55))
	# Midpoint orange→yellow (t = 0.5 at efficiency 0.4375)
	_assert_color_almost_eq(TractorBeamState.suction_color(0.4375), Color(1.0, 0.675, 0.125))
	# Midpoint yellow→green (t = 0.5 at efficiency 0.8125)
	_assert_color_almost_eq(TractorBeamState.suction_color(0.8125), Color(0.60, 0.925, 0.35))


func test_beam_color_state_defaults() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	assert_false(beam.has_active_prey)
	assert_almost_eq(beam.active_radial_efficiency, 1.0, 1e-6)


func test_body_radius_expands_capture_beyond_center_point() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var ground_y: float = 820.0
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, ground_y)
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ufo_pos, 0.0, ground_y)

	# Default width 180 -> half = 90. A point 95 px from the axis is outside by center.
	assert_false(beam.is_point_in_beam(Vector2(960.0 + 95.0, 500.0)))
	# With a 10 px body radius, the beam now hooks the prey body.
	assert_true(beam.is_point_in_beam(Vector2(960.0 + 95.0, 500.0), 10.0))
	# A 4 px body radius is still too small.
	assert_false(beam.is_point_in_beam(Vector2(960.0 + 95.0, 500.0), 4.0))


func test_get_radial_effort_and_effectiveness_at_edge_vs_center() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var ground_y: float = 820.0
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, ground_y)
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ufo_pos, 0.0, ground_y)

	# half width = 90
	assert_almost_eq(beam.get_radial_effort(Vector2(960.0, 500.0)), 0.0, 1e-6)
	assert_almost_eq(beam.get_radial_effort(Vector2(960.0 + 45.0, 500.0)), 0.5, 1e-6)
	assert_almost_eq(beam.get_radial_effort(Vector2(960.0 + 90.0, 500.0)), 1.0, 1e-6)

	assert_almost_eq(beam.get_radial_effectiveness_at(Vector2(960.0, 500.0)), 1.0, 1e-6)
	assert_almost_eq(beam.get_radial_effectiveness_at(Vector2(960.0 + 45.0, 500.0)), 0.4375, 1e-6)
	assert_almost_eq(beam.get_radial_effectiveness_at(Vector2(960.0 + 90.0, 500.0)), 0.25, 1e-6)


func test_suction_effectiveness_multiplies_vertical_by_radial() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	beam.effective_vertical_reach = 400.0
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var ground_y: float = 820.0
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, ground_y)
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ufo_pos, 0.0, ground_y)

	# along = 200 - 164 = 36 -> vertical = 1 - 36/400 = 0.91
	var center: float = beam.get_suction_effectiveness_at(Vector2(960.0, 200.0))
	var mid: float = beam.get_suction_effectiveness_at(Vector2(960.0 + 45.0, 200.0))
	var edge: float = beam.get_suction_effectiveness_at(Vector2(960.0 + 90.0, 200.0))
	assert_almost_eq(center, 0.91, 1e-4)
	assert_almost_eq(mid, 0.91 * 0.4375, 1e-4)
	assert_almost_eq(edge, 0.91 * 0.25, 1e-4)
	assert_gt(center, mid)
	assert_gt(mid, edge)


func test_top_width_default_and_less_than_bottom_width() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	assert_almost_eq(beam.top_width, 44.0, 1e-6)
	assert_lt(beam.top_width, beam.effective_width)


func test_trapezoid_vertices_align_to_hatch_and_ring_at_zero_tilt() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var ground_y: float = 820.0
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, ground_y)
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ufo_pos, 0.0, ground_y)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.ACTIVE)

	var verts: PackedVector2Array = beam.get_beam_trapezoid_vertices()
	assert_eq(verts.size(), 4)

	var right: Vector2 = Vector2(beam.beam_direction.y, -beam.beam_direction.x)
	var top_half: float = beam.top_width * 0.5
	var bottom_half: float = beam.effective_width * 0.5
	var top_left: Vector2 = beam.hatch_world_origin - (right * top_half)
	var top_right: Vector2 = beam.hatch_world_origin + (right * top_half)
	var bottom_left: Vector2 = beam.beam_axis_ground_intersect + Vector2(-bottom_half, 0.0)
	var bottom_right: Vector2 = beam.beam_axis_ground_intersect + Vector2(bottom_half, 0.0)

	assert_almost_eq(verts[0].x, top_left.x, 1e-3)
	assert_almost_eq(verts[0].y, top_left.y, 1e-3)
	assert_almost_eq(verts[1].x, top_right.x, 1e-3)
	assert_almost_eq(verts[1].y, top_right.y, 1e-3)
	assert_almost_eq(verts[2].x, bottom_right.x, 1e-3)
	assert_almost_eq(verts[2].y, bottom_right.y, 1e-3)
	assert_almost_eq(verts[3].x, bottom_left.x, 1e-3)
	assert_almost_eq(verts[3].y, bottom_left.y, 1e-3)

	# Top base narrower than bottom base, both matching their configured widths.
	var top_edge: Vector2 = verts[1] - verts[0]
	var bottom_edge: Vector2 = verts[2] - verts[3]
	assert_almost_eq(top_edge.length(), beam.top_width, 1e-3)
	assert_almost_eq(bottom_edge.length(), beam.effective_width, 1e-3)
	assert_lt(top_edge.length(), bottom_edge.length())

	# Bottom edge horizontal, centered on the ground-ring anchor
	# (== ground_contact_point at zero tilt).
	assert_almost_eq(verts[2].y, verts[3].y, 1e-3)
	assert_almost_eq((verts[2].x + verts[3].x) * 0.5, beam.beam_axis_ground_intersect.x, 1e-3)


func test_trapezoid_vertices_follow_tilted_axis_with_horizontal_bottom() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var tilt: float = 0.25
	var ground_y: float = 820.0
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, tilt, ground_y)
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ufo_pos, tilt, ground_y)
	for _i: int in range(30):
		@warning_ignore("return_value_discarded")
		beam.step(0.016, true, false, ufo_pos, tilt, ground_y)

	var verts: PackedVector2Array = beam.get_beam_trapezoid_vertices()
	assert_eq(verts.size(), 4)

	# Top edge is perpendicular to the tilted beam axis and has top_width length.
	var top_edge: Vector2 = verts[1] - verts[0]
	assert_almost_eq(top_edge.normalized().dot(beam.beam_direction), 0.0, 1e-3)
	assert_almost_eq(top_edge.length(), beam.top_width, 1e-3)

	# Top edge midpoint anchored to the hatch origin.
	assert_almost_eq((verts[0].x + verts[1].x) * 0.5, beam.hatch_world_origin.x, 1e-3)
	assert_almost_eq((verts[0].y + verts[1].y) * 0.5, beam.hatch_world_origin.y, 1e-3)

	# Bottom edge horizontal at ground_y with effective_width length.
	assert_almost_eq(verts[2].y, ground_y, 1e-3)
	assert_almost_eq(verts[3].y, ground_y, 1e-3)
	var bottom_edge: Vector2 = verts[2] - verts[3]
	assert_almost_eq(bottom_edge.length(), beam.effective_width, 1e-3)

	# Bottom base centered on the tilted-axis ground intersection (ring anchor),
	# which is offset sideways from the vertical shadow anchor (ufo.x).
	assert_almost_eq((verts[2].x + verts[3].x) * 0.5, beam.beam_axis_ground_intersect.x, 1e-3)
	assert_gt(absf(beam.beam_axis_ground_intersect.x - beam.ground_contact_point.x), 1.0)
	assert_almost_eq(beam.ground_contact_point.x, ufo_pos.x, 1e-4)


func test_trapezoid_deploy_interpolates_bottom_base_with_progress() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var ground_y: float = 820.0
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, ground_y)
	# Deploy 0.03 s out of 0.06 s -> DEPLOYING at progress 0.5
	@warning_ignore("return_value_discarded")
	beam.step(0.03, true, false, ufo_pos, 0.0, ground_y)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.DEPLOYING)

	var verts: PackedVector2Array = beam.get_beam_trapezoid_vertices()
	assert_eq(verts.size(), 4)
	var bottom_edge: Vector2 = verts[2] - verts[3]
	assert_lt(bottom_edge.length(), beam.effective_width)
	assert_gt(bottom_edge.length(), beam.top_width)
	assert_lt(verts[2].y, ground_y)
	assert_almost_eq((verts[0].x + verts[1].x) * 0.5, beam.hatch_world_origin.x, 1e-3)


func test_trapezoid_vertices_empty_when_beam_length_invalid() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	# ground_y above the hatch origin -> beam_length == 0
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, 100.0)
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ufo_pos, 0.0, 100.0)
	assert_almost_eq(beam.beam_length, 0.0, 1e-6)
	assert_eq(beam.get_beam_trapezoid_vertices().size(), 0)


func test_trapezoid_vertices_empty_when_width_invalid() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var ground_y: float = 820.0
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, ground_y)
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ufo_pos, 0.0, ground_y)
	beam.top_width = 0.0
	assert_eq(beam.get_beam_trapezoid_vertices().size(), 0)
	beam.top_width = 44.0
	beam.effective_width = 0.0
	assert_eq(beam.get_beam_trapezoid_vertices().size(), 0)


func test_pendulum_is_composed_and_beam_tilt_mirrors_it() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	assert_not_null(beam.pendulum, "TractorBeamState must compose a BeamPendulumState")
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var ground_y: float = 820.0
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.35, ground_y)
	assert_almost_eq(
		beam.beam_tilt_angle_rad,
		beam.pendulum.angle_rad,
		1e-9,
		"beam_tilt_angle_rad must mirror pendulum.angle_rad"
	)


func test_normal_step_drives_pendulum_toward_coupled_target() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var ground_y: float = 820.0
	var tilt: float = 0.35
	for _i: int in range(60):
		@warning_ignore("return_value_discarded")
		beam.step(0.016, false, false, ufo_pos, tilt, ground_y)
	var target: float = TractorBeamState.coupled_beam_angle(tilt)
	assert_almost_eq(
		beam.beam_tilt_angle_rad, target, 1e-3, "beam angle must converge to the coupled target"
	)


func test_pendulum_overshoot_bounded_by_fraction() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var ground_y: float = 820.0
	var tilt: float = 0.35
	var target: float = TractorBeamState.coupled_beam_angle(tilt)
	var peak: float = 0.0
	for _i: int in range(40):
		@warning_ignore("return_value_discarded")
		beam.step(0.008, false, false, ufo_pos, tilt, ground_y)
		peak = maxf(peak, beam.beam_tilt_angle_rad)
	assert_gt(peak, target, "2nd-order pendulum must overshoot the coupled target")
	assert_lte(
		peak,
		target * (1.0 + BeamPendulumState.OVERSHOOT_FRACTION),
		"beam overshoot must stay within OVERSHOOT_FRACTION"
	)


func test_freeze_path_freezes_pendulum_and_force_off_without_reset() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var ground_y: float = 820.0
	for _i: int in range(60):
		@warning_ignore("return_value_discarded")
		beam.step(0.016, false, false, ufo_pos, 0.35, ground_y)
	var frozen_angle: float = beam.pendulum.angle_rad
	var frozen_vel: float = beam.pendulum.angular_velocity_rad_per_s
	assert_gt(absf(frozen_angle), 0.0, "setup must drive the pendulum to a non-zero angle")
	@warning_ignore("return_value_discarded")
	beam.step(0.016, true, true, ufo_pos, 0.35, ground_y)
	assert_almost_eq(
		beam.pendulum.angle_rad, frozen_angle, 1e-9, "freeze path must not advance the pendulum"
	)
	assert_almost_eq(
		beam.pendulum.angular_velocity_rad_per_s, frozen_vel, 1e-9, "freeze path must freeze omega"
	)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.OFF)
	assert_true(beam.require_fresh_press)


func test_reset_pendulum_zeroes_angle_and_velocity() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var ground_y: float = 820.0
	for _i: int in range(60):
		@warning_ignore("return_value_discarded")
		beam.step(0.016, false, false, ufo_pos, 0.35, ground_y)
	beam.reset_pendulum()
	assert_almost_eq(beam.pendulum.angle_rad, 0.0, 1e-6)
	assert_almost_eq(beam.pendulum.angular_velocity_rad_per_s, 0.0, 1e-6)


func test_pendulum_level_to_zero_levels_beam_angle() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var ground_y: float = 820.0
	for _i: int in range(60):
		@warning_ignore("return_value_discarded")
		beam.step(0.016, false, false, ufo_pos, 0.35, ground_y)
	assert_gt(absf(beam.pendulum.angle_rad), 0.0, "setup must drive the pendulum away from zero")
	for _i: int in range(100):
		beam.pendulum.level_to_zero(0.016)
		beam.beam_tilt_angle_rad = beam.pendulum.angle_rad
	assert_almost_eq(beam.pendulum.angle_rad, 0.0, 1e-3)
	assert_almost_eq(beam.beam_tilt_angle_rad, 0.0, 1e-3)


func test_apply_scale_factors_scales_hatch_offset_and_world_origin() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_visual_scale: float = 2.5
	var beam_width_mult: float = 2.35
	var framing_scale: float = 2.1
	beam.apply_scale_factors(ufo_visual_scale, beam_width_mult, framing_scale)

	var expected_offset: Vector2 = TractorBeamState.DEFAULT_HATCH_LOCAL_OFFSET * ufo_visual_scale
	assert_almost_eq(beam.hatch_local_offset.x, expected_offset.x, 1e-6)
	assert_almost_eq(beam.hatch_local_offset.y, expected_offset.y, 1e-6)

	var ufo_pos: Vector2 = Vector2(960.0, -320.0)
	var ground_y: float = 820.0
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, ground_y)
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ufo_pos, 0.0, ground_y)
	var expected_origin: Vector2 = ufo_pos + expected_offset
	assert_almost_eq(beam.hatch_world_origin.x, expected_origin.x, 1e-4)
	assert_almost_eq(beam.hatch_world_origin.y, expected_origin.y, 1e-4)


func test_apply_scale_factors_vertical_reach_covers_scale_4_ceiling() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var framing_scale: float = 2.1
	var min_sky_y: float = -720.0
	var ground_y: float = 820.0
	beam.apply_scale_factors(
		2.5, 2.35, framing_scale, 1.0, TractorBeamState.DEFAULT_EFFECTIVE_WIDTH, min_sky_y, ground_y
	)

	var expected_reach: float = maxf(
		TractorBeamState.DEFAULT_EFFECTIVE_VERTICAL_REACH * framing_scale,
		(ground_y - min_sky_y) * 1.15
	)
	assert_almost_eq(beam.effective_vertical_reach, expected_reach, 1e-4)
	assert_gt(beam.effective_vertical_reach, ground_y - min_sky_y)

	var ceiling_ufo_pos: Vector2 = Vector2(960.0, min_sky_y)
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ceiling_ufo_pos, 0.0, ground_y)
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ceiling_ufo_pos, 0.0, ground_y)
	assert_true(beam.is_point_in_beam(Vector2(960.0, ground_y)))
	assert_gt(beam.get_suction_effectiveness_at(Vector2(960.0, ground_y)), 0.0)


func test_apply_scale_factors_ground_contact_y_matches_ground_across_tilts() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ground_y: float = 820.0
	beam.apply_scale_factors(
		2.5, 2.35, 2.1, 1.0, TractorBeamState.DEFAULT_EFFECTIVE_WIDTH, -720.0, ground_y
	)

	var tilts: Array[float] = [-0.35, -0.15, 0.0, 0.2, 0.35]
	var ufo_pos: Vector2 = Vector2(1200.0, -500.0)
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, ground_y)
	for tilt: float in tilts:
		for _i: int in range(25):
			@warning_ignore("return_value_discarded")
			beam.step(0.016, true, false, ufo_pos, tilt, ground_y)
		assert_almost_eq(beam.ground_contact_point.y, ground_y, 1e-4)
		assert_almost_eq(beam.beam_axis_ground_intersect.y, ground_y, 1e-2)
		assert_gt(beam.beam_length, 0.0)


func test_apply_scale_factors_sanitizes_nan_inf_and_negative_inputs() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	beam.apply_scale_factors(NAN, INF, -2.0, -1.0, NAN, INF, NAN)

	assert_false(is_nan(beam.hatch_local_offset.x) or is_inf(beam.hatch_local_offset.x))
	assert_false(is_nan(beam.hatch_local_offset.y) or is_inf(beam.hatch_local_offset.y))
	assert_almost_eq(beam.hatch_local_offset.y, TractorBeamState.DEFAULT_HATCH_LOCAL_OFFSET.y, 1e-6)
	assert_false(is_nan(beam.effective_width) or is_inf(beam.effective_width))
	assert_almost_eq(beam.effective_width, TractorBeamState.DEFAULT_EFFECTIVE_WIDTH, 1e-6)
	assert_false(is_nan(beam.effective_vertical_reach) or is_inf(beam.effective_vertical_reach))
	assert_gte(beam.effective_vertical_reach, TractorBeamState.DEFAULT_EFFECTIVE_VERTICAL_REACH)


func test_us4_multiplicative_effective_width_combines_base_scale_and_upgrade() -> void:
	var config: ScaleProgressionConfig = ScaleProgressionConfig.new()
	var beam: TractorBeamState = TractorBeamState.new()
	var base_width: float = 180.0
	var upgrade_width_mult: float = 1.35

	for scale_level: int in range(
		ScaleProgressionConfig.MIN_SCALE, ScaleProgressionConfig.MAX_SCALE + 1
	):
		var ufo_scale: float = config.get_ufo_visual_scale(scale_level)
		var beam_mult: float = config.get_beam_width_mult(scale_level)
		var framing: float = config.get_framing_scale(scale_level)
		beam.apply_scale_factors(
			ufo_scale, beam_mult, framing, upgrade_width_mult, base_width, 80.0, 820.0
		)
		var expected_width: float = base_width * beam_mult * upgrade_width_mult
		assert_almost_eq(
			beam.effective_width,
			expected_width,
			1e-4,
			(
				"Scale %d effective_width must equal base * beam_width_mult * upgrade_width_mult"
				% scale_level
			)
		)


func test_us4_reduced_relative_weight_traction_with_suction_capacity_mult() -> void:
	var config: ScaleProgressionConfig = ScaleProgressionConfig.new()
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var ground_y: float = 820.0
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, ground_y)
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ufo_pos, 0.0, ground_y)

	var heavy_cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	heavy_cfg.species_id = &"prior_scale_truck"
	heavy_cfg.kind = EntitySpeciesConfig.EntityKind.INORGANIC
	heavy_cfg.is_organic = false
	heavy_cfg.effective_mass = BigNumber.from_non_negative(2.0)
	heavy_cfg.weight_ratio = 2.0
	heavy_cfg.scrap_base = BigNumber.from_non_negative(10.0)

	# Scale 1: suction_capacity_mult = 1.0 -> mass 2.0 exceeds base capacity 1.0 (overloaded)
	var ctrl_s1: AbductionLoopController = AbductionLoopController.new()
	ctrl_s1.params.max_weight_capacity = 1.0 * config.get_suction_capacity_mult(1)
	var ent_s1: TerrainEntityState = TerrainEntityState.new()
	ent_s1.reset(&"truck_s1", heavy_cfg, Vector2(960.0, ground_y), ground_y, 700.0, 1200.0, 1.0)
	ctrl_s1.register_entity(ent_s1)
	@warning_ignore("return_value_discarded")
	ctrl_s1.step(0.05, ufo_pos, beam, false)
	assert_true(ent_s1.is_overloaded, "At Scale 1, mass 2.0 must be overloaded")
	assert_eq(ent_s1.cycle_state, TerrainEntityState.CycleState.GROUND_PATROL)

	# Scale 2: suction_capacity_mult = 2.5 -> mass 2.0 is now easily lifted (ABDUCTING)
	var ctrl_s2: AbductionLoopController = AbductionLoopController.new()
	var mult_s2: float = config.get_suction_capacity_mult(2)
	ctrl_s2.params.max_weight_capacity = 1.0 * mult_s2
	var ent_s2: TerrainEntityState = TerrainEntityState.new()
	ent_s2.reset(&"truck_s2", heavy_cfg, Vector2(960.0, ground_y), ground_y, 700.0, 1200.0, 1.0)
	ctrl_s2.register_entity(ent_s2)
	@warning_ignore("return_value_discarded")
	ctrl_s2.step(0.05, ufo_pos, beam, false)
	assert_false(ent_s2.is_overloaded, "At Scale 2, prior-scale mass 2.0 must not be overloaded")
	assert_eq(ent_s2.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_lt(ent_s2.position.y, ground_y, "Prior-scale entity must lift off ground at Scale 2")


func test_compute_effective_width_multiplicative_and_sanitized() -> void:
	assert_almost_eq(TractorBeamState.compute_effective_width(140.0, 1.5, 2.0), 420.0, 1e-4)
	assert_almost_eq(
		TractorBeamState.compute_effective_width(NAN, -1.0, INF),
		TractorBeamState.DEFAULT_EFFECTIVE_WIDTH,
		1e-4
	)


func test_residual_beam_color_fields_defaults_and_force_off_reset() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var only_residual: Variant = beam.get("has_only_residual_prey")
	var heaviest_ratio: Variant = beam.get("heaviest_abducting_weight_ratio")
	assert_not_null(only_residual, "TractorBeamState must expose has_only_residual_prey")
	assert_not_null(heaviest_ratio, "TractorBeamState must expose heaviest_abducting_weight_ratio")
	if only_residual == null or heaviest_ratio == null:
		return
	assert_false(bool(only_residual), "has_only_residual_prey must default to false")
	assert_almost_eq(
		float(heaviest_ratio), 0.0, 1e-6, "heaviest_abducting_weight_ratio must default to 0.0"
	)

	beam.set("has_only_residual_prey", true)
	beam.set("heaviest_abducting_weight_ratio", 0.85)
	var _released: Array[StringName] = beam.force_off()
	assert_false(
		bool(beam.get("has_only_residual_prey")),
		"force_off must reset has_only_residual_prey to false"
	)
	assert_almost_eq(
		float(beam.get("heaviest_abducting_weight_ratio")),
		0.0,
		1e-6,
		"force_off must reset heaviest_abducting_weight_ratio to 0.0"
	)


func test_fr006_beam_color_only_residual_mixed_and_empty_states() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var ground_y: float = 820.0
	var _d1: Array[StringName] = beam.step(0.016, false, false, ufo_pos, 0.0, ground_y)
	var _d2: Array[StringName] = beam.step(0.1, true, false, ufo_pos, 0.0, ground_y)

	# 1. No abducting prey -> off/inactive
	var ctrl_empty: AbductionLoopController = AbductionLoopController.new()
	var _ev_empty: AbductionFrameEvents = ctrl_empty.step(0.05, ufo_pos, beam, false)
	assert_false(beam.has_active_prey, "Empty beam must report has_active_prey == false")
	assert_not_null(
		beam.get("has_only_residual_prey"), "TractorBeamState must expose has_only_residual_prey"
	)
	if beam.get("has_only_residual_prey") == null:
		return
	assert_false(bool(beam.get("has_only_residual_prey")))
	assert_almost_eq(float(beam.get("heaviest_abducting_weight_ratio")), 0.0, 1e-6)

	# 2. Only residual prey -> has_only_residual_prey == true -> SUCTION_COLOR_GREEN
	var residual_cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	residual_cfg.species_id = &"residual_ant"
	residual_cfg.kind = EntitySpeciesConfig.EntityKind.ORGANIC
	residual_cfg.is_organic = true
	residual_cfg.weight_ratio = 0.25
	residual_cfg.effective_mass = BigNumber.from_non_negative(0.25)

	var residual_ent: TerrainEntityState = TerrainEntityState.new()
	residual_ent.reset(
		&"res_1", residual_cfg, Vector2(960.0, ground_y), ground_y, 700.0, 1200.0, 1.0
	)
	residual_ent.set("is_residual", true)
	residual_ent.set("residual_visual_ratio", 0.25)

	var ctrl_res: AbductionLoopController = AbductionLoopController.new()
	ctrl_res.params.max_weight_capacity = 10.0
	ctrl_res.register_entity(residual_ent)
	var _ev_res: AbductionFrameEvents = ctrl_res.step(0.05, ufo_pos, beam, false)
	assert_true(beam.has_active_prey, "Beam with residual prey must report has_active_prey == true")
	assert_true(
		bool(beam.get("has_only_residual_prey")),
		"Beam with only residual prey must set has_only_residual_prey == true"
	)
	assert_almost_eq(
		float(beam.get("heaviest_abducting_weight_ratio")),
		0.25,
		1e-6,
		"heaviest_abducting_weight_ratio must match residual weight_ratio"
	)
	assert_eq(
		TractorBeamState.suction_color(beam.active_radial_efficiency),
		TractorBeamState.SUCTION_COLOR_GREEN,
		"FR-006: only residual prey must render SUCTION_COLOR_GREEN"
	)

	# 3. Mixed (residual + heavier main prey) -> color follows heaviest main prey
	var main_cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	main_cfg.species_id = &"main_heavy"
	main_cfg.kind = EntitySpeciesConfig.EntityKind.ORGANIC
	main_cfg.is_organic = true
	main_cfg.weight_ratio = 8.5
	main_cfg.effective_mass = BigNumber.from_non_negative(8.5)

	var main_ent: TerrainEntityState = TerrainEntityState.new()
	main_ent.reset(&"main_1", main_cfg, Vector2(960.0, ground_y), ground_y, 700.0, 1200.0, 1.0)
	ctrl_res.register_entity(main_ent)
	var _ev_mix: AbductionFrameEvents = ctrl_res.step(0.05, ufo_pos, beam, false)
	assert_false(
		bool(beam.get("has_only_residual_prey")),
		"Mixed residual + main prey must set has_only_residual_prey == false"
	)
	assert_almost_eq(
		float(beam.get("heaviest_abducting_weight_ratio")),
		8.5,
		1e-6,
		"heaviest_abducting_weight_ratio must equal the heaviest abducting prey weight_ratio"
	)
