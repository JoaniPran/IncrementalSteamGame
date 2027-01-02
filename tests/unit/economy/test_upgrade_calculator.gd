extends GutTest

const SUCTION_FORCE_PATH: String = "res://src/data/upgrades/suction_force.tres"
const METABOLISM_PATH: String = "res://src/data/upgrades/metabolism.tres"


func _make_upgrade(
	id: StringName,
	branch: UpgradeDefinition.Branch,
	mantissa: float,
	exponent: int,
	growth: float,
	max_lvl: int
) -> UpgradeDefinition:
	var def: UpgradeDefinition = UpgradeDefinition.new()
	def.id = id
	def.display_name = String(id)
	def.description = "Seed upgrade %s" % String(id)
	def.branch = branch
	def.base_cost_mantissa = mantissa
	def.base_cost_exponent = exponent
	def.cost_growth_factor = growth
	def.max_level = max_lvl
	return def


func test_upgrade_calculator_exponential_cost_curve_and_max_level() -> void:
	var bio_def: UpgradeDefinition = _make_upgrade(
		&"bio_seed_01", UpgradeDefinition.Branch.BIOLOGICAL, 1.0, 1, 2.0, 3
	)

	var cost_0: BigNumber = UpgradeCalculator.calculate_cost(bio_def, 0)
	var cost_1: BigNumber = UpgradeCalculator.calculate_cost(bio_def, 1)
	var cost_2: BigNumber = UpgradeCalculator.calculate_cost(bio_def, 2)

	assert_true(cost_0.eq(BigNumber.try_parse(1.0, 1)), "Level 0 cost must be 10 (1e1)")
	assert_true(cost_1.eq(BigNumber.try_parse(2.0, 1)), "Level 1 cost must be 20 (10 * 2^1)")
	assert_true(cost_2.eq(BigNumber.try_parse(4.0, 1)), "Level 2 cost must be 40 (10 * 2^2)")

	assert_false(UpgradeCalculator.is_max_level(bio_def, 2), "Level 2 < max_level 3")
	assert_true(UpgradeCalculator.is_max_level(bio_def, 3), "Level 3 reaches max_level 3")

	var unlimited_def: UpgradeDefinition = _make_upgrade(
		&"gen_seed_01", UpgradeDefinition.Branch.GENETIC, 5.0, 0, 1.5, 0
	)
	assert_false(
		UpgradeCalculator.is_max_level(unlimited_def, 999), "max_level == 0 means unlimited levels"
	)


func test_upgrade_calculator_can_afford_checks_branch_currency_and_cap() -> void:
	var eng_def: UpgradeDefinition = _make_upgrade(
		&"eng_seed_01", UpgradeDefinition.Branch.ENGINEERING, 5.0, 1, 2.0, 1
	)
	var state: GameState = GameState.create_new_game(1000)
	state.scrap = BigNumber.try_parse(4.9, 1)
	assert_false(
		UpgradeCalculator.can_afford(state, eng_def), "49 scrap cannot afford 50 scrap upgrade"
	)

	state.scrap = BigNumber.try_parse(5.0, 1)
	assert_true(
		UpgradeCalculator.can_afford(state, eng_def), "50 scrap can afford 50 scrap upgrade"
	)

	state.upgrade_levels[&"eng_seed_01"] = 1
	assert_false(
		UpgradeCalculator.can_afford(state, eng_def),
		"Upgrade already at max_level cannot be purchased again"
	)


func test_suction_force_resource_matches_data_model_definition() -> void:
	var def: UpgradeDefinition = load(SUCTION_FORCE_PATH)
	assert_not_null(def, "suction_force.tres must exist and load as UpgradeDefinition")
	if def == null:
		return

	assert_eq(def.id, &"suction_force", "UpgradeDefinition.id must be suction_force")
	assert_eq(
		def.branch,
		UpgradeDefinition.Branch.BIOLOGICAL,
		"suction_force must be paid with Biomasa (BIOLOGICAL branch)"
	)
	assert_almost_eq(def.base_cost_mantissa, 1.0, 1e-6, "Base cost mantissa must be 1.0")
	assert_eq(def.base_cost_exponent, 1, "Base cost exponent must be 1 (base cost 10)")
	assert_almost_eq(def.cost_growth_factor, 1.5, 1e-6, "Cost growth factor must be 1.5")
	assert_eq(def.max_level, 10, "suction_force max_level must be 10")


