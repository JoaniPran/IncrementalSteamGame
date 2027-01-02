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
		base.suction_power, 320.0, 1e-6, "resolve_params must not mutate the base instance"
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


func test_active_inorganic_scrap_multiplier_scales_and_sanitizes() -> void:
	var mult_0: float = MothershipUpgradeEffects.active_inorganic_scrap_multiplier(0)
	var mult_1: float = MothershipUpgradeEffects.active_inorganic_scrap_multiplier(1)
	var mult_neg: float = MothershipUpgradeEffects.active_inorganic_scrap_multiplier(-3)
	assert_almost_eq(mult_0, 1.0, 1e-6, "Level 0 inorganic scrap multiplier must be 1.0")
	assert_gt(mult_1, 1.0, "Level 1 inorganic scrap multiplier must exceed 1.0")
	assert_almost_eq(mult_neg, 1.0, 1e-6, "Negative levels must sanitize to 1.0")


func test_chassis_enabled_scale_cap_maps_level_to_zone() -> void:
	assert_eq(
		MothershipUpgradeEffects.chassis_enabled_scale_cap(-1),
		1,
		"Negative chassis level clamps to Zone 1"
	)
	assert_eq(
		MothershipUpgradeEffects.chassis_enabled_scale_cap(0),
		1,
		"Chassis level 0 enables up to Zone 1"
	)
	assert_eq(
		MothershipUpgradeEffects.chassis_enabled_scale_cap(1),
		2,
		"Chassis level 1 enables up to Zone 2"
	)
	assert_eq(
		MothershipUpgradeEffects.chassis_enabled_scale_cap(2),
		3,
		"Chassis level 2 enables up to Zone 3"
	)
	assert_eq(
		MothershipUpgradeEffects.chassis_enabled_scale_cap(3),
		4,
		"Chassis level 3 enables up to Zone 4"
	)
	assert_eq(
		MothershipUpgradeEffects.chassis_enabled_scale_cap(99),
		4,
		"Chassis level > 3 clamps to Zone 4"
	)


func test_population_density_multiplier_scales_and_sanitizes() -> void:
	var pop_0: float = MothershipUpgradeEffects.population_density_multiplier(0)
	var pop_1: float = MothershipUpgradeEffects.population_density_multiplier(1)
	var pop_neg: float = MothershipUpgradeEffects.population_density_multiplier(-2)
	assert_almost_eq(pop_0, 1.0, 1e-6, "Level 0 population density multiplier must be 1.0")
	assert_gt(pop_1, 1.0, "Level 1 population density multiplier must exceed 1.0")
	assert_almost_eq(pop_neg, 1.0, 1e-6, "Negative levels must sanitize to 1.0")


func test_resolve_params_applies_scale_capacity_mult_to_weight_and_suction() -> void:
	var base: IncursionAbductionParams = _make_base_params()
	var scale_mult: float = 12.0
	var framing_mult: float = 1.25
	var effects_script: Script = MothershipUpgradeEffects
	var resolved_var: Variant = effects_script.call(
		"resolve_params", base, 1, 0, scale_mult, framing_mult
	)
	assert_true(resolved_var != null, "resolve_params must accept scale_capacity_mult and framing")
	if not (resolved_var is IncursionAbductionParams):
		return
	var resolved: IncursionAbductionParams = resolved_var

	assert_ne(resolved, base, "resolve_params must return a new instance")
	assert_almost_eq(
		resolved.max_weight_capacity,
		1.0 * 1.25 * scale_mult,
		1e-6,
		"max_weight_capacity must apply scale_capacity_mult after upgrade factor"
	)
	assert_almost_eq(
		resolved.suction_power,
		320.0 * 1.25 * framing_mult,
		1e-6,
		"suction_power must scale gently with framing_scale, decoupled from scale_capacity_mult"
	)
	assert_almost_eq(
		resolved.max_lift_speed,
		IncursionAbductionParams.BASE_MAX_LIFT_SPEED * framing_mult,
		1e-6,
		"max_lift_speed must scale with framing_scale"
	)
	assert_almost_eq(
		base.max_weight_capacity, 1.0, 1e-6, "resolve_params must not mutate base capacity"
	)
	assert_almost_eq(
		base.suction_power, 320.0, 1e-6, "resolve_params must not mutate base suction_power"
	)


