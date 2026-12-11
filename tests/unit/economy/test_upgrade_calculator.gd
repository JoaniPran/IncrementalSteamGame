extends GutTest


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
	var def: UpgradeDefinition = load("res://src/data/upgrades/suction_force.tres")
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
	var def: UpgradeDefinition = load("res://src/data/upgrades/suction_force.tres")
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
	var def: UpgradeDefinition = load("res://src/data/upgrades/suction_force.tres")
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
		UpgradeCalculator.can_afford(state, def),
		"Balance below cost (9.9) must not be affordable"
	)

	state.biomass = BigNumber.try_parse(1.0, 3)
	state.upgrade_levels[&"suction_force"] = 10
	assert_true(UpgradeCalculator.is_max_level(def, 10), "Level 10 reaches max_level 10")
	assert_false(
		UpgradeCalculator.can_afford(state, def),
		"Upgrade at max_level cannot be purchased even with enough balance"
	)


func test_metabolism_resource_matches_data_model_definition() -> void:
	var def: UpgradeDefinition = load("res://src/data/upgrades/metabolism.tres")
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
	var def: UpgradeDefinition = load("res://src/data/upgrades/metabolism.tres")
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
	var def: UpgradeDefinition = load("res://src/data/upgrades/metabolism.tres")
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
		UpgradeCalculator.can_afford(state, def),
		"Balance below cost (9.9) must not be affordable"
	)
