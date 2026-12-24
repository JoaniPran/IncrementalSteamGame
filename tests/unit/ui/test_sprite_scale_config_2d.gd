extends GutTest


func test_cat_visual_size_is_at_least_twice_ant() -> void:
	var ant_res: Resource = ResourceLoader.load("res://src/data/entities/ant_standard.tres")
	var cat_garden_res: Resource = ResourceLoader.load("res://src/data/entities/cat_garden.tres")
	var cat_passive_res: Resource = ResourceLoader.load("res://src/data/entities/cat_passive.tres")
	var ant: EntitySpeciesDefinition = ant_res as EntitySpeciesDefinition
	var cat_garden: EntitySpeciesDefinition = cat_garden_res as EntitySpeciesDefinition
	var cat_passive: EntitySpeciesDefinition = cat_passive_res as EntitySpeciesDefinition
	assert_not_null(ant)
	assert_not_null(cat_garden)
	assert_not_null(cat_passive)
	if ant == null or cat_garden == null or cat_passive == null:
		return
	assert_gte(cat_garden.visual_size.x, ant.visual_size.x * 2.0)
	assert_gte(cat_garden.visual_size.y, ant.visual_size.y * 2.0)
	assert_gte(cat_passive.visual_size.x, ant.visual_size.x * 2.0)
	assert_gte(cat_passive.visual_size.y, ant.visual_size.y * 2.0)
	assert_gte(
		SpriteScaleConfig2D.minimum_cat_base_scale(),
		SpriteScaleConfig2D.ANT_BASE_SCALE * 2.0
	)


func test_zone_reduction_pct_scales_down_per_tier() -> void:
	var cfg: SpriteScaleConfig2D = SpriteScaleConfig2D.new(Vector2(0.25, 0.25), 20.0)
	assert_almost_eq(cfg.tier_scale_factor(1), 1.0, 1e-6)
	assert_almost_eq(cfg.tier_scale_factor(2), 0.8, 1e-6)
	assert_almost_eq(cfg.tier_scale_factor(3), 0.6, 1e-6)
	assert_almost_eq(cfg.compose_scale(3).x, 0.15, 1e-6)
	assert_almost_eq(cfg.compose_scale(3).y, 0.15, 1e-6)
	assert_almost_eq(cfg.tier_scale_factor(20), SpriteScaleConfig2D.MIN_TIER_SCALE_FACTOR, 1e-6)


func test_flip_and_pulse_compose_without_overwriting_each_other_or_base() -> void:
	var cfg: SpriteScaleConfig2D = SpriteScaleConfig2D.new(Vector2(0.25, 0.25), 0.0)
	cfg.set_flip_from_facing(-1.0)
	cfg.set_pulse_warming_scale(1.2)
	var composed: Vector2 = cfg.compose_scale(1)
	assert_almost_eq(composed.x, -0.3, 1e-6)
	assert_almost_eq(composed.y, 0.3, 1e-6)
	assert_eq(cfg.base_scale, Vector2(0.25, 0.25), "compose must not mutate base_scale")

	cfg.set_flip_from_facing(1.0)
	cfg.set_pulse_warming_scale(1.1)
	composed = cfg.compose_scale(1)
	assert_almost_eq(composed.x, 0.275, 1e-6)
	assert_almost_eq(composed.y, 0.275, 1e-6)

	cfg.set_flip_from_facing(-1.0)
	cfg.set_pulse_warming_scale(1.0)
	composed = cfg.compose_scale(1)
	assert_almost_eq(composed.x, -0.25, 1e-6)
	assert_almost_eq(composed.y, 0.25, 1e-6)