func test_resolve_params_sanitizes_invalid_scale_capacity_mult() -> void:
	var base: IncursionAbductionParams = _make_base_params()
	var effects_script: Script = MothershipUpgradeEffects
	var invalid_mults: Array[float] = [0.0, -2.5, NAN, INF, -INF]
	for bad_mult: float in invalid_mults:
		var resolved_var: Variant = effects_script.call("resolve_params", base, 0, 0, bad_mult)
		assert_true(
			resolved_var != null,
			"resolve_params must accept 4th arg scale_capacity_mult for sanitization"
		)
		if not (resolved_var is IncursionAbductionParams):
			return
		var resolved: IncursionAbductionParams = resolved_var
		assert_almost_eq(
			resolved.max_weight_capacity,
			base.max_weight_capacity,
			1e-6,
			"Invalid scale_capacity_mult must sanitize to 1.0 for max_weight_capacity"
		)
		assert_almost_eq(
			resolved.suction_power,
			base.suction_power,
			1e-6,
			"Invalid scale_capacity_mult must sanitize to 1.0 for suction_power"
		)


func test_resolve_params_residual_ratio_le_0_10_yields_minimal_penalty_and_high_lift() -> void:
	var base: IncursionAbductionParams = _make_base_params()
	var effects_script: Script = MothershipUpgradeEffects
	var resolved_var: Variant = effects_script.call("resolve_params", base, 0, 0, 12.0)
	assert_true(resolved_var != null, "resolve_params must accept 4th arg scale_capacity_mult")
	if not (resolved_var is IncursionAbductionParams):
		return
	var resolved: IncursionAbductionParams = resolved_var
	var residual_weight_ratio: float = 1.1
	var ratio: float = residual_weight_ratio / resolved.max_weight_capacity
	assert_lte(ratio, 0.10, "Effective ratio for residual prey must be <= 0.10")
	assert_false(
		SuctionPenalty.is_overloaded(residual_weight_ratio, resolved.max_weight_capacity),
		"Residual prey with ratio <= 0.10 must never be overloaded"
	)
	var penalty: float = SuctionPenalty.compute_penalty_fraction(
		residual_weight_ratio, resolved.max_weight_capacity
	)
	var lift: float = SuctionPenalty.lift_speed_multiplier(
		residual_weight_ratio, resolved.max_weight_capacity
	)
	assert_lte(penalty, 0.09 + 1e-6, "Penalty must be <= 9% when ratio <= 0.10")
	assert_gte(lift, 0.91 - 1e-6, "Lift speed multiplier must be >= 91% when ratio <= 0.10")


