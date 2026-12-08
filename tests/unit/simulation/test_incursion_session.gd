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
