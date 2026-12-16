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
	assert_almost_eq(config.get_suction_capacity_mult(2), 2.0, 1e-6)
	assert_almost_eq(config.get_suction_capacity_mult(4), 10.0, 1e-6)
	assert_almost_eq(config.get_framing_scale(1), 1.0, 1e-6)
	assert_almost_eq(config.get_framing_scale(3), 1.6, 1e-6)
	assert_almost_eq(config.get_framing_scale(4), 2.1, 1e-6)
	# Out-of-range scale levels clamp to the nearest valid tier
	assert_almost_eq(config.get_ufo_visual_scale(0), 1.0, 1e-6)
	assert_almost_eq(config.get_framing_scale(99), 2.1, 1e-6)
