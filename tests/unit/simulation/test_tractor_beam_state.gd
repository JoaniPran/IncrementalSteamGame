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
	assert_almost_eq(beam.effective_width, 120.0, 1e-6)
	assert_almost_eq(beam.effective_vertical_reach, 720.0, 1e-6)
	assert_eq(beam.captured_entity_ids.size(), 0)


func test_require_fresh_press_ignores_held_input_until_released() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)

	# Held on first frame while require_fresh_press is true -> stays OFF
	beam.step(0.05, true, false, ufo_pos, 0.0, 820.0)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.OFF)
	assert_true(beam.require_fresh_press)
	assert_false(beam.is_suction_enabled())

	# Release clears require_fresh_press
	beam.step(0.016, false, false, ufo_pos, 0.0, 820.0)
	assert_false(beam.require_fresh_press)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.OFF)

	# Fresh press starts DEPLOYING
	beam.step(0.02, true, false, ufo_pos, 0.0, 820.0)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.DEPLOYING)
	assert_true(beam.is_suction_enabled())


func test_deploy_and_retract_timings_respect_spec_thresholds() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)

	# Clear fresh-press guard
	beam.step(0.016, false, false, ufo_pos, 0.0, 820.0)

	# Deploy must complete in < 0.1 s
	beam.step(0.03, true, false, ufo_pos, 0.0, 820.0)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.DEPLOYING)
	assert_gt(beam.phase_progress, 0.0)
	assert_lt(beam.phase_progress, 1.0)
	assert_true(beam.is_suction_enabled())

	beam.step(0.07, true, false, ufo_pos, 0.0, 820.0)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.ACTIVE)
	assert_almost_eq(beam.phase_progress, 1.0, 1e-6)
	assert_true(beam.is_suction_enabled())

	# Retract must complete in < 0.08 s
	beam.step(0.02, false, false, ufo_pos, 0.0, 820.0)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.RETRACTING)
	assert_false(beam.is_suction_enabled())

	beam.step(0.06, false, false, ufo_pos, 0.0, 820.0)
	assert_eq(beam.phase, TractorBeamState.BeamPhase.OFF)
	assert_almost_eq(beam.phase_progress, 0.0, 1e-6)


func test_geometry_rotates_with_tilt_and_clips_cleanly_at_ground_y() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var tilt: float = 0.25
	var ground_y: float = 820.0

	beam.step(0.016, false, false, ufo_pos, tilt, ground_y)
	beam.step(0.1, true, false, ufo_pos, tilt, ground_y)

	var expected_origin: Vector2 = ufo_pos + beam.hatch_local_offset.rotated(tilt)
	var expected_dir: Vector2 = Vector2.DOWN.rotated(tilt).normalized()
	assert_almost_eq(beam.hatch_world_origin.x, expected_origin.x, 1e-4)
	assert_almost_eq(beam.hatch_world_origin.y, expected_origin.y, 1e-4)
	assert_almost_eq(beam.beam_direction.x, expected_dir.x, 1e-4)
	assert_almost_eq(beam.beam_direction.y, expected_dir.y, 1e-4)
	assert_almost_eq(beam.ground_contact_point.y, ground_y, 1e-4)
	assert_gt(beam.beam_length, 0.0)

	var expected_length: float = (ground_y - expected_origin.y) / expected_dir.y
	assert_almost_eq(beam.beam_length, expected_length, 1e-3)


func test_uniform_rectangular_column_detection_and_suction_effectiveness() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	beam.effective_width = 120.0
	beam.effective_vertical_reach = 400.0
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)
	var ground_y: float = 820.0

	# Inactive beam never detects points
	beam.step(0.016, false, false, ufo_pos, 0.0, ground_y)
	assert_false(beam.is_point_in_beam(Vector2(960.0, 500.0)))
	assert_almost_eq(beam.get_suction_effectiveness_at(Vector2(960.0, 500.0)), 0.0, 1e-6)

	# Activate beam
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
	beam.step(0.016, false, false, max_alt_ufo, 0.0, 820.0)
	beam.step(0.1, true, false, max_alt_ufo, 0.0, 820.0)

	var ground_eff: float = beam.get_suction_effectiveness_at(Vector2(960.0, 820.0))
	assert_almost_eq(ground_eff, 0.20, 1e-6)
	assert_almost_eq(beam.get_suction_effectiveness_at(Vector2(960.0, 820.0), 0.35), 0.35, 1e-6)
	assert_almost_eq(beam.get_suction_effectiveness_at(Vector2(960.0 + 70.0, 820.0)), 0.0, 1e-6)

	beam.is_overloaded = true
	assert_true(beam.is_overloaded)
	beam.force_off()
	assert_false(beam.is_overloaded)


func test_captured_entities_released_on_retract_and_block_and_auto_fire() -> void:
	var beam: TractorBeamState = TractorBeamState.new()
	var ufo_pos: Vector2 = Vector2(960.0, 140.0)

	beam.step(0.016, false, false, ufo_pos, 0.0, 820.0)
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
	beam.step(0.1, false, false, ufo_pos, 0.0, 820.0)
	beam.register_detected_entities([&"cow_04"])
	var forced_released: Array[StringName] = beam.force_off()
	assert_eq(beam.phase, TractorBeamState.BeamPhase.OFF)
	assert_almost_eq(beam.phase_progress, 0.0, 1e-6)
	assert_true(beam.require_fresh_press)
	assert_eq(forced_released.size(), 1)
	assert_eq(forced_released[0], &"cow_04")