func test_suction_force_cost_curve_matches_internal_levels() -> void:
	var def: UpgradeDefinition = load(SUCTION_FORCE_PATH)
	assert_not_null(def, "suction_force.tres must exist")
	if def == null:
		return

	var cost_0: BigNumber = UpgradeCalculator.calculate_cost(def, 0)
	var cost_1: BigNumber = UpgradeCalculator.calculate_cost(def, 1)
	var cost_2: BigNumber = UpgradeCalculator.calculate_cost(def, 2)

	assert_true(cost_0.eq(BigNumber.try_parse(1.0, 1)), "Internal level 0 cost must be 10")
	assert_true(cost_1.eq(BigNumber.try_parse(1.5, 1)), "Internal level 1 cost must be 15")
	assert_true(cost_2.eq(BigNumber.try_parse(2.25, 1)), "Internal level 2 cost must be 22.5")


func test_suction_force_can_afford_exact_balance_and_max_level() -> void:
	var def: UpgradeDefinition = load(SUCTION_FORCE_PATH)
	assert_not_null(def, "suction_force.tres must exist")
	if def == null:
		return

	var state: GameState = GameState.create_new_game(0)
	state.biomass = BigNumber.try_parse(1.0, 1)
	assert_true(
		UpgradeCalculator.can_afford(state, def),
		"Balance exactly equal to cost (10) must be affordable"
	)

	state.biomass = BigNumber.try_parse(9.9, 0)
	assert_false(
		UpgradeCalculator.can_afford(state, def), "Balance below cost (9.9) must not be affordable"
	)

	state.biomass = BigNumber.try_parse(1.0, 3)
	state.upgrade_levels[&"suction_force"] = 10
	assert_true(UpgradeCalculator.is_max_level(def, 10), "Level 10 reaches max_level 10")
	assert_false(
		UpgradeCalculator.can_afford(state, def),
		"Upgrade at max_level cannot be purchased even with enough balance"
	)


func test_metabolism_resource_matches_data_model_definition() -> void:
	var def: UpgradeDefinition = load(METABOLISM_PATH)
	assert_not_null(def, "metabolism.tres must exist and load as UpgradeDefinition")
	if def == null:
		return

	assert_eq(def.id, &"metabolism", "UpgradeDefinition.id must be metabolism")
	assert_eq(
		def.branch,
		UpgradeDefinition.Branch.BIOLOGICAL,
		"metabolism must be paid with Biomasa (BIOLOGICAL branch)"
	)
	assert_almost_eq(def.base_cost_mantissa, 1.0, 1e-6, "Base cost mantissa must be 1.0")
	assert_eq(def.base_cost_exponent, 1, "Base cost exponent must be 1 (base cost 10)")
	assert_almost_eq(def.cost_growth_factor, 1.5, 1e-6, "Cost growth factor must be 1.5")
	assert_eq(def.max_level, 10, "metabolism max_level must be 10")


func test_metabolism_cost_curve_matches_internal_levels() -> void:
	var def: UpgradeDefinition = load(METABOLISM_PATH)
	assert_not_null(def, "metabolism.tres must exist")
	if def == null:
		return

	var cost_0: BigNumber = UpgradeCalculator.calculate_cost(def, 0)
	var cost_1: BigNumber = UpgradeCalculator.calculate_cost(def, 1)
	var cost_2: BigNumber = UpgradeCalculator.calculate_cost(def, 2)

	assert_true(cost_0.eq(BigNumber.try_parse(1.0, 1)), "Internal level 0 cost must be 10")
	assert_true(cost_1.eq(BigNumber.try_parse(1.5, 1)), "Internal level 1 cost must be 15")
	assert_true(cost_2.eq(BigNumber.try_parse(2.25, 1)), "Internal level 2 cost must be 22.5")


