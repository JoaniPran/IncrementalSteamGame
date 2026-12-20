extends GutTest


func test_to_config_converts_fields_and_entries() -> void:
	var def: ZoneDefinition = ZoneDefinition.new()
	def.zone_id = &"zone_2_farm"
	def.display_name = "Farm (Small)"
	def.required_scale = 2
	def.framing_scale = 1.5
	def.parallax_profile_id = &"farm_small"

	var chicken: EntitySpeciesDefinition = EntitySpeciesDefinition.new()
	chicken.species_id = &"chicken"
	chicken.base_biomass = 25.0
	def.organic_entries = [chicken]

	var farmer: EntitySpeciesDefinition = EntitySpeciesDefinition.new()
	farmer.species_id = &"farmer_shotgun"
	def.threat_entries = [farmer]

	var catalog: InorganicZoneCatalog = InorganicZoneCatalog.new()
	catalog.zone_id = &"zone_2_farm"
	def.inorganic_catalog = catalog

	var config: ZoneConfig = def.to_config()
	assert_not_null(config)
	assert_eq(config.zone_id, &"zone_2_farm")
	assert_eq(config.display_name, "Farm (Small)")
	assert_eq(config.required_scale, 2)
	assert_almost_eq(config.framing_scale, 1.5, 0.0001)
	assert_eq(config.parallax_profile_id, &"farm_small")
	assert_eq(config.organic_configs.size(), 1)
	assert_eq(config.organic_configs[0].species_id, &"chicken")
	assert_eq(config.threat_configs.size(), 1)
	assert_eq(config.threat_configs[0].species_id, &"farmer_shotgun")
	assert_eq(config.inorganic_catalog, catalog)


func test_to_config_enforces_data_model_constraints() -> void:
	var def: ZoneDefinition = ZoneDefinition.new()
	def.zone_id = &""
	def.display_name = "   "
	def.required_scale = 0
	def.framing_scale = 0.0
	def.parallax_profile_id = &""
	def.organic_entries = [null]
	def.threat_entries = [null]
	def.inorganic_catalog = null

	var config: ZoneConfig = def.to_config()
	assert_not_null(config)
	assert_eq(config.zone_id, ZoneConfig.DEFAULT_ZONE_ID)
	assert_eq(config.display_name, ZoneConfig.DEFAULT_DISPLAY_NAME)
	assert_eq(config.required_scale, ZoneConfig.MIN_REQUIRED_SCALE)
	assert_almost_eq(config.framing_scale, ZoneConfig.DEFAULT_FRAMING_SCALE, 0.0001)
	assert_eq(config.parallax_profile_id, ZoneConfig.DEFAULT_PARALLAX_PROFILE_ID)
	assert_eq(config.organic_configs.size(), 0)
	assert_eq(config.threat_configs.size(), 0)
	assert_null(config.inorganic_catalog)


func test_zone_tres_visual_backdrops_are_configured_data_driven() -> void:
	var garden: ZoneDefinition = load("res://src/data/zones/zone_1_micro_garden.tres")
	var farm: ZoneDefinition = load("res://src/data/zones/zone_2_farm.tres")
	assert_not_null(garden)
	assert_not_null(farm)
	if garden == null or farm == null:
		return

	assert_null(garden.backdrop_scene, "Garden uses .tres textures when backdrop_scene is null")
	assert_not_null(garden.far_texture)
	assert_not_null(garden.mid_texture)
	assert_not_null(garden.ground_texture)
	assert_not_null(garden.horizon_texture)
	assert_eq(garden.sky_modulate, Color.WHITE)

	assert_null(farm.backdrop_scene, "Farm uses .tres textures when backdrop_scene is null")
	assert_not_null(farm.far_texture)
	assert_not_null(farm.mid_texture)
	assert_not_null(farm.ground_texture)
	assert_not_null(farm.horizon_texture)
	assert_ne(farm.sky_modulate, Color.WHITE)
