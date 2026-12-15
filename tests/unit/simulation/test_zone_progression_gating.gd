extends GutTest


func test_zone1_definition_loads_organic_and_inorganic_tables() -> void:
	var zone_path: String = "res://src/data/zones/zone_1_micro_garden.tres"
	assert_true(ResourceLoader.exists(zone_path), "Zone 1 definition resource must exist")
	if not ResourceLoader.exists(zone_path):
		return

	var zone_def: ZoneDefinition = load(zone_path) as ZoneDefinition
	assert_not_null(zone_def)
	var cfg: ZoneConfig = zone_def.to_config()
	assert_not_null(cfg)
	assert_eq(cfg.zone_id, &"zone_1_micro_garden")
	assert_eq(cfg.required_scale, 1)
	assert_almost_eq(cfg.framing_scale, 1.0, 0.001)
	assert_eq(cfg.parallax_profile_id, &"garden_micro")

	var organic_by_id: Dictionary = {}
	for entry: EntitySpeciesConfig in cfg.organic_configs:
		organic_by_id[entry.species_id] = entry

	assert_true(organic_by_id.has(&"ant_standard"))
	assert_true(organic_by_id.has(&"beetle_garden"))
	assert_true(organic_by_id.has(&"worm_garden"))

	if (
		organic_by_id.has(&"ant_standard")
		and organic_by_id.has(&"beetle_garden")
		and organic_by_id.has(&"worm_garden")
	):
		var ant: EntitySpeciesConfig = organic_by_id[&"ant_standard"]
		var beetle: EntitySpeciesConfig = organic_by_id[&"beetle_garden"]
		var worm: EntitySpeciesConfig = organic_by_id[&"worm_garden"]
		assert_lt(ant.resistance_factor, beetle.resistance_factor)
		assert_lt(beetle.resistance_factor, worm.resistance_factor)
		assert_true(worm.emerges_from_terrain)

	var threat_by_id: Dictionary = {}
	for entry: EntitySpeciesConfig in cfg.threat_configs:
		threat_by_id[entry.species_id] = entry
	assert_true(threat_by_id.has(&"cat_garden"))
	if threat_by_id.has(&"cat_garden"):
		var cat: EntitySpeciesConfig = threat_by_id[&"cat_garden"]
		assert_true(cat.is_hostile_threat)
		assert_eq(cat.threat_kind, EntitySpeciesConfig.ThreatKind.LEAPER)
		assert_eq(cat.reclassify_at_scale, 2)
		assert_almost_eq(cat.attack_damage_percent, 25.0, 0.001)

	assert_not_null(cfg.inorganic_catalog)
	var scrap_ids: Array[StringName] = []
	for entry: EntitySpeciesDefinition in cfg.inorganic_catalog.entries:
		scrap_ids.append(entry.species_id)
	assert_has(scrap_ids, &"screw_bolt")
	assert_has(scrap_ids, &"scrap_pebble")
	assert_has(scrap_ids, &"rusty_nut")
	assert_has(scrap_ids, &"crushed_can")


func test_pure_streak_resets_on_scrap_capture() -> void:
	var ctrl: AbductionLoopController = AbductionLoopController.new()
	var beam: TractorBeamState = TractorBeamState.new()
	beam.phase = TractorBeamState.BeamPhase.ACTIVE
	beam.phase_progress = 1.0
	beam.hatch_world_origin = Vector2(200.0, 100.0)
	beam.ground_contact_point = Vector2(200.0, 500.0)
	beam.beam_axis_ground_intersect = Vector2(200.0, 500.0)

	var organic_cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	organic_cfg.species_id = &"ant_standard"
	organic_cfg.is_organic = true
	organic_cfg.kind = EntitySpeciesConfig.EntityKind.ORGANIC
	organic_cfg.base_biomass = BigNumber.from_non_negative(5.0)
	var ant: TerrainEntityState = TerrainEntityState.new()
	ant.reset(&"ant_1", organic_cfg, Vector2(200.0, 105.0), 500.0)
	ctrl.register_entity(ant)

	for _i: int in range(30):
		ctrl.step(1.0 / 60.0, beam.hatch_world_origin, beam, false)
	assert_gt(ctrl.manual_streak, 0)

	var scrap_cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	scrap_cfg.species_id = &"scrap_pebble"
	scrap_cfg.is_organic = false
	scrap_cfg.kind = EntitySpeciesConfig.EntityKind.INORGANIC
	scrap_cfg.scrap_base = BigNumber.from_non_negative(8.0)
	scrap_cfg.effective_mass = BigNumber.from_non_negative(0.5)
	scrap_cfg.weight_ratio = 0.5
	var pebble: TerrainEntityState = TerrainEntityState.new()
	pebble.reset(&"pebble_1", scrap_cfg, Vector2(200.0, 105.0), 500.0)
	ctrl.register_entity(pebble)

	for _i: int in range(60):
		ctrl.step(1.0 / 60.0, beam.hatch_world_origin, beam, false)
	assert_eq(ctrl.manual_streak, 0)


func test_realtime_scale2_evaluation_at_400_scrap() -> void:
	var session: IncursionSession = IncursionSession.new()
	session.configure_scale_progression(1, BigNumber.zero())
	assert_eq(session.current_scale_level, 1)

	session.add_pending_loot(BigNumber.zero(), BigNumber.from_non_negative(399.0))
	assert_eq(session.current_scale_level, 1)

	session.add_pending_loot(BigNumber.zero(), BigNumber.from_non_negative(1.0))
	assert_eq(session.current_scale_level, 2)
