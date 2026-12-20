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


func _build_catalog() -> Dictionary:
	var catalog: Dictionary = {}
	for definition: UpgradeDefinition in _session.get_upgrade_definitions():
		catalog[definition.id] = definition
	return catalog


func _seed_and_liquidate_biomass(amount: BigNumber) -> void:
	assert_true(_session.start_new_game(false), "Harness must start a clean cycle")
	var incursion: IncursionSession = _session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		return
	incursion.add_pending_loot(amount, null)

	# Drain the 20 s reserve, then finish the 1.5 s retreat to auto-liquidate.
	_harness.advance(400, SimulationEngine.FIXED_TICK_SECONDS)
	assert_true(incursion.is_finished, "Antimatter depletion must finish the round")
	_harness.advance(31, SimulationEngine.FIXED_TICK_SECONDS)
	assert_null(_session.get_active_incursion(), "Retreat completion must liquidate the round")


func test_prestige_reset_cycle_resets_biological_and_persists() -> void:
	_seed_and_liquidate_biomass(BigNumber.try_parse(3.0, 1))

	var purchased: GameState = _session.get_game_state()
	assert_not_null(purchased)
	if purchased == null:
		return
	assert_true(
		purchased.biomass.eq(BigNumber.try_parse(3.0, 1)),
		"Liquidation must credit the seeded biomass exactly"
	)

	assert_true(
		_session.purchase_upgrade(&"suction_force"),
		"Fuerza de Succión must be purchasable with the liquidated balance"
	)
	assert_true(
		_session.purchase_upgrade(&"metabolism"),
		"Metabolismo must be purchasable with the remaining balance"
	)
	var leveled: GameState = _session.get_game_state()
	assert_not_null(leveled)
	if leveled == null:
		return
	assert_eq(leveled.get_upgrade_level(&"suction_force"), 1, "suction_force must reach internal 1")
	assert_eq(leveled.get_upgrade_level(&"metabolism"), 1, "metabolism must reach internal 1")

	# Characterization state for the reset contract: a GENETIC level and chromosomes
	# must survive Prestige while both BIOLOGICAL upgrades drop to internal 0.
	leveled.upgrade_levels[&"gen_seed_01"] = 3
	leveled.mutant_chromosomes = BigNumber.try_parse(1.0, 1)

	var reset_state: GameState = leveled.apply_prestige_reset(
		BigNumber.try_parse(2.5, 1), _build_catalog(), _harness.get_clock().now_utc()
	)
	assert_not_null(reset_state)
	if reset_state == null:
		return
	assert_eq(
		reset_state.get_upgrade_level(&"suction_force"),
		0,
		"suction_force must reset to internal 0 (display Nivel 1)"
	)
	assert_eq(
		reset_state.get_upgrade_level(&"metabolism"),
		0,
		"metabolism must reset to internal 0 (display Nivel 1)"
	)
	assert_eq(
		reset_state.get_upgrade_level(&"gen_seed_01"),
		3,
		"GENETIC levels must be preserved across Prestige"
	)
	assert_true(
		reset_state.mutant_chromosomes.eq(BigNumber.try_parse(3.5, 1)),
		"Mutant chromosomes must accumulate the prestige award (10 + 25 = 35)"
	)

	var store: SaveStore = _harness.get_save_sandbox().make_store()
	assert_eq(
		store.write_cycle_update(reset_state),
		OK,
		"Prestige reset must commit an atomic cycle update"
	)
	var save_dir: String = _harness.get_save_sandbox().get_dir()
	assert_false(
		FileAccess.file_exists(save_dir.path_join(SaveStore.TEMP_FILE_NAME)),
		"save.tmp must not remain after commit"
	)

	var envelope: SaveEnvelope = SaveEnvelope.parse_and_validate(_read_save())
	assert_not_null(envelope, "save.json must be a valid envelope")
	if envelope == null:
		return
	assert_eq(
		envelope.schema_version,
		SaveEnvelope.CURRENT_SCHEMA_VERSION,
		"Persisted envelope must keep schema_version = 2 without migration"
	)
	var persisted: GameState = envelope.to_game_state()
	assert_not_null(persisted)
	if persisted == null:
		return
	assert_eq(
		persisted.get_upgrade_level(&"suction_force"),
		0,
		'upgrade_levels[&"suction_force"] must persist as internal 0'
	)
	assert_eq(
		persisted.get_upgrade_level(&"metabolism"),
		0,
		'upgrade_levels[&"metabolism"] must persist as internal 0'
	)
	assert_eq(
		persisted.get_upgrade_level(&"gen_seed_01"),
		3,
		"GENETIC upgrades must persist across Prestige"
	)
	assert_true(
		persisted.mutant_chromosomes.eq(BigNumber.try_parse(3.5, 1)),
		"Persisted chromosomes must keep the accumulated prestige total"
	)

	var reloaded: GameSessionScript = _make_reloaded_session()
	var reloaded_state: GameState = reloaded.get_game_state()
	assert_not_null(reloaded_state, "Reloaded session must restore the reset state")
	if reloaded_state != null:
		assert_eq(
			reloaded_state.get_upgrade_level(&"suction_force"),
			0,
			"Reloaded suction_force must be reset to internal 0"
		)
		assert_eq(
			reloaded_state.get_upgrade_level(&"metabolism"),
			0,
			"Reloaded metabolism must be reset to internal 0"
		)
		assert_eq(
			reloaded_state.get_upgrade_level(&"gen_seed_01"),
			3,
			"Reloaded GENETIC level must be preserved"
		)
	remove_child(reloaded)
	reloaded.free()