func test_us512_beam_width_factor_and_effective_bottom_width_45pct_cap() -> void:
	assert_almost_eq(MothershipUpgradeEffects.beam_width_factor(-3), 1.0, 1e-6)
	assert_almost_eq(MothershipUpgradeEffects.beam_width_factor(0), 1.0, 1e-6)
	assert_almost_eq(MothershipUpgradeEffects.beam_width_factor(1), 1.5, 1e-6)
	assert_almost_eq(MothershipUpgradeEffects.beam_width_factor(2), 2.25, 1e-6)
	assert_almost_eq(MothershipUpgradeEffects.beam_width_factor(3), 3.375, 1e-6)
	assert_almost_eq(MothershipUpgradeEffects.beam_width_factor(4), 5.0625, 1e-6)
	assert_almost_eq(MothershipUpgradeEffects.beam_width_factor(99), 5.0625, 1e-6)

	var top: float = 88.0
	assert_almost_eq(
		MothershipUpgradeEffects.compute_effective_beam_bottom_width(top, 0, 1920.0),
		top,
		1e-6,
		"Level 1 must be a vertical tube where bottom == top"
	)
	assert_almost_eq(
		MothershipUpgradeEffects.compute_effective_beam_bottom_width(top, 4, 1920.0), 445.5, 1e-4
	)
	assert_almost_eq(
		MothershipUpgradeEffects.compute_effective_beam_bottom_width(top, 4, 400.0, 0.45),
		180.0,
		1e-6,
		"Bottom width must clamp strictly to 45% of visible world width"
	)
	assert_almost_eq(
		MothershipUpgradeEffects.compute_effective_beam_bottom_width(-10.0, 2, 1920.0), 0.0, 1e-6
	)
	assert_almost_eq(
		MothershipUpgradeEffects.compute_effective_beam_bottom_width(NAN, 2, 1920.0), 0.0, 1e-6
	)
	assert_almost_eq(
		MothershipUpgradeEffects.compute_effective_beam_bottom_width(top, 2, 0.0), top * 2.25, 1e-4
	)

	var base: IncursionAbductionParams = _make_base_params()
	var resolved: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(
		base, 0, 0, 1.0, 1.0, 1.0, 1.0, 3
	)
	assert_eq(resolved.beam_width_level, 3)
	assert_almost_eq(resolved.beam_width_factor, 3.375, 1e-6)


func test_us512_compute_effective_beam_depth_scales_and_clamps_to_z_span() -> void:
	var top_depth: float = 72.0
	var z_span: float = 400.0
	assert_almost_eq(
		MothershipUpgradeEffects.compute_effective_beam_depth(top_depth, 0, z_span), 72.0, 1e-4
	)
	assert_almost_eq(
		MothershipUpgradeEffects.compute_effective_beam_depth(top_depth, 1, z_span), 108.0, 1e-4
	)
	assert_almost_eq(
		MothershipUpgradeEffects.compute_effective_beam_depth(top_depth, 2, z_span), 162.0, 1e-4
	)
	assert_almost_eq(
		MothershipUpgradeEffects.compute_effective_beam_depth(top_depth, 3, z_span), 243.0, 1e-4
	)
	assert_almost_eq(
		MothershipUpgradeEffects.compute_effective_beam_depth(top_depth, 4, z_span), 364.5, 1e-4
	)
	# Scaled UFO (1.35x) at Level 5: 72 * 1.35 * 5.0625 = 492.075 -> clamped strictly to 400.0
	assert_almost_eq(
		MothershipUpgradeEffects.compute_effective_beam_depth(top_depth * 1.35, 4, z_span),
		400.0,
		1e-4,
		"Effective depth must clamp strictly to 100% of playable Z band"
	)
	assert_almost_eq(
		MothershipUpgradeEffects.compute_effective_beam_depth(-5.0, 2, z_span), 0.0, 1e-6
	)
	assert_almost_eq(
		MothershipUpgradeEffects.compute_effective_beam_depth(top_depth, 2, 0.0), 162.0, 1e-4
	)


func test_us512_beam_max_simultaneous_targets_curve_and_clamping() -> void:
	var table: Array[int] = MothershipUpgradeEffects.BEAM_MAX_SIMULTANEOUS_TARGETS_BY_LEVEL
	assert_eq(table.size(), 5)
	assert_eq(MothershipUpgradeEffects.beam_max_simultaneous_targets(-5), table[0])
	for lvl: int in range(table.size()):
		assert_eq(MothershipUpgradeEffects.beam_max_simultaneous_targets(lvl), table[lvl])
	assert_eq(MothershipUpgradeEffects.beam_max_simultaneous_targets(99), table[table.size() - 1])

	var resolved: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(
		_make_base_params(), 0, 0, 1.0, 1.0, 1.0, 1.0, 2
	)
	assert_eq(resolved.max_simultaneous_targets, table[2])
