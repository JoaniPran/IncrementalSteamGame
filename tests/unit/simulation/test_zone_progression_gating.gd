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


func test_zone2_definition_loads_organic_passive_cat_threat_and_scrap_tables() -> void:
	var zone_path: String = "res://src/data/zones/zone_2_farm.tres"
	assert_true(ResourceLoader.exists(zone_path), "Zone 2 definition resource must exist")
	if not ResourceLoader.exists(zone_path):
		return

	var zone_def: ZoneDefinition = load(zone_path) as ZoneDefinition
	assert_not_null(zone_def)
	var cfg: ZoneConfig = zone_def.to_config()
	assert_not_null(cfg)
	assert_eq(cfg.zone_id, &"zone_2_farm")
	assert_eq(cfg.required_scale, 2)
	assert_gt(cfg.framing_scale, 1.0)
	assert_eq(cfg.parallax_profile_id, &"farm_small")

	var organic_by_id: Dictionary = {}
	for entry: EntitySpeciesConfig in cfg.organic_configs:
		organic_by_id[entry.species_id] = entry

	assert_true(organic_by_id.has(&"chicken_farm"))
	assert_true(organic_by_id.has(&"sheep_farm"))
	assert_true(organic_by_id.has(&"cow_large"))
	assert_true(organic_by_id.has(&"cat_passive"))

	if (
		organic_by_id.has(&"chicken_farm")
		and organic_by_id.has(&"sheep_farm")
		and organic_by_id.has(&"cow_large")
		and organic_by_id.has(&"cat_passive")
	):
		var chicken: EntitySpeciesConfig = organic_by_id[&"chicken_farm"]
		var sheep: EntitySpeciesConfig = organic_by_id[&"sheep_farm"]
		var cow: EntitySpeciesConfig = organic_by_id[&"cow_large"]
		var cat_passive: EntitySpeciesConfig = organic_by_id[&"cat_passive"]
		assert_lt(chicken.resistance_factor, sheep.resistance_factor)
		assert_eq(cow.lift_vocal_id, &"cow_moo")
		assert_false(cat_passive.is_hostile_threat)
		assert_eq(cat_passive.reclassify_at_scale, 2)

	var threat_by_id: Dictionary = {}
	for entry: EntitySpeciesConfig in cfg.threat_configs:
		threat_by_id[entry.species_id] = entry
	assert_true(threat_by_id.has(&"farmer_shotgun"))
	if threat_by_id.has(&"farmer_shotgun"):
		var farmer: EntitySpeciesConfig = threat_by_id[&"farmer_shotgun"]
		assert_true(farmer.is_hostile_threat)
		assert_eq(farmer.threat_kind, EntitySpeciesConfig.ThreatKind.RANGED_BURST)
		assert_eq(farmer.reclassify_at_scale, 3)
		assert_almost_eq(farmer.attack_damage_percent, 15.0, 0.001)

	assert_not_null(cfg.inorganic_catalog)
	var scrap_ids: Array[StringName] = []
	for entry: EntitySpeciesDefinition in cfg.inorganic_catalog.entries:
		scrap_ids.append(entry.species_id)
	assert_has(scrap_ids, &"field_shovel")
	assert_has(scrap_ids, &"metal_bucket")
	assert_has(scrap_ids, &"old_bicycle")


func test_zone2_bicycle_overload_bounce_when_weight_ratio_exceeds_one() -> void:
	var ctrl: AbductionLoopController = AbductionLoopController.new()
	var beam: TractorBeamState = TractorBeamState.new()
	beam.phase = TractorBeamState.BeamPhase.ACTIVE
	beam.phase_progress = 1.0
	beam.hatch_world_origin = Vector2(200.0, 100.0)
	beam.ground_contact_point = Vector2(200.0, 500.0)
	beam.beam_axis_ground_intersect = Vector2(200.0, 500.0)

	var bike_cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	bike_cfg.species_id = &"old_bicycle"
	bike_cfg.is_organic = false
	bike_cfg.kind = EntitySpeciesConfig.EntityKind.INORGANIC
	bike_cfg.scrap_base = BigNumber.from_non_negative(110.0)
	bike_cfg.effective_mass = BigNumber.from_non_negative(4.5)
	bike_cfg.weight_ratio = 4.5
	var bike: TerrainEntityState = TerrainEntityState.new()
	bike.reset(&"bike_1", bike_cfg, Vector2(200.0, 500.0), 500.0)
	ctrl.register_entity(bike)

	var saw_overload: bool = false
	for _i: int in range(45):
		var frame_events: AbductionFrameEvents = ctrl.step(
			1.0 / 60.0, beam.hatch_world_origin, beam, false
		)
		if bike.is_overloaded or frame_events.beam_overloaded:
			saw_overload = true
			break

	assert_true(saw_overload, "Old Bicycle with weight_ratio > 1.0 must trigger overload bounce")
	assert_ne(bike.cycle_state, TerrainEntityState.CycleState.PROCESSED)


func test_bignumber_formatting_supports_k_m_b_t_magnitudes() -> void:
	assert_eq(BigNumber.from_non_negative(1500.0).format_display(), "1500")
	assert_eq(BigNumber.from_non_negative(2500000.0).format_display(), "2.50e6")
	assert_eq(BigNumber.from_non_negative(3500000000.0).format_display(), "3.50e9")
	assert_eq(BigNumber.from_non_negative(4500000000000.0).format_display(), "4.50e12")


func test_game_state_zone_unlock_and_selection_helpers() -> void:
	var state: GameState = GameState.create_new_game()
	assert_true(state.is_zone_unlocked(GameState.ZONE_1_MICRO_GARDEN))
	assert_false(state.is_zone_unlocked(GameState.ZONE_2_FARM))
	assert_false(state.is_zone_unlocked(&"unknown_zone"))
	assert_eq(state.get_highest_unlocked_zone(), GameState.ZONE_1_MICRO_GARDEN)
	assert_false(state.select_zone(GameState.ZONE_2_FARM))
	assert_eq(state.active_zone, GameState.ZONE_1_MICRO_GARDEN)

	state.scale_level = 2
	assert_true(state.is_zone_unlocked(GameState.ZONE_2_FARM))
	assert_eq(state.get_highest_unlocked_zone(), GameState.ZONE_2_FARM)
	assert_true(state.select_zone(GameState.ZONE_2_FARM))
	assert_eq(state.active_zone, GameState.ZONE_2_FARM)
	assert_true(state.select_zone(GameState.ZONE_1_MICRO_GARDEN))
	assert_eq(state.active_zone, GameState.ZONE_1_MICRO_GARDEN)


func test_premature_zone2_deployment_rejected_below_scale_2() -> void:
	var game_session_script: GDScript = load("res://src/services/game_session.gd") as GDScript
	var game_session: Node = game_session_script.new()
	game_session._game_state = GameState.create_new_game()
	game_session._game_state.scale_level = 1
	game_session._game_state.active_zone = GameState.ZONE_2_FARM

	assert_false(
		game_session.start_incursion(),
		"start_incursion() must reject Zone 2 deployment when scale_level < 2"
	)
	assert_null(game_session.get_active_incursion())

	game_session._game_state.scale_level = 2
	assert_true(game_session.select_incursion_zone(GameState.ZONE_2_FARM))
	assert_true(
		game_session.start_incursion(),
		"start_incursion() must allow Zone 2 deployment when scale_level >= 2"
	)
	assert_not_null(game_session.get_active_incursion())
	if game_session.get_active_incursion() != null:
		assert_eq(game_session.get_active_incursion().zone_id, GameState.ZONE_2_FARM)
	game_session.free()
