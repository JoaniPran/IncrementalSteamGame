extends GutTest

const GameSessionScript = preload("res://src/services/game_session.gd")

var _harness: CycleHarness = null
var _session: GameSessionScript = null


func before_each() -> void:
	_harness = CycleHarness.new()
	_session = _harness.attach(self)


func after_each() -> void:
	_harness.cleanup()
	_harness = null
	_session = null


func _read_save() -> String:
	var save_path: String = _harness.get_save_sandbox().get_dir().path_join(
		SaveStore.SAVE_FILE_NAME
	)
	return FileAccess.get_file_as_string(save_path)


func _make_reloaded_session() -> GameSessionScript:
	var reloaded: GameSessionScript = GameSessionScript.new()
	reloaded.configure_dependencies(_harness.get_settings_store(), _harness.get_clock())
	reloaded.configure_save_store(_harness.get_save_sandbox().make_store())
	add_child(reloaded)
	reloaded.set_process(false)
	return reloaded


func _make_organic_config() -> EntitySpeciesConfig:
	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.species_id = &"micro_organic_metabolism"
	cfg.species_category = EntitySpeciesConfig.SpeciesCategory.INSECT_RODENT
	cfg.is_organic = true
	cfg.base_biomass = BigNumber.try_parse(1.0, -9)
	cfg.size_multiplier = 2.0
	cfg.weight_ratio = 0.25
	cfg.resistance_factor = 1.0
	return cfg


func _make_inorganic_config() -> EntitySpeciesConfig:
	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.species_id = &"scrap_metabolism"
	cfg.species_category = EntitySpeciesConfig.SpeciesCategory.INORGANIC_SCRAP
	cfg.is_organic = false
	cfg.base_biomass = BigNumber.from_non_negative(50.0)
	cfg.size_multiplier = 1.0
	cfg.weight_ratio = 0.5
	cfg.resistance_factor = 1.0
	return cfg


func _make_abducting_entity(
	incursion: IncursionSession, entity_id: StringName, cfg: EntitySpeciesConfig
) -> TerrainEntityState:
	var entity: TerrainEntityState = TerrainEntityState.new()
	entity.reset(
		entity_id,
		cfg,
		incursion.ufo_spawn_anchor,
		incursion.airspace_bounds.ground_y,
		96.0,
		1824.0,
		1.0
	)
	entity.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	incursion.abduction_controller.register_entity(entity)
	return entity


func _assert_valid_save(expected_level: int) -> void:
	var save_dir: String = _harness.get_save_sandbox().get_dir()
	var temp_path: String = save_dir.path_join(SaveStore.TEMP_FILE_NAME)
	assert_false(FileAccess.file_exists(temp_path), "save.tmp must not remain after commit")

	var envelope: SaveEnvelope = SaveEnvelope.parse_and_validate(_read_save())
	assert_not_null(envelope, "save.json must be a valid envelope")
	if envelope == null:
		return
	assert_eq(
		envelope.schema_version,
		SaveEnvelope.CURRENT_SCHEMA_VERSION,
		"Persisted envelope must use schema_version = 2"
	)
	var persisted: GameState = envelope.to_game_state()
	assert_not_null(persisted)
	if persisted == null:
		return
	assert_eq(
		persisted.get_upgrade_level(&"metabolism"),
		expected_level,
		'upgrade_levels[&"metabolism"] must be persisted'
	)


func test_full_metabolism_liquidation_purchase_cycle() -> void:
	assert_true(_session.start_new_game(false), "Harness must start a clean cycle")
	var incursion: IncursionSession = _session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		return

	var seed_biomass: BigNumber = BigNumber.try_parse(1.0, 1)
	incursion.add_pending_loot(seed_biomass, null)

	# Drain the 20 s reserve, then finish the 1.5 s retreat to auto-liquidate.
	_harness.advance(400, SimulationEngine.FIXED_TICK_SECONDS)
	assert_true(incursion.is_finished, "Antimatter depletion must finish the round")
	assert_eq(
		incursion.finish_reason,
		IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA,
		"Finish reason must be AGOTAMIENTO_ANTIMATERIA"
	)
	_harness.advance(31, SimulationEngine.FIXED_TICK_SECONDS)
	assert_null(_session.get_active_incursion(), "Retreat completion must liquidate the round")

	var liquidated: GameState = _session.get_game_state()
	assert_not_null(liquidated)
	if liquidated == null:
		return
	assert_true(
		liquidated.biomass.eq(seed_biomass), "Liquidation must credit the pending biomass exactly"
	)
	assert_eq(liquidated.get_upgrade_level(&"metabolism"), 0, "Metabolism must start at level 0")
	_assert_valid_save(0)

	# Purchase metabolism with the exact liquidation balance.
	assert_true(
		_session.purchase_upgrade(&"metabolism"), "Exact-balance metabolism purchase must succeed"
	)
	var after_purchase: GameState = _session.get_game_state()
	assert_eq(
		after_purchase.get_upgrade_level(&"metabolism"),
		1,
		"Purchase must increase the level by one"
	)
	assert_true(after_purchase.biomass.is_zero(), "Biomass must be discounted exactly")
	_assert_valid_save(1)

	# A new incursion must snapshot the resolved ×2 metabolism factor.
	assert_true(_session.start_incursion(), "A new incursion must start after the purchase")
	var second: IncursionSession = _session.get_active_incursion()
	assert_not_null(second)
	if second == null:
		return
	assert_almost_eq(
		second.abduction_controller.params.metabolism_multiplier,
		2.0,
		1e-6,
		"Internal metabolism level 1 must resolve to a ×2 multiplier"
	)

	var organic: TerrainEntityState = _make_abducting_entity(
		second, &"micro_metabolism_01", _make_organic_config()
	)
	var inorganic: TerrainEntityState = _make_abducting_entity(
		second, &"scrap_metabolism_01", _make_inorganic_config()
	)
	var scrap_before: BigNumber = BigNumber.try_parse(3.5, 0)
	second.add_pending_loot(null, scrap_before)
	second.beam_state.require_fresh_press = false

	@warning_ignore("return_value_discarded")
	second.step_frame(0.05, second.ufo_spawn_anchor, Vector2.ZERO, true)

	assert_eq(
		organic.cycle_state,
		TerrainEntityState.CycleState.PROCESSED,
		"Organic prey must be processed at the hatch"
	)
	assert_eq(
		inorganic.cycle_state,
		TerrainEntityState.CycleState.GROUND_PATROL,
		"Inorganic prey must never be captured"
	)
	var expected_reward: BigNumber = BigNumber.from_non_negative(1.0)
	assert_false(second.pending_biomass.is_zero(), "Positive metabolism reward must not truncate")
	assert_true(
		second.pending_biomass.eq(expected_reward),
		"Reward 1e-9 × 2 × 2 must floor deterministically at 1 via rounded_min_one()"
	)
	assert_true(
		second.pending_scrap.eq(scrap_before), "Inorganic capture must leave scrap untouched"
	)

	# Reloading the persisted save must preserve the metabolism level and schema v2.
	var reloaded: GameSessionScript = _make_reloaded_session()
	var reloaded_state: GameState = reloaded.get_game_state()
	assert_not_null(reloaded_state, "Reloaded session must restore the saved state")
	if reloaded_state != null:
		assert_eq(
			reloaded_state.get_upgrade_level(&"metabolism"),
			1,
			"Metabolism level must survive a save reload"
		)
	remove_child(reloaded)
	reloaded.free()
