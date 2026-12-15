extends GutTest


func test_abduction_params_exposes_and_sanitizes_threat_hit_defaults() -> void:
	var params: IncursionAbductionParams = IncursionAbductionParams.new()
	assert_almost_eq(params.hit_loot_discount_fraction, 0.25, 0.0001)
	assert_almost_eq(params.cat_leap_damage_percent, 25.0, 0.0001)
	assert_almost_eq(params.farmer_pellet_damage_percent, 15.0, 0.0001)

	params.hit_loot_discount_fraction = 1.5
	params.cat_leap_damage_percent = -10.0
	params.farmer_pellet_damage_percent = NAN
	params.sanitize()
	assert_almost_eq(params.hit_loot_discount_fraction, 1.0, 0.0001)
	assert_almost_eq(params.cat_leap_damage_percent, 0.0, 0.0001)
	assert_almost_eq(params.farmer_pellet_damage_percent, 0.0, 0.0001)

	params.hit_loot_discount_fraction = -0.5
	params.sanitize()
	assert_almost_eq(params.hit_loot_discount_fraction, 0.0, 0.0001)


func test_apply_threat_hit_discounts_unconsolidated_loot_and_resets_pure_streak() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	session.add_pending_loot(
		BigNumber.from_non_negative(200.0), BigNumber.from_non_negative(100.0)
	)
	session.abduction_controller.manual_streak = 5

	var result: Dictionary = session.apply_threat_hit(25.0)
	assert_true(result.get("applied", false))
	assert_almost_eq(session.ufo_integrity_percent, 75.0, 0.0001)
	assert_eq(session.abduction_controller.manual_streak, 0)
	assert_true(session.pending_biomass.eq(BigNumber.from_non_negative(150.0)))
	assert_true(session.pending_scrap.eq(BigNumber.from_non_negative(75.0)))
	assert_true((result.get("lost_biomass") as BigNumber).eq(BigNumber.from_non_negative(50.0)))
	assert_true((result.get("lost_scrap") as BigNumber).eq(BigNumber.from_non_negative(25.0)))
	assert_false(session.is_finished)


func test_apply_threat_hit_preserves_banked_scrap_and_irreversible_floor() -> void:
	var state: GameState = GameState.new()
	state.scrap = BigNumber.from_non_negative(500.0)
	state.irreversible_scrap_floor = BigNumber.from_non_negative(400.0)
	state.scale_level = 2

	var session: IncursionSession = IncursionSession.create_zone_1()
	session.configure_scale_progression(state.scale_level, state.irreversible_scrap_floor)
	session.add_pending_loot(
		BigNumber.from_non_negative(100.0), BigNumber.from_non_negative(80.0)
	)

	session.apply_threat_hit(25.0)
	assert_true(state.scrap.eq(BigNumber.from_non_negative(500.0)))
	assert_true(state.irreversible_scrap_floor.eq(BigNumber.from_non_negative(400.0)))
	assert_eq(state.scale_level, 2)


func test_multi_pellet_burst_clamps_integrity_at_zero_and_triggers_single_abort() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	session.set_ufo_integrity(20.0)
	session.add_pending_loot(
		BigNumber.from_non_negative(400.0), BigNumber.from_non_negative(200.0)
	)

	var first: Dictionary = session.apply_threat_hit(15.0)
	assert_true(first.get("applied", false))
	assert_almost_eq(session.ufo_integrity_percent, 5.0, 0.0001)
	assert_false(session.is_finished)

	var second: Dictionary = session.apply_threat_hit(15.0)
	assert_true(second.get("applied", false))
	assert_true(second.get("triggered_abort", false))
	assert_almost_eq(session.ufo_integrity_percent, 0.0, 0.0001)
	assert_true(session.is_finished)
	assert_eq(session.finish_reason, IncursionSession.FinishReason.ABORTO_EMERGENCIA)

	var biomass_after_abort: BigNumber = session.pending_biomass.add(BigNumber.zero())
	var third: Dictionary = session.apply_threat_hit(15.0)
	assert_false(third.get("applied", true))
	assert_false(third.get("triggered_abort", true))
	assert_almost_eq(session.ufo_integrity_percent, 0.0, 0.0001)
	assert_true(session.pending_biomass.eq(biomass_after_abort))


func test_emergency_abort_liquidation_preserves_banked_scrap_floor_and_settings() -> void:
	var state: GameState = GameState.new()
	state.scrap = BigNumber.from_non_negative(450.0)
	state.irreversible_scrap_floor = BigNumber.from_non_negative(400.0)
	state.scale_level = 2

	var settings: SettingsState = SettingsState.new()
	settings.master_volume_percent = 65
	settings.sfx_volume_percent = 55

	var session: IncursionSession = IncursionSession.create_zone_1()
	session.configure_scale_progression(state.scale_level, state.irreversible_scrap_floor)
	session.add_pending_loot(
		BigNumber.from_non_negative(300.0), BigNumber.from_non_negative(120.0)
	)
	session.apply_threat_hit(100.0)
	assert_true(session.is_finished)
	assert_eq(session.finish_reason, IncursionSession.FinishReason.ABORTO_EMERGENCIA)

	state.liquidate_incursion(session, IncursionSession.FinishReason.ABORTO_EMERGENCIA)
	assert_true(state.scrap.eq(BigNumber.from_non_negative(450.0)))
	assert_true(state.irreversible_scrap_floor.eq(BigNumber.from_non_negative(400.0)))
	assert_eq(state.scale_level, 2)
	assert_eq(settings.master_volume_percent, 65)
	assert_eq(settings.sfx_volume_percent, 55)
