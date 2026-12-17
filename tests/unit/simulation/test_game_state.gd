extends GutTest


func test_create_new_game_initializes_canonical_scale_1_base_values() -> void:
	var state: GameState = GameState.create_new_game(1796683200)

	assert_true(state.biomass.is_zero(), "Initial Biomass must be 0")
	assert_true(state.scrap.is_zero(), "Initial Scrap must be 0")
	assert_true(state.mutant_chromosomes.is_zero(), "Initial Mutant Chromosomes must be 0")
	assert_eq(state.scale_level, 1, "Initial Scale Level must be 1")
	assert_true(state.irreversible_scrap_floor.is_zero(), "Initial Scrap Floor must be 0")
	assert_eq(state.active_zone, &"zone_1_micro_garden", "Initial Active Zone must be Zone 1")
	assert_true(state.upgrade_levels.is_empty(), "Initial upgrade levels dictionary must be empty")
	assert_eq(state.get_upgrade_level(&"bio_seed_01"), 0, "Missing upgrade key must default to 0")
	assert_eq(state.last_saved_utc, 1796683200, "last_saved_utc must match injected UTC timestamp")


func test_duplicate_state_isolates_upgrade_levels_and_negative_utc_clamps() -> void:
	var original: GameState = GameState.create_new_game(-100)
	assert_eq(original.last_saved_utc, 0, "Negative UTC timestamp must clamp to 0")

	original.upgrade_levels[&"eng_seed_01"] = 3
	assert_eq(original.get_upgrade_level(&"eng_seed_01"), 3)

	var copy_state: GameState = original.duplicate_state()
	copy_state.upgrade_levels[&"eng_seed_01"] = 9

	assert_eq(
		original.get_upgrade_level(&"eng_seed_01"),
		3,
		"Mutating duplicate_state().upgrade_levels must not mutate original GameState"
	)
	assert_eq(copy_state.get_upgrade_level(&"eng_seed_01"), 9)


func test_apply_incursion_liquidation_credits_loot_and_raises_scrap_floor() -> void:
	var state: GameState = GameState.create_new_game(1000)
	var incursion: IncursionSession = IncursionSession.create_zone_1()
	incursion.add_pending_loot(BigNumber.try_parse(2.5, 2), BigNumber.try_parse(5.0, 1))

	var liquidated: GameState = state.apply_incursion_liquidation(incursion, 1200)
	assert_true(liquidated.biomass.eq(BigNumber.try_parse(2.5, 2)))
	assert_true(liquidated.scrap.eq(BigNumber.try_parse(5.0, 1)))
	assert_true(
		liquidated.irreversible_scrap_floor.eq(BigNumber.try_parse(5.0, 1)),
		"Irreversible scrap floor must advance monotonically when scrap increases"
	)
	assert_eq(liquidated.last_saved_utc, 1200)


func test_apply_upgrade_purchase_allows_spending_scrap_to_zero_while_preserving_floor() -> void:
	var eng_def: UpgradeDefinition = UpgradeDefinition.new()
	eng_def.id = &"eng_seed_01"
	eng_def.branch = UpgradeDefinition.Branch.ENGINEERING
	eng_def.base_cost_mantissa = 5.0
	eng_def.base_cost_exponent = 1
	eng_def.cost_growth_factor = 2.0
	eng_def.max_level = 5

	var state: GameState = GameState.create_new_game(1000)
	state.scrap = BigNumber.try_parse(5.0, 1)
	state.irreversible_scrap_floor = BigNumber.try_parse(5.0, 1)

	var after_buy: GameState = state.apply_upgrade_purchase(
		eng_def, BigNumber.try_parse(5.0, 1), 1300
	)
	assert_not_null(after_buy, "Valid engineering upgrade purchase must succeed")
	assert_true(
		after_buy.scrap.is_zero(),
		"Spending all scrap must legitimately bring scrap to 0 even when floor > 0 (FR-003)"
	)
	assert_true(
		after_buy.irreversible_scrap_floor.eq(BigNumber.try_parse(5.0, 1)),
		"Irreversible scrap floor must remain 50 after spending scrap"
	)
	assert_eq(after_buy.get_upgrade_level(&"eng_seed_01"), 1)
	assert_eq(after_buy.last_saved_utc, 1300)


