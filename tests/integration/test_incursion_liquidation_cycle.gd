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


func _make_abducting_entity(
	incursion: IncursionSession, entity_id: StringName, position: Vector2
) -> TerrainEntityState:
	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.species_id = &"cow_large"
	cfg.species_category = EntitySpeciesConfig.SpeciesCategory.LIVESTOCK
	cfg.is_organic = true
	cfg.base_biomass = BigNumber.from_non_negative(25.0)
	cfg.size_multiplier = 2.0
	cfg.weight_ratio = 1.0
	var entity: TerrainEntityState = TerrainEntityState.new()
	entity.reset(entity_id, cfg, position, 820.0, 96.0, 1824.0, 1.0)
	entity.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	incursion.abduction_controller.register_entity(entity)
	return entity


func test_us2_full_liquidation_cycle_after_antimatter_depletion() -> void:
	assert_true(_session.start_new_game(false), "Harness must start a clean cycle")
	var incursion: IncursionSession = _session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		return

	var initial_state: GameState = _session.get_game_state()
	assert_not_null(initial_state)
	if initial_state == null:
		return
	var baseline_scale: int = initial_state.scale_level
	var biomass_gain: BigNumber = BigNumber.try_parse(1.25, 3)
	var scrap_gain: BigNumber = BigNumber.try_parse(7.5, 2)
	incursion.add_pending_loot(biomass_gain, scrap_gain)
	var entity: TerrainEntityState = _make_abducting_entity(
		incursion, &"cow_liquidate_01", incursion.ufo_spawn_anchor + Vector2(0.0, 40.0)
	)

	var retreat_reasons: Array = []
	_session.incursion_retreat_started.connect(
		func(reason: int) -> void: retreat_reasons.append(reason)
	)
	watch_signals(_session)

	# Drain exactly the 20 s reserve; the closing tick starts the retreat.
	_harness.advance(400, SimulationEngine.FIXED_TICK_SECONDS)
	assert_true(incursion.is_finished, "Antimatter depletion must finish the round")
	assert_eq(
		incursion.finish_reason,
		IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA,
		"Finish reason must be AGOTAMIENTO_ANTIMATERIA"
	)
	assert_false(
		incursion.beam_state.is_suction_enabled(), "Tractor beam must be force_off on finish"
	)
	assert_true(incursion.is_invulnerable, "Round closure must enable invulnerability")
	assert_eq(retreat_reasons.size(), 1, "Retreat must be announced exactly once")
	assert_signal_emitted_with_parameters(
		_session, "incursion_invulnerability_changed", [true]
	)

	# In-transit prey must be released by gravity without crediting extra loot.
	var released: Array[StringName] = incursion.step_frame(
		0.05, incursion.ufo_spawn_anchor, Vector2.ZERO, true
	)
	assert_eq(
		entity.cycle_state,
		TerrainEntityState.CycleState.FREE_FALL,
		"ABDUCTING prey must transition to FREE_FALL after finish"
	)
	assert_true(released.has(&"cow_liquidate_01"))
	assert_true(
		incursion.pending_biomass.eq(biomass_gain),
		"Released prey must not change pending biomass"
	)
	assert_true(
		incursion.pending_scrap.eq(scrap_gain), "Released prey must not change pending scrap"
	)

	# Advance the deterministic retreat to completion and auto-liquidation.
	_harness.advance(31, SimulationEngine.FIXED_TICK_SECONDS)
	assert_almost_eq(incursion.retreat_progress, 1.0, 1e-6)
	assert_signal_emitted_with_parameters(_session, "incursion_ended", [false])
	assert_signal_emitted_with_parameters(
		_session, "screen_requested", [GameSessionScript.Screen.MOTHERSHIP]
	)

	var liquidated: GameState = _session.get_game_state()
	assert_not_null(liquidated)
	if liquidated == null:
		return
	assert_true(
		liquidated.biomass.eq(initial_state.biomass.add(biomass_gain)),
		"Biomass liquidation must be exact in BigNumber"
	)
	assert_true(
		liquidated.scrap.eq(initial_state.scrap.add(scrap_gain)),
		"Scrap liquidation must be exact in BigNumber"
	)
	assert_eq(liquidated.scale_level, baseline_scale, "Liquidation must preserve scale_level")

	var save_dir: String = _harness.get_save_sandbox().get_dir()
	var save_path: String = save_dir.path_join(SaveStore.SAVE_FILE_NAME)
	var temp_path: String = save_dir.path_join(SaveStore.TEMP_FILE_NAME)
	assert_true(FileAccess.file_exists(save_path), "save.json must exist after liquidation")
	assert_false(FileAccess.file_exists(temp_path), "save.tmp must not remain after commit")

	var raw_json: String = FileAccess.get_file_as_string(save_path)
	var envelope: SaveEnvelope = SaveEnvelope.parse_and_validate(raw_json)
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
	assert_true(
		persisted.biomass.eq(liquidated.biomass),
		"Persisted biomass must match the liquidated state"
	)
	assert_eq(persisted.scale_level, baseline_scale, "Persisted scale_level must be conserved")
