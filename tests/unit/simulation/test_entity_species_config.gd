extends GutTest


func test_optional_threat_and_biome_fields_defaults_and_sanitize() -> void:
	var config: EntitySpeciesConfig = EntitySpeciesConfig.new()
	assert_false(config.emerges_from_terrain)
	assert_eq(config.lift_vocal_id, &"")
	assert_false(config.is_hostile_threat)
	assert_eq(config.threat_kind, EntitySpeciesConfig.ThreatKind.NONE)
	assert_eq(config.reclassify_at_scale, 0)
	assert_almost_eq(config.attack_damage_percent, 0.0, 0.0001)

	config.reclassify_at_scale = -3
	config.attack_damage_percent = 150.0
	config.sanitize()
	assert_eq(config.reclassify_at_scale, 0)
	assert_almost_eq(config.attack_damage_percent, 100.0, 0.0001)

	config.attack_damage_percent = NAN
	config.sanitize()
	assert_almost_eq(config.attack_damage_percent, 0.0, 0.0001)


func test_definition_to_config_copies_optional_fields() -> void:
	var def: EntitySpeciesDefinition = EntitySpeciesDefinition.new()
	def.species_id = &"cat_garden"
	def.emerges_from_terrain = true
	def.lift_vocal_id = &"cow_moo"
	def.is_hostile_threat = true
	def.threat_kind = EntitySpeciesDefinition.ThreatKind.LEAPER
	def.reclassify_at_scale = 2
	def.attack_damage_percent = 25.0

	var config: EntitySpeciesConfig = def.to_config() as EntitySpeciesConfig
	assert_not_null(config)
	assert_true(config.emerges_from_terrain)
	assert_eq(config.lift_vocal_id, &"cow_moo")
	assert_true(config.is_hostile_threat)
	assert_eq(config.threat_kind, EntitySpeciesConfig.ThreatKind.LEAPER)
	assert_eq(config.reclassify_at_scale, 2)
	assert_almost_eq(config.attack_damage_percent, 25.0, 0.0001)