func test_us5_new_game_and_prestige_reset_restore_scale_1_floor_zero_and_framing_1x() -> void:
	assert_true(_session.start_new_game(false), "Harness must start a clean cycle")
	var incursion: IncursionSession = _session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		return

	# Reach Escala 4 via scrap liquidation and verify active framing_scale = 2.1.
	incursion.add_pending_loot(BigNumber.try_parse(1.0, 2), BigNumber.try_parse(4.0, 4))
	_harness.advance(400, SimulationEngine.FIXED_TICK_SECONDS)
	_harness.advance(31, SimulationEngine.FIXED_TICK_SECONDS)
	assert_null(_session.get_active_incursion())

	var state_before_reset: GameState = _session.get_game_state()
	assert_not_null(state_before_reset)
	if state_before_reset == null:
		return
	assert_eq(state_before_reset.scale_level, 4, "Pre-reset state must be at Escala 4")
	assert_eq(_session.get_current_scale_level(), 4)
	assert_almost_eq(_session.get_active_scale_factors().framing_scale, 2.1, 1e-4)

	# 1. New Game must instantly restore Escala 1, floor = 0, framing_scale = 1.0.
	assert_true(_session.start_new_game(true), "New Game must start cleanly")
	var new_game_state: GameState = _session.get_game_state()
	assert_not_null(new_game_state)
	if new_game_state == null:
		return
	assert_eq(new_game_state.scale_level, 1, "New Game must restore Escala 1")
	assert_true(
		new_game_state.irreversible_scrap_floor.is_zero(),
		"New Game must restore irreversible_scrap_floor to 0"
	)
	assert_eq(_session.get_current_scale_level(), 1)
	assert_almost_eq(_session.get_active_scale_factors().framing_scale, 1.0, 1e-4)
	var fresh_incursion: IncursionSession = _session.get_active_incursion()
	assert_not_null(fresh_incursion)
	if fresh_incursion != null:
		assert_eq(fresh_incursion.current_scale_level, 1)
		assert_almost_eq(fresh_incursion.framing_scale, 1.0, 1e-4)
		assert_false(fresh_incursion.scale_transition.is_active)

	# 2. Total Harvest (Prestige) from Escala 4 must restore Escala 1, floor = 0, framing = 1.0.
	var prestige_src: GameState = state_before_reset.duplicate_state()
	var reset_state: GameState = prestige_src.apply_prestige_reset(
		BigNumber.try_parse(2.5, 1), _build_catalog(), _harness.get_clock().now_utc()
	)
	assert_not_null(reset_state)
	if reset_state == null:
		return
	assert_eq(reset_state.scale_level, 1, "Prestige reset must restore Escala 1")
	assert_true(
		reset_state.irreversible_scrap_floor.is_zero(),
		"Prestige reset must restore irreversible_scrap_floor to 0"
	)
	var store: SaveStore = _harness.get_save_sandbox().make_store()
	assert_eq(store.write_cycle_update(reset_state), OK)

	var reloaded: GameSessionScript = _make_reloaded_session()
	assert_eq(reloaded.get_current_scale_level(), 1, "Reloaded prestige must be Escala 1")
	assert_true(
		reloaded.get_game_state().irreversible_scrap_floor.is_zero(),
		"Reloaded prestige must keep irreversible_scrap_floor = 0"
	)
	assert_almost_eq(
		reloaded.get_active_scale_factors().framing_scale,
		1.0,
		1e-4,
		"Reloaded prestige must snap framing_scale to 1.0"
	)
	remove_child(reloaded)
	reloaded.free()


