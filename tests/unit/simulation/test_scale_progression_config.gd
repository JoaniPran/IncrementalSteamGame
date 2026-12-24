extends GutTest

const ScaleProgressionConfig := preload("res://src/core/simulation/scale_progression_config.gd")


func test_default_thresholds_match_spec() -> void:
	var config: ScaleProgressionConfig = ScaleProgressionConfig.new()
	assert_true(config.get_threshold(1).eq(BigNumber.zero()), "Scale 1 threshold should be 0")
	assert_true(
		config.get_threshold(2).eq(BigNumber.try_parse(4.0, 2)),
		"Scale 2 threshold should be 400 M.I."
	)
	assert_true(
		config.get_threshold(3).eq(BigNumber.try_parse(4.0, 3)),
		"Scale 3 threshold should be 4000 M.I."
	)
	assert_true(
		config.get_threshold(4).eq(BigNumber.try_parse(4.0, 4)),
		"Scale 4 threshold should be 40000 M.I."
	)


func test_chassis_scale_gating_respects_max_unlocked_scale() -> void:
	var config: ScaleProgressionConfig = ScaleProgressionConfig.new()
	var huge_scrap: BigNumber = BigNumber.try_parse(5.0, 4)
	# With max_unlocked_scale = 2, even 50,000 M.I. only resolves to scale 2
	assert_eq(
		config.resolve_target_scale(1, huge_scrap, 2),
		2,
		"Should clamp to Chassis max_unlocked_scale"
	)
	# With max_unlocked_scale = 4, 50,000 M.I. resolves to scale 4
	assert_eq(
		config.resolve_target_scale(1, huge_scrap, 4), 4, "Should resolve to scale 4 when unlocked"
	)


func test_multi_scale_target_resolution() -> void:
	var config: ScaleProgressionConfig = ScaleProgressionConfig.new()
	assert_eq(config.resolve_target_scale(1, BigNumber.try_parse(3.99, 2), 4), 1)
	assert_eq(config.resolve_target_scale(1, BigNumber.try_parse(4.0, 2), 4), 2)
	assert_eq(config.resolve_target_scale(1, BigNumber.try_parse(4.0, 3), 4), 3)
	assert_eq(config.resolve_target_scale(1, BigNumber.try_parse(4.0, 4), 4), 4)
	# Never regresses below current_scale
	assert_eq(config.resolve_target_scale(3, BigNumber.try_parse(1.0, 2), 4), 3)


func test_visual_and_gameplay_multipliers_follow_scale() -> void:
	var config: ScaleProgressionConfig = ScaleProgressionConfig.new()
	assert_almost_eq(config.get_ufo_visual_scale(1), 1.0, 1e-6)
	assert_almost_eq(config.get_ufo_visual_scale(2), 1.35, 1e-6)
	assert_almost_eq(config.get_ufo_visual_scale(4), 2.5, 1e-6)
	assert_almost_eq(config.get_beam_width_mult(1), 1.0, 1e-6)
	assert_almost_eq(config.get_beam_width_mult(3), 1.75, 1e-6)
	assert_almost_eq(config.get_beam_width_mult(4), 2.35, 1e-6)
	assert_almost_eq(config.get_suction_capacity_mult(1), 1.0, 1e-6)
	assert_almost_eq(config.get_suction_capacity_mult(2), 12.0, 1e-6)
	assert_almost_eq(config.get_suction_capacity_mult(4), 64.0, 1e-6)
	assert_almost_eq(config.get_framing_scale(1), 1.0, 1e-6)
	assert_almost_eq(config.get_framing_scale(3), 1.6, 1e-6)
	assert_almost_eq(config.get_framing_scale(4), 2.1, 1e-6)
	# Out-of-range scale levels clamp to the nearest valid tier
	assert_almost_eq(config.get_ufo_visual_scale(0), 1.0, 1e-6)
	assert_almost_eq(config.get_framing_scale(99), 2.1, 1e-6)


func test_drone_scale_mult_defaults_and_clamping() -> void:
	var config: ScaleProgressionConfig = ScaleProgressionConfig.new()
	assert_almost_eq(config.get_drone_scale_mult(1), 1.0, 1e-6)
	assert_almost_eq(config.get_drone_scale_mult(2), 1.5, 1e-6)
	assert_almost_eq(config.get_drone_scale_mult(3), 2.25, 1e-6)
	assert_almost_eq(config.get_drone_scale_mult(4), 3.5, 1e-6)
	assert_almost_eq(config.get_drone_scale_mult(0), 1.0, 1e-6)
	assert_almost_eq(config.get_drone_scale_mult(99), 3.5, 1e-6)


