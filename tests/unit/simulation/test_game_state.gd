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
