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


func _suction_definition() -> UpgradeDefinition:
	for definition: UpgradeDefinition in _session.get_upgrade_definitions():
		if definition.id == &"suction_force":
			return definition
	return null


func _grant_biomass(mantissa: float, exponent: int = 0) -> void:
	if _session.get_active_incursion() == null:
		assert_true(_session.start_incursion(), "A new incursion must start to grant biomass")
	var gain: BigNumber = BigNumber.try_parse(mantissa, exponent)
	assert_true(
		_session.complete_incursion(gain, BigNumber.zero(), null, false),
		"Granting biomass through liquidation must succeed"
	)


func _read_save() -> String:
	var save_path: String = (
		_harness.get_save_sandbox().get_dir().path_join(SaveStore.SAVE_FILE_NAME)
	)
	return FileAccess.get_file_as_string(save_path)


func _make_reloaded_session() -> GameSessionScript:
	var reloaded: GameSessionScript = GameSessionScript.new()
	reloaded.configure_dependencies(_harness.get_settings_store(), _harness.get_clock())
	reloaded.configure_save_store(_harness.get_save_sandbox().make_store())
	add_child(reloaded)
	reloaded.set_process(false)
	return reloaded


func _make_active_beam(ufo_pos: Vector2) -> TractorBeamState:
	var beam: TractorBeamState = TractorBeamState.new()
	beam.require_fresh_press = false
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ufo_pos, 0.0, 820.0)
	return beam


func _make_boulder_config() -> EntitySpeciesConfig:
	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.species_id = &"boulder_beast_heavy"
	cfg.species_category = EntitySpeciesConfig.SpeciesCategory.INSECT_RODENT
	cfg.is_organic = true
	cfg.base_biomass = BigNumber.from_non_negative(80.0)
	cfg.size_multiplier = 3.0
	cfg.weight_ratio = 1.25
	cfg.resistance_factor = 1.0
	return cfg


func test_valid_purchase_discounts_exactly_and_persists_atomically() -> void:
	assert_true(_session.start_new_game(false), "Harness must start a clean cycle")
	_grant_biomass(10.0)

	var definition: UpgradeDefinition = _suction_definition()
	assert_not_null(definition, "Catalog must expose suction_force")
	if definition == null:
		return
	var state_before: GameState = _session.get_game_state()
	assert_true(
		state_before.biomass.eq(BigNumber.try_parse(10.0, 0)),
		"Balance must be exactly the base cost"
	)

	assert_true(_session.purchase_upgrade(&"suction_force"), "Exact-balance purchase must succeed")
	var purchased: GameState = _session.get_game_state()
	assert_eq(purchased.get_upgrade_level(&"suction_force"), 1, "Level must increase by one")
	assert_true(purchased.biomass.is_zero(), "Biomass must be discounted exactly")
	assert_true(
		UpgradeCalculator.calculate_cost(definition, 1).eq(BigNumber.try_parse(15.0, 0)),
		"Next level cost must be 15"
	)

	var save_path: String = (
		_harness.get_save_sandbox().get_dir().path_join(SaveStore.SAVE_FILE_NAME)
	)
	var temp_path: String = (
		_harness.get_save_sandbox().get_dir().path_join(SaveStore.TEMP_FILE_NAME)
	)
	assert_true(FileAccess.file_exists(save_path), "save.json must exist after the purchase")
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
		persisted.get_upgrade_level(&"suction_force"), 1, "Purchased level must be persisted"
	)
	assert_true(persisted.biomass.is_zero(), "Persisted balance must match the exact discount")


func test_insufficient_balance_rejection_does_not_mutate_state_or_save() -> void:
	assert_true(_session.start_new_game(false), "Harness must start a clean cycle")
	var save_before: String = _read_save()

	assert_false(
		_session.purchase_upgrade(&"suction_force"),
		"Purchase without enough biomass must be rejected"
	)
	var state: GameState = _session.get_game_state()
	assert_eq(state.get_upgrade_level(&"suction_force"), 0, "Rejected purchase must not level up")
	assert_true(state.biomass.is_zero(), "Rejected purchase must not alter biomass")
	assert_eq(_read_save(), save_before, "Rejected purchase must not rewrite save.json")


func test_max_level_rejection_does_not_mutate_state_or_save() -> void:
	assert_true(_session.start_new_game(false), "Harness must start a clean cycle")
	_grant_biomass(5000.0)
	var definition: UpgradeDefinition = _suction_definition()
	assert_not_null(definition)
	if definition == null:
		return

	for _purchase: int in range(definition.max_level):
		assert_true(
			_session.purchase_upgrade(&"suction_force"),
			"Purchase %d must succeed" % (_purchase + 1)
		)
	var maxed: GameState = _session.get_game_state()
	assert_eq(maxed.get_upgrade_level(&"suction_force"), definition.max_level)
	assert_true(
		UpgradeCalculator.is_max_level(
			definition, maxed.get_upgrade_level(&"suction_force")
		),
		"Definition must report max level"
	)

	var save_before: String = _read_save()
	var biomass_before: BigNumber = maxed.biomass
	assert_false(
		_session.purchase_upgrade(&"suction_force"),
		"Purchase at max level must be rejected"
	)
	var after: GameState = _session.get_game_state()
	assert_eq(
		after.get_upgrade_level(&"suction_force"),
		definition.max_level,
		"Max-level rejection must keep the level"
	)
	assert_true(after.biomass.eq(biomass_before), "Max-level rejection must keep the balance")
	assert_eq(_read_save(), save_before, "Max-level rejection must not rewrite save.json")


func test_reload_snapshots_suction_power_and_lifts_boulder_beast_heavy() -> void:
	assert_true(_session.start_new_game(false), "Harness must start a clean cycle")
	_grant_biomass(10.0)
	assert_true(_session.purchase_upgrade(&"suction_force"))

	var reloaded: GameSessionScript = _make_reloaded_session()
	var reloaded_state: GameState = reloaded.get_game_state()
	assert_not_null(reloaded_state, "Reloaded session must restore the saved state")
	if reloaded_state == null:
		remove_child(reloaded)
		reloaded.free()
		return
	assert_eq(
		reloaded_state.get_upgrade_level(&"suction_force"),
		1,
		"upgrade_levels[&\"suction_force\"] must survive a save reload"
	)

	assert_true(reloaded.start_incursion(), "Reloaded session must start a new incursion")
	var incursion: IncursionSession = reloaded.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		remove_child(reloaded)
		reloaded.free()
		return
	assert_almost_eq(
		incursion.abduction_controller.params.suction_power,
		400.0,
		1e-6,
		"Internal level 1 must resolve suction_power = 320 x 1.25"
	)

	var entity: TerrainEntityState = TerrainEntityState.new()
	entity.reset(
		&"heavy_reload_01",
		_make_boulder_config(),
		Vector2(incursion.ufo_spawn_anchor.x, 820.0),
		820.0,
		800.0,
		1100.0,
		1.0
	)
	incursion.abduction_controller.register_entity(entity)
	var ufo_pos: Vector2 = incursion.ufo_spawn_anchor
	var beam: TractorBeamState = _make_active_beam(ufo_pos)
	for _step: int in range(15):
		incursion.abduction_controller.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_eq(
		entity.cycle_state,
		TerrainEntityState.CycleState.ABDUCTING,
		"boulder_beast_heavy (weight_ratio 1.25) must lift at internal level 1"
	)
	assert_lt(entity.position.y, 820.0, "Lifted entity must leave the ground")
	assert_false(entity.is_overloaded, "Weight capacity 1.25 must absorb weight_ratio 1.25")

	remove_child(reloaded)
	reloaded.free()