func test_strict_monotonicity_across_scales_1_to_4() -> void:
	var config: ScaleProgressionConfig = ScaleProgressionConfig.new()
	for s: int in range(ScaleProgressionConfig.MIN_SCALE, ScaleProgressionConfig.MAX_SCALE):
		assert_true(
			config.get_threshold(s + 1).gt(config.get_threshold(s)),
			"Thresholds must be strictly increasing"
		)
		assert_gt(
			config.get_framing_scale(s + 1),
			config.get_framing_scale(s),
			"framing_scale must be strictly increasing"
		)
		assert_gt(
			config.get_ufo_visual_scale(s + 1),
			config.get_ufo_visual_scale(s),
			"ufo_visual_scale must be strictly increasing"
		)
		assert_gt(
			config.get_beam_width_mult(s + 1),
			config.get_beam_width_mult(s),
			"beam_width_mult must be strictly increasing"
		)
		assert_gt(
			config.get_suction_capacity_mult(s + 1),
			config.get_suction_capacity_mult(s),
			"suction_capacity_mult must be strictly increasing"
		)
		assert_gt(
			config.get_drone_scale_mult(s + 1),
			config.get_drone_scale_mult(s),
			"drone_scale_mult must be strictly increasing"
		)


func test_is_valid_accepts_default_and_rejects_corrupted_configs() -> void:
	var valid_cfg: ScaleProgressionConfig = ScaleProgressionConfig.new()
	assert_true(valid_cfg.is_valid(), "Default config must be valid")

	var non_monotonic: ScaleProgressionConfig = ScaleProgressionConfig.new()
	non_monotonic.framing_scale[3] = non_monotonic.framing_scale[2]
	assert_false(non_monotonic.is_valid(), "Equal adjacent framing_scale must fail validation")

	var missing_key: ScaleProgressionConfig = ScaleProgressionConfig.new()
	missing_key.drone_scale_mult.erase(4)
	assert_false(missing_key.is_valid(), "Missing scale 4 drone_scale_mult must fail validation")

	var nan_cfg: ScaleProgressionConfig = ScaleProgressionConfig.new()
	nan_cfg.beam_width_mult[2] = NAN
	assert_false(nan_cfg.is_valid(), "NaN multiplier must fail validation")

	var inf_cfg: ScaleProgressionConfig = ScaleProgressionConfig.new()
	inf_cfg.ufo_visual_scale[4] = INF
	assert_false(inf_cfg.is_valid(), "INF multiplier must fail validation")

	var neg_cfg: ScaleProgressionConfig = ScaleProgressionConfig.new()
	neg_cfg.suction_capacity_mult[1] = -1.0
	assert_false(neg_cfg.is_valid(), "Negative multiplier must fail validation")


func test_getters_sanitize_nan_inf_and_negative_values() -> void:
	var config: ScaleProgressionConfig = ScaleProgressionConfig.new()
	config.framing_scale[2] = NAN
	config.ufo_visual_scale[2] = INF
	config.beam_width_mult[2] = -INF
	config.suction_capacity_mult[2] = -3.0
	config.drone_scale_mult[2] = 0.0

	assert_almost_eq(config.get_framing_scale(2), 1.0, 1e-6)
	assert_almost_eq(config.get_ufo_visual_scale(2), 1.0, 1e-6)
	assert_almost_eq(config.get_beam_width_mult(2), 1.0, 1e-6)
	assert_almost_eq(config.get_suction_capacity_mult(2), 1.0, 1e-6)
	assert_almost_eq(config.get_drone_scale_mult(2), 1.0, 1e-6)


func test_suction_capacity_mult_guarantees_residual_ratio_le_0_10_for_sc003() -> void:
	var config: ScaleProgressionConfig = ScaleProgressionConfig.new()
	var base_max_weight_capacity: float = 1.0
	var heaviest_scale_1_residuals: Array[float] = [1.1, 0.85]  # crushed_can, cat

	for scale_level: int in range(2, ScaleProgressionConfig.MAX_SCALE + 1):
		var effective_cap: float = (
			base_max_weight_capacity * config.get_suction_capacity_mult(scale_level)
		)
		for weight_ratio: float in heaviest_scale_1_residuals:
			var ratio: float = weight_ratio / effective_cap
			assert_lte(
				ratio,
				0.10 + 1e-6,
				(
					"Scale %d suction_capacity_mult must keep residual ratio <= 0.10 for weight %.2f"
					% [scale_level, weight_ratio]
				)
			)
			assert_false(
				SuctionPenalty.is_overloaded(weight_ratio, effective_cap),
				"Residual prey must never be overloaded at Scale %d" % scale_level
			)
			assert_lte(
				SuctionPenalty.compute_penalty_fraction(weight_ratio, effective_cap),
				0.09 + 1e-6,
				"SC-003: residual suction penalty must be <= 9%% at Scale %d" % scale_level
			)
			assert_gte(
				SuctionPenalty.lift_speed_multiplier(weight_ratio, effective_cap),
				0.91 - 1e-6,
				"SC-003: residual lift speed must be >= 91%% at Scale %d" % scale_level
			)