func test_apply_prestige_reset_clears_bio_and_eng_but_preserves_genetic_and_chromosomes() -> void:
	var bio_def: UpgradeDefinition = UpgradeDefinition.new()
	bio_def.id = &"bio_seed_01"
	bio_def.branch = UpgradeDefinition.Branch.BIOLOGICAL
	var eng_def: UpgradeDefinition = UpgradeDefinition.new()
	eng_def.id = &"eng_seed_01"
	eng_def.branch = UpgradeDefinition.Branch.ENGINEERING
	var gen_def: UpgradeDefinition = UpgradeDefinition.new()
	gen_def.id = &"gen_seed_01"
	gen_def.branch = UpgradeDefinition.Branch.GENETIC

	var catalog: Dictionary = {
		&"bio_seed_01": bio_def,
		&"eng_seed_01": eng_def,
		&"gen_seed_01": gen_def,
	}

	var state: GameState = GameState.create_new_game(1000)
	state.biomass = BigNumber.try_parse(9.0, 4)
	state.scrap = BigNumber.try_parse(3.0, 3)
	state.irreversible_scrap_floor = BigNumber.try_parse(5.0, 3)
	state.mutant_chromosomes = BigNumber.try_parse(1.0, 1)
	state.scale_level = 2
	state.upgrade_levels[&"bio_seed_01"] = 4
	state.upgrade_levels[&"eng_seed_01"] = 2
	state.upgrade_levels[&"gen_seed_01"] = 3

	var prestiged: GameState = state.apply_prestige_reset(
		BigNumber.try_parse(2.5, 1), catalog, 2000
	)
	assert_true(prestiged.biomass.is_zero(), "Biomass must reset to 0 on Prestige")
	assert_true(prestiged.scrap.is_zero(), "Scrap must reset to 0 on Prestige")
	assert_true(
		prestiged.irreversible_scrap_floor.is_zero(),
		"Irreversible scrap floor must reset to 0 on Prestige"
	)
	assert_eq(prestiged.scale_level, 1, "Scale level must reset to 1 on Prestige")
	assert_eq(prestiged.active_zone, GameState.ZONE_1_MICRO_GARDEN)
	assert_true(
		prestiged.mutant_chromosomes.eq(BigNumber.try_parse(3.5, 1)),
		"Mutant chromosomes must accumulate awarded prestige chromosomes (10 + 25 = 35)"
	)
	assert_eq(prestiged.get_upgrade_level(&"bio_seed_01"), 0, "BIOLOGICAL must reset to 0")
	assert_eq(prestiged.get_upgrade_level(&"eng_seed_01"), 0, "ENGINEERING must reset to 0")
	assert_eq(prestiged.get_upgrade_level(&"gen_seed_01"), 3, "GENETIC must be preserved")
	assert_eq(prestiged.last_saved_utc, 2000)


func test_apply_prestige_reset_clears_suction_and_metabolism_preserving_genetic() -> void:
	# Characterization of the existing production behavior (data-model.md §3):
	# BIOLOGICAL resets to internal 0 (display Nivel 1) while GENETIC is preserved.
	var suction_def: UpgradeDefinition = UpgradeDefinition.new()
	suction_def.id = &"suction_force"
	suction_def.branch = UpgradeDefinition.Branch.BIOLOGICAL
	var metabolism_def: UpgradeDefinition = UpgradeDefinition.new()
	metabolism_def.id = &"metabolism"
	metabolism_def.branch = UpgradeDefinition.Branch.BIOLOGICAL
	var gen_def: UpgradeDefinition = UpgradeDefinition.new()
	gen_def.id = &"gen_seed_01"
	gen_def.branch = UpgradeDefinition.Branch.GENETIC

	var catalog: Dictionary = {
		&"suction_force": suction_def,
		&"metabolism": metabolism_def,
		&"gen_seed_01": gen_def,
	}

	var state: GameState = GameState.create_new_game(1000)
	state.mutant_chromosomes = BigNumber.try_parse(1.0, 1)
	state.upgrade_levels[&"suction_force"] = 3
	state.upgrade_levels[&"metabolism"] = 2
	state.upgrade_levels[&"gen_seed_01"] = 4

	var prestiged: GameState = state.apply_prestige_reset(
		BigNumber.try_parse(2.5, 1), catalog, 2000
	)
	assert_eq(
		prestiged.get_upgrade_level(&"suction_force"),
		0,
		"suction_force must reset to internal 0 (display Nivel 1)"
	)
	assert_eq(
		prestiged.get_upgrade_level(&"metabolism"),
		0,
		"metabolism must reset to internal 0 (display Nivel 1)"
	)
	assert_eq(prestiged.get_upgrade_level(&"gen_seed_01"), 4, "GENETIC must be preserved")
	assert_true(
		prestiged.mutant_chromosomes.eq(BigNumber.try_parse(3.5, 1)),
		"Mutant chromosomes must accumulate the prestige award"
	)
	assert_eq(prestiged.last_saved_utc, 2000)


