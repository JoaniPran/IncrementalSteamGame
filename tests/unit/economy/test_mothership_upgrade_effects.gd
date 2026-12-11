extends GutTest


func _make_base_params() -> IncursionAbductionParams:
	var params: IncursionAbductionParams = IncursionAbductionParams.new()
	params.suction_power = 320.0
	params.max_weight_capacity = 1.0
	params.metabolism_multiplier = 1.0
	return params


func test_suction_velocity_factor_scales_from_internal_level() -> void:
	assert_almost_eq(
		MothershipUpgradeEffects.suction_velocity_factor(0),
		1.0,
		1e-6,
		"Internal level 0 must have a neutral suction velocity factor"
	)
	assert_almost_eq(
		MothershipUpgradeEffects.suction_velocity_factor(1),
		1.25,
		1e-6,
		"Internal level 1 must multiply suction velocity by 1.25"
	)
	assert_almost_eq(
		MothershipUpgradeEffects.suction_velocity_factor(4),
		2.0,
		1e-6,
		"Internal level 4 must multiply suction velocity by 2.0"
	)


func test_suction_velocity_factor_sanitizes_negative_levels() -> void:
	assert_almost_eq(
		MothershipUpgradeEffects.suction_velocity_factor(-3),
		1.0,
		1e-6,
		"Negative internal levels must sanitize to level 0"
	)


func test_weight_capacity_factor_scales_from_internal_level() -> void:
	assert_almost_eq(
		MothershipUpgradeEffects.weight_capacity_factor(0),
		1.0,
		1e-6,
		"Internal level 0 must have a neutral weight capacity factor"
	)
	assert_almost_eq(
		MothershipUpgradeEffects.weight_capacity_factor(1),
		1.25,
		1e-6,
		"Internal level 1 must multiply weight capacity by 1.25"
	)
	assert_almost_eq(
		MothershipUpgradeEffects.weight_capacity_factor(-2),
		1.0,
		1e-6,
		"Negative internal levels must sanitize to level 0"
	)


func test_resolve_params_returns_new_instance_with_scaled_values() -> void:
	var base: IncursionAbductionParams = _make_base_params()
	var resolved: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(base, 1, 0)

	assert_not_null(resolved)
	assert_ne(resolved, base, "resolve_params must return a new instance")
	assert_almost_eq(
		resolved.suction_power,
		320.0 * 1.25,
		1e-6,
		"suction_power must scale with the suction velocity factor"
	)
	assert_almost_eq(
		resolved.max_weight_capacity,
		1.0 * 1.25,
		1e-6,
		"max_weight_capacity must scale with the weight capacity factor"
	)
	assert_almost_eq(
		base.suction_power,
		320.0,
		1e-6,
		"resolve_params must not mutate the base instance"
	)


func test_resolve_params_boulder_beast_heavy_boundary() -> void:
	var base: IncursionAbductionParams = _make_base_params()
	var level_0: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(base, 0, 0)
	var level_1: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(base, 1, 0)
	var heavy_weight_ratio: float = 1.25

	assert_true(
		heavy_weight_ratio > level_0.max_weight_capacity,
		"boulder_beast_heavy (1.25) must remain anchored at internal level 0"
	)
	assert_true(
		heavy_weight_ratio <= level_1.max_weight_capacity,
		"boulder_beast_heavy (1.25) must be abducible at internal level 1"
	)


func test_metabolism_factor_uses_internal_level_plus_one() -> void:
	assert_eq(
		MothershipUpgradeEffects.metabolism_factor(0),
		1,
		"Internal level 0 (display Nivel 1) must have a neutral factor of 1"
	)
	assert_eq(
		MothershipUpgradeEffects.metabolism_factor(1),
		2,
		"Internal level 1 (display Nivel 2) must multiply biomass by 2"
	)
	assert_eq(
		MothershipUpgradeEffects.metabolism_factor(4),
		5,
		"Internal level 4 (display Nivel 5) must multiply biomass by 5"
	)


func test_metabolism_factor_sanitizes_negative_levels() -> void:
	assert_eq(
		MothershipUpgradeEffects.metabolism_factor(-3),
		1,
		"Negative internal levels must sanitize to factor 1"
	)


func test_resolve_params_sets_metabolism_multiplier_from_internal_level() -> void:
	var base: IncursionAbductionParams = _make_base_params()
	var level_0: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(base, 0, 0)
	var level_1: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(base, 0, 1)

	assert_almost_eq(
		level_0.metabolism_multiplier,
		1.0,
		1e-6,
		"Internal level 0 must resolve metabolism_multiplier to 1.0"
	)
	assert_almost_eq(
		level_1.metabolism_multiplier,
		2.0,
		1e-6,
		"Internal level 1 must resolve metabolism_multiplier to 2.0"
	)
	assert_almost_eq(
		base.metabolism_multiplier,
		1.0,
		1e-6,
		"resolve_params must not mutate the base instance metabolism_multiplier"
	)
