extends GutTest


func test_incursion_session_zone_1_defaults_match_spec() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	assert_not_null(session)
	assert_eq(session.zone_id, &"zone_1_micro_garden")
	assert_almost_eq(session.framing_scale, 1.0, 1e-6)
	assert_almost_eq(session.max_antimatter_seconds, 20.0, 1e-6)
	assert_almost_eq(session.antimatter_seconds, 20.0, 1e-6)
	assert_almost_eq(session.ufo_integrity_percent, 100.0, 1e-6)
	assert_eq(session.ufo_spawn_anchor, Vector2(960.0, 140.0))
	assert_false(session.tractor_beam_active)
	assert_false(session.is_finished)
	assert_true(session.pending_biomass.eq(BigNumber.zero()))
	assert_true(session.pending_scrap.eq(BigNumber.zero()))


func test_incursion_session_antimatter_tick_clamps_and_finishes_at_zero() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	session.set_tractor_beam_active(true)
	assert_true(session.tractor_beam_active)

	session.apply_antimatter_tick(5.0)
	assert_almost_eq(session.antimatter_seconds, 15.0, 1e-6)
	assert_false(session.is_finished)

	session.apply_antimatter_tick(-3.0)
	assert_almost_eq(session.antimatter_seconds, 15.0, 1e-6)

	session.apply_antimatter_tick(25.0)
	assert_almost_eq(session.antimatter_seconds, 0.0, 1e-6)
	assert_true(session.is_finished)
	assert_false(session.tractor_beam_active)


func test_incursion_session_integrity_loot_finish_and_duplicate_state() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	session.set_ufo_integrity(150.0)
	assert_almost_eq(session.ufo_integrity_percent, 100.0, 1e-6)
	session.set_ufo_integrity(-10.0)
	assert_almost_eq(session.ufo_integrity_percent, 0.0, 1e-6)
	session.set_ufo_integrity(72.5)
	assert_almost_eq(session.ufo_integrity_percent, 72.5, 1e-6)

	session.add_pending_loot(BigNumber.from_non_negative(12.0), BigNumber.from_non_negative(4.0))
	assert_true(session.pending_biomass.eq(BigNumber.from_non_negative(12.0)))
	assert_true(session.pending_scrap.eq(BigNumber.from_non_negative(4.0)))

	var copy: IncursionSession = session.duplicate_state()
	assert_not_null(copy)
	assert_eq(copy.zone_id, session.zone_id)
	assert_almost_eq(copy.ufo_integrity_percent, 72.5, 1e-6)

	session.finish()
	assert_true(session.is_finished)
	assert_false(copy.is_finished, "Duplicate must be independent of original")

	session.set_tractor_beam_active(true)
	assert_false(session.tractor_beam_active)
	session.add_pending_loot(BigNumber.from_non_negative(5.0), BigNumber.from_non_negative(5.0))
	assert_true(session.pending_biomass.eq(BigNumber.from_non_negative(12.0)))


func test_incursion_session_step_frame_integrates_tractor_beam_and_releases_entities() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	assert_true(session.has_method("step_frame"), "IncursionSession must implement step_frame()")
	assert_true(session.has_method("set_paused"), "IncursionSession must implement set_paused()")
	assert_not_null(session.get("beam_state"), "IncursionSession must expose beam_state")
	if not session.has_method("step_frame") or session.get("beam_state") == null:
		return

	var beam: RefCounted = session.get("beam_state")
	var mouse_pos: Vector2 = session.ufo_spawn_anchor

	# Clear require_fresh_press, then activate beam
	session.call("step_frame", 0.016, mouse_pos, Vector2.ZERO, false)
	assert_false(session.tractor_beam_active)

	session.call("step_frame", 0.1, mouse_pos, Vector2.ZERO, true)
	assert_true(session.tractor_beam_active)
	assert_true(bool(beam.call("is_suction_enabled")))

	beam.call("register_detected_entities", [&"cow_a", &"cow_b"])
	var released: Variant = session.call("step_frame", 0.016, mouse_pos, Vector2.ZERO, false)
	assert_true(released is Array)
	if released is Array:
		var released_arr: Array = released
		assert_eq(released_arr.size(), 2)
		assert_true(released_arr.has(&"cow_a"))
		assert_true(released_arr.has(&"cow_b"))
	assert_false(session.tractor_beam_active)


func test_incursion_session_pause_antimatter_zero_and_integrity_zero_force_beam_off() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	assert_true(session.has_method("step_frame"), "IncursionSession must implement step_frame()")
	assert_true(session.has_method("set_paused"), "IncursionSession must implement set_paused()")
	if not session.has_method("step_frame") or not session.has_method("set_paused"):
		return

	var beam: RefCounted = session.get("beam_state")
	var mouse_pos: Vector2 = session.ufo_spawn_anchor

	# Activate beam and capture an entity
	session.call("step_frame", 0.016, mouse_pos, Vector2.ZERO, false)
	session.call("step_frame", 0.1, mouse_pos, Vector2.ZERO, true)
	beam.call("register_detected_entities", [&"cow_pause"])
	assert_true(session.tractor_beam_active)

	# Pausing forces beam OFF and returns released entities
	var pause_released: Variant = session.call("set_paused", true)
	assert_true(bool(session.get("is_paused")))
	assert_false(session.tractor_beam_active)
	assert_true(pause_released is Array and (pause_released as Array).has(&"cow_pause"))

	# Stepping while paused keeps beam OFF even with beam_held == true
	session.call("step_frame", 0.1, mouse_pos, Vector2.ZERO, true)
	assert_false(session.tractor_beam_active)

	# Unpausing still requires fresh press
	session.call("set_paused", false)
	session.call("step_frame", 0.05, mouse_pos, Vector2.ZERO, true)
	assert_false(session.tractor_beam_active)

	# Fresh press re-activates; antimatter == 0 forces beam OFF
	session.call("step_frame", 0.016, mouse_pos, Vector2.ZERO, false)
	session.call("step_frame", 0.1, mouse_pos, Vector2.ZERO, true)
	assert_true(session.tractor_beam_active)
	session.apply_antimatter_tick(25.0)
	assert_almost_eq(session.antimatter_seconds, 0.0, 1e-6)
	assert_false(session.tractor_beam_active)

	# New session: integrity == 0 forces beam OFF
	var session2: IncursionSession = IncursionSession.create_zone_1()
	session2.call("step_frame", 0.016, mouse_pos, Vector2.ZERO, false)
	session2.call("step_frame", 0.1, mouse_pos, Vector2.ZERO, true)
	assert_true(session2.tractor_beam_active)
	session2.set_ufo_integrity(0.0)
	session2.call("step_frame", 0.016, mouse_pos, Vector2.ZERO, true)
	assert_false(session2.tractor_beam_active)
