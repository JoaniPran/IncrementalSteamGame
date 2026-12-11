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
	assert_eq(
		leveled.get_upgrade_level(&"suction_force"), 1, "suction_force must reach internal 1"
	)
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
		'GENETIC upgrades must persist across Prestige'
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