func test_metabolism_can_afford_exact_balance_and_max_level() -> void:
	var def: UpgradeDefinition = load(METABOLISM_PATH)
	assert_not_null(def, "metabolism.tres must exist")
	if def == null:
		return

	var state: GameState = GameState.create_new_game(0)
	state.biomass = BigNumber.try_parse(1.0, 1)
	assert_true(
		UpgradeCalculator.can_afford(state, def),
		"Balance exactly equal to cost (10) must be affordable"
	)

	state.biomass = BigNumber.try_parse(9.9, 0)
	assert_false(
		UpgradeCalculator.can_afford(state, def), "Balance below cost (9.9) must not be affordable"
	)


func test_us512_beam_width_resource_cost_curve_floor_preservation_and_prestige() -> void:
	var def: UpgradeDefinition = load("res://src/data/upgrades/beam_width.tres")
	assert_not_null(def, "beam_width.tres must exist and load as UpgradeDefinition")
	if def == null:
		return

	assert_eq(def.id, &"beam_width")
	assert_eq(def.branch, UpgradeDefinition.Branch.ENGINEERING, "beam_width must use Scrap (M.I.)")
	assert_almost_eq(def.base_cost_mantissa, 5.0, 1e-6)
	assert_eq(def.base_cost_exponent, 1)
	assert_almost_eq(def.cost_growth_factor, 3.0, 1e-6)
	assert_eq(def.max_level, 4, "Level 1 to 5 requires 4 purchases (0-based max_level = 4)")

	# Direct exponential cost curve: 50, 150, 450, 1.35K -> MAX at internal level 4 (Display Level 5)
	assert_eq(UpgradeCalculator.calculate_cost(def, 0).format_display(), "50")
	assert_eq(UpgradeCalculator.calculate_cost(def, 1).format_display(), "150")
	assert_eq(UpgradeCalculator.calculate_cost(def, 2).format_display(), "450")
	assert_eq(UpgradeCalculator.calculate_cost(def, 3).format_display(), "1.35K")
	assert_false(UpgradeCalculator.is_max_level(def, 3))
	assert_true(UpgradeCalculator.is_max_level(def, 4))

	# Old save without beam_width defaults to internal level 0 (Level 1)
	var state: GameState = GameState.create_new_game(100)
	assert_eq(state.get_upgrade_level(&"beam_width"), 0)

	# Spending scrap must NEVER lower irreversible_scrap_floor
	state.scrap = BigNumber.from_non_negative(2000.0)
	state.irreversible_scrap_floor = BigNumber.from_non_negative(2000.0)
	for purchase_idx: int in range(4):
		var cost: BigNumber = UpgradeCalculator.calculate_cost(def, purchase_idx)
		assert_true(UpgradeCalculator.can_afford(state, def))
		var next: GameState = state.apply_upgrade_purchase(def, cost, 100 + purchase_idx)
		assert_not_null(next)
		state = next
		assert_true(
			state.irreversible_scrap_floor.eq(BigNumber.from_non_negative(2000.0)),
			"Irreversible scrap floor must never decrease when purchasing beam_width"
		)

	assert_eq(state.get_upgrade_level(&"beam_width"), 4)
	assert_false(UpgradeCalculator.can_afford(state, def), "MAX level must block further purchases")
	assert_null(
		state.apply_upgrade_purchase(def, UpgradeCalculator.calculate_cost(def, 4), 200),
		"Purchase at MAX level must be rejected"
	)

	# Prestige resets beam_width to Level 1 (0) while keeping Chromosomes and GENETIC upgrades
	var gen_def: UpgradeDefinition = load("res://src/data/upgrades/gen_seed_01.tres")
	state.upgrade_levels[&"gen_seed_01"] = 2
	var catalog: Dictionary = {&"beam_width": def, &"gen_seed_01": gen_def}
	var prestiged: GameState = state.apply_prestige_reset(
		BigNumber.from_non_negative(5.0), catalog, 300
	)
	assert_eq(prestiged.get_upgrade_level(&"beam_width"), 0, "Prestige must reset beam_width")
	assert_eq(
		prestiged.get_upgrade_level(&"gen_seed_01"), 2, "Prestige must preserve GENETIC upgrades"
	)
	assert_true(
		prestiged.mutant_chromosomes.eq(BigNumber.from_non_negative(5.0)),
		"Prestige must preserve awarded Mutant Chromosomes"
	)