func test_sanitize_invariants_clamps_scale_level_to_min_and_max_bounds() -> void:
	var state: GameState = GameState.create_new_game(1000)

	state.scale_level = 0
	state.sanitize_invariants()
	assert_eq(
		state.scale_level,
		GameState.MIN_SCALE_LEVEL,
		"scale_level below MIN_SCALE_LEVEL must clamp to MIN_SCALE_LEVEL"
	)

	state.scale_level = GameState.MAX_SCALE_LEVEL + 5
	state.sanitize_invariants()
	assert_eq(
		state.scale_level,
		GameState.MAX_SCALE_LEVEL,
		"scale_level above MAX_SCALE_LEVEL must clamp to MAX_SCALE_LEVEL"
	)


func test_duplicate_state_clamps_scale_level_to_min_and_max_bounds() -> void:
	var low_state: GameState = GameState.create_new_game(1000)
	low_state.scale_level = -3
	var low_copy: GameState = low_state.duplicate_state()
	assert_eq(
		low_copy.scale_level,
		GameState.MIN_SCALE_LEVEL,
		"duplicate_state() must clamp scale_level below MIN_SCALE_LEVEL"
	)

	var high_state: GameState = GameState.create_new_game(1000)
	high_state.scale_level = GameState.MAX_SCALE_LEVEL + 99
	var high_copy: GameState = high_state.duplicate_state()
	assert_eq(
		high_copy.scale_level,
		GameState.MAX_SCALE_LEVEL,
		"duplicate_state() must clamp scale_level above MAX_SCALE_LEVEL"
	)


func test_us4_emergency_abort_discards_pending_scrap_but_preserves_scale_and_floor() -> void:
	var state: GameState = GameState.create_new_game(1000)
	state.scrap = BigNumber.try_parse(4.5, 2)
	state.scale_level = 2
	state.irreversible_scrap_floor = BigNumber.try_parse(4.0, 2)

	var incursion := IncursionSession.new(&"zone_1", 1.0, 45.0, Vector2(960.0, 200.0))
	incursion.add_pending_loot(BigNumber.try_parse(1.0, 2), BigNumber.try_parse(2.5, 2))

	var aborted: GameState = state.liquidate_incursion(
		incursion, IncursionSession.FinishReason.ABORTO_EMERGENCIA
	)
	assert_true(
		aborted.scrap.eq(BigNumber.try_parse(4.5, 2)),
		"ABORTO_EMERGENCIA must discard pending_scrap"
	)
	assert_eq(aborted.scale_level, 2, "ABORTO_EMERGENCIA must preserve scale_level")
	assert_true(
		aborted.irreversible_scrap_floor.eq(BigNumber.try_parse(4.0, 2)),
		"ABORTO_EMERGENCIA must preserve irreversible_scrap_floor"
	)


func test_us4_new_game_and_prestige_reset_scale_level_and_floor() -> void:
	var state: GameState = GameState.create_new_game(1000)
	state.scale_level = 3
	state.irreversible_scrap_floor = BigNumber.try_parse(4.0, 3)

	var fresh: GameState = GameState.create_new_game(2000)
	assert_eq(fresh.scale_level, 1)
	assert_true(fresh.irreversible_scrap_floor.is_zero())

	var prestiged: GameState = state.apply_prestige_reset(BigNumber.zero(), {}, 3000)
	assert_eq(prestiged.scale_level, 1)
	assert_true(prestiged.irreversible_scrap_floor.is_zero())


func test_us5_scale_level_bounds_are_strictly_1_to_4() -> void:
	assert_eq(GameState.MIN_SCALE_LEVEL, 1, "MIN_SCALE_LEVEL must be 1")
	assert_eq(GameState.MAX_SCALE_LEVEL, 4, "MAX_SCALE_LEVEL must be capped at 4 (US5)")

	var state: GameState = GameState.create_new_game(1000)
	state.scale_level = 0
	state.sanitize_invariants()
	assert_eq(state.scale_level, 1, "scale_level < 1 must clamp to 1")

	state.scale_level = 5
	state.sanitize_invariants()
	assert_eq(state.scale_level, 4, "scale_level > 4 must clamp to 4")

	state.scale_level = 7
	var cloned: GameState = state.duplicate_state()
	assert_eq(cloned.scale_level, 4, "duplicate_state() must clamp scale_level to 4")