func test_009_prestige_reset_restores_scale_1_proportions_and_parallax_hierarchy() -> void:
	assert_true(_session.start_new_game(false), "Harness must start a clean cycle")
	var incursion: IncursionSession = _session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		return

	# Evolve to Escala 2 so residuals and promoted parallax layers are active
	incursion.add_pending_loot(BigNumber.zero(), BigNumber.from_non_negative(450.0))
	for i: int in range(30):
		_session.step_incursion_controls(0.05, incursion.ufo_spawn_anchor, Vector2.ZERO, false)
	assert_eq(_session.get_current_scale_level(), 2, "Must reach Escala 2 before prestige")
	assert_gt(
		_session.get_effective_suction_capacity_mult(),
		1.0,
		"Escala 2 must increase effective suction capacity multiplier"
	)

	# Finish round and apply Total Harvest (Prestige)
	_harness.advance(400, SimulationEngine.FIXED_TICK_SECONDS)
	_harness.advance(31, SimulationEngine.FIXED_TICK_SECONDS)
	var pre_reset: GameState = _session.get_game_state()
	assert_not_null(pre_reset)
	if pre_reset == null:
		return

	var reset_state: GameState = pre_reset.apply_prestige_reset(
		BigNumber.try_parse(2.5, 1), _build_catalog(), _harness.get_clock().now_utc()
	)
	assert_not_null(reset_state)
	if reset_state == null:
		return
	var store: SaveStore = _harness.get_save_sandbox().make_store()
	assert_eq(store.write_cycle_update(reset_state), OK)

	# Reload session and deploy into Escala 1
	var reloaded: GameSessionScript = _make_reloaded_session()
	assert_eq(reloaded.get_current_scale_level(), 1, "Prestige must restore Escala 1")
	assert_almost_eq(
		reloaded.get_effective_suction_capacity_mult(),
		1.0,
		1e-4,
		"Prestige must restore Scale 1 suction capacity multiplier (1.0)"
	)

	assert_true(reloaded.start_incursion(), "Reloaded session must start clean Escala 1 incursion")
	var fresh_incursion: IncursionSession = reloaded.get_active_incursion()
	assert_not_null(fresh_incursion)
	if fresh_incursion != null:
		for i: int in range(30):
			reloaded.step_incursion_controls(
				0.05, fresh_incursion.ufo_spawn_anchor, Vector2.ZERO, false
			)

	var entities: Array[TerrainEntityState] = reloaded.get_incursion_entities()
	for entity: TerrainEntityState in entities:
		if entity == null:
			continue
		assert_false(entity.is_residual, "Escala 1 entity after prestige must not be residual")
		assert_almost_eq(
			entity.residual_visual_ratio,
			1.0,
			1e-6,
			"Escala 1 entity after prestige must have residual_visual_ratio == 1.0"
		)

	var fresh_entity: TerrainEntityState = TerrainEntityState.new()
	fresh_entity.config.visual_size = Vector2(40.0, 24.0)
	assert_false(fresh_entity.is_residual, "Fresh Escala 1 entity must have is_residual == false")
	assert_almost_eq(
		fresh_entity.residual_visual_ratio,
		1.0,
		1e-6,
		"Fresh Escala 1 entity must have residual_visual_ratio == 1.0"
	)
	assert_eq(
		fresh_entity.effective_visual_size(),
		fresh_entity.config.visual_size,
		"Fresh Escala 1 entity must restore original visual_size/hitbox"
	)

	var layers: Array[ParallaxHierarchy.DepthLayerSnapshot] = reloaded.get_active_parallax_layers()
	assert_gt(layers.size(), 0, "Escala 1 must have active parallax layers")
	for layer: ParallaxHierarchy.DepthLayerSnapshot in layers:
		assert_eq(
			layer.origin_scale,
			1,
			"Prestige must restore Escala 1 parallax hierarchy (origin_scale == 1)"
		)
		assert_false(layer.retired, "Escala 1 parallax layers must not be retired")

	remove_child(reloaded)
	reloaded.free()
