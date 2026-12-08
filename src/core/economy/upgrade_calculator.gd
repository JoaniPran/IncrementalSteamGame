class_name UpgradeCalculator
extends RefCounted


static func calculate_cost(definition: UpgradeDefinition, current_level: int) -> BigNumber:
	if definition == null:
		return BigNumber.zero()
	var base_cost: BigNumber = BigNumber.try_parse(
		definition.base_cost_mantissa, definition.base_cost_exponent
	)
	if base_cost == null:
		return BigNumber.zero()

	var level: int = maxi(current_level, 0)
	var growth_val: float = maxf(definition.cost_growth_factor, 1.0)
	var growth_bn: BigNumber = BigNumber.from_non_negative(growth_val)
	if growth_bn == null:
		return base_cost
	return base_cost.mul(growth_bn.pow_int(level))


static func is_max_level(definition: UpgradeDefinition, current_level: int) -> bool:
	if definition == null:
		return true
	if definition.max_level <= 0:
		return false
	return maxi(current_level, 0) >= definition.max_level


static func can_afford(state: GameState, definition: UpgradeDefinition) -> bool:
	if state == null or definition == null:
		return false
	var current_level: int = state.get_upgrade_level(definition.id)
	if is_max_level(definition, current_level):
		return false
	var cost: BigNumber = calculate_cost(definition, current_level)
	var balance: BigNumber = _get_branch_balance(state, definition.branch)
	return balance.gte(cost)


static func _get_branch_balance(state: GameState, branch: UpgradeDefinition.Branch) -> BigNumber:
	match branch:
		UpgradeDefinition.Branch.BIOLOGICAL:
			return state.biomass
		UpgradeDefinition.Branch.ENGINEERING:
			return state.scrap
		UpgradeDefinition.Branch.GENETIC:
			return state.mutant_chromosomes
	return BigNumber.zero()