func test_us5_irreversible_scrap_floor_is_monotonic_across_damage_spending_and_abort() -> void:
	var eng_def: UpgradeDefinition = UpgradeDefinition.new()
	eng_def.id = &"eng_hull_01"
	eng_def.branch = UpgradeDefinition.Branch.ENGINEERING
	eng_def.base_cost_mantissa = 4.0
	eng_def.base_cost_exponent = 3
	eng_def.cost_growth_factor = 2.0
	eng_def.max_level = 5

	var state: GameState = GameState.create_new_game(1000)
	state.scrap = BigNumber.try_parse(4.0, 3)
	state.irreversible_scrap_floor = BigNumber.try_parse(4.0, 3)
	state.scale_level = 3

	var after_spend: GameState = state.apply_upgrade_purchase(
		eng_def, BigNumber.try_parse(4.0, 3), 1100
	)
	assert_not_null(after_spend)
	assert_true(after_spend.scrap.is_zero(), "Spending all scrap must reduce scrap to 0")
	assert_true(
		after_spend.irreversible_scrap_floor.eq(BigNumber.try_parse(4.0, 3)),
		"Spending scrap must never decrease irreversible_scrap_floor"
	)
	assert_eq(after_spend.scale_level, 3, "Spending scrap must never decrease scale_level")

	var incursion: IncursionSession = IncursionSession.create_zone_1()
	incursion.current_scale_level = 3
	incursion.add_pending_loot(BigNumber.try_parse(2.0, 2), BigNumber.try_parse(5.0, 2))
	incursion.apply_threat_hit(25.0)
	var after_abort: GameState = after_spend.liquidate_incursion(
		incursion, IncursionSession.FinishReason.ABORTO_EMERGENCIA, 1200
	)
	assert_true(after_abort.scrap.is_zero(), "Abort must discard pending scrap")
	assert_true(
		after_abort.irreversible_scrap_floor.eq(BigNumber.try_parse(4.0, 3)),
		"Hull damage and emergency abort must never decrease irreversible_scrap_floor"
	)
	assert_eq(after_abort.scale_level, 3, "Abort must preserve scale_level")

	var small_incursion: IncursionSession = IncursionSession.create_zone_1()
	small_incursion.current_scale_level = 3
	small_incursion.add_pending_loot(BigNumber.zero(), BigNumber.try_parse(1.0, 2))
	var after_small_liq: GameState = after_abort.apply_incursion_liquidation(small_incursion, 1300)
	assert_true(
		after_small_liq.irreversible_scrap_floor.eq(BigNumber.try_parse(4.0, 3)),
		"Liquidating scrap below floor must keep irreversible_scrap_floor monotonic"
	)


func test_us5_escala_4_cap_holds_on_liquidation_and_abort() -> void:
	var state: GameState = GameState.create_new_game(1000)
	state.scale_level = 4
	state.irreversible_scrap_floor = BigNumber.try_parse(4.0, 4)

	var incursion: IncursionSession = IncursionSession.create_zone_1()
	incursion.current_scale_level = 6
	incursion.add_pending_loot(BigNumber.try_parse(1.0, 3), BigNumber.try_parse(1.0, 5))

	var liquidated: GameState = state.apply_incursion_liquidation(incursion, 1400)
	assert_eq(liquidated.scale_level, 4, "Liquidation must cap scale_level at 4")

	var aborted: GameState = state.liquidate_incursion(
		incursion, IncursionSession.FinishReason.ABORTO_EMERGENCIA, 1500
	)
	assert_eq(aborted.scale_level, 4, "Abort must cap scale_level at 4")


func test_us5_new_game_and_prestige_reset_from_escala_4_restore_scale_1_and_zero_floor() -> void:
	var state: GameState = GameState.create_new_game(1000)
	state.scale_level = 4
	state.irreversible_scrap_floor = BigNumber.try_parse(4.0, 4)
	state.active_zone = GameState.ZONE_2_FARM

	var fresh: GameState = GameState.create_new_game(2000)
	assert_eq(fresh.scale_level, 1, "New Game must restore Escala 1")
	assert_true(fresh.irreversible_scrap_floor.is_zero(), "New Game must restore scrap floor to 0")
	assert_eq(fresh.active_zone, GameState.ZONE_1_MICRO_GARDEN)

	var prestiged: GameState = state.apply_prestige_reset(BigNumber.try_parse(1.0, 1), {}, 3000)
	assert_eq(prestiged.scale_level, 1, "Prestige reset must restore Escala 1")
	assert_true(
		prestiged.irreversible_scrap_floor.is_zero(),
		"Prestige reset must restore scrap floor to 0"
	)
	assert_eq(prestiged.active_zone, GameState.ZONE_1_MICRO_GARDEN)
