extends GutTest


func _load_fixture_envelope(fixture_path: String) -> SaveEnvelope:
	var raw: String = FileAccess.get_file_as_string(fixture_path)
	return SaveEnvelope.parse_and_validate(raw)


func test_migrate_v1_legacy_missing_fields_populates_v2_defaults() -> void:
	var env: SaveEnvelope = _load_fixture_envelope(
		"res://tests/fixtures/save_v1_legacy_missing_fields.json"
	)
	assert_not_null(env, "v1 legacy fixture must pass SHA-256 envelope validation")
	assert_eq(env.schema_version, 1, "Legacy fixture must be schema_version 1")

	var migrated_payload: Dictionary[String, Variant] = SaveMigrator.migrate_to_current(
		env.payload, env.schema_version
	)
	assert_true(
		migrated_payload.has("last_saved_utc"),
		"v1->v2 migration must add missing last_saved_utc"
	)
	assert_eq(migrated_payload["last_saved_utc"], 0, "Default last_saved_utc must be 0")
	assert_true(
		migrated_payload.has("irreversible_scrap_floor"),
		"v1->v2 migration must add missing irreversible_scrap_floor"
	)
	assert_true(
		migrated_payload.has("upgrade_levels"),
		"v1->v2 migration must add missing upgrade_levels"
	)

	var v2_env: SaveEnvelope = SaveEnvelope.new()
	v2_env.schema_version = SaveEnvelope.CURRENT_SCHEMA_VERSION
	v2_env.payload = migrated_payload
	var state: GameState = v2_env.to_game_state()
	assert_not_null(state, "Migrated v2 payload must deserialize into GameState")
	state.sanitize_invariants()
	assert_true(state.irreversible_scrap_floor.is_zero())
	assert_eq(state.last_saved_utc, 0)
	assert_eq(state.upgrade_levels.size(), 0)
	assert_true(state.biomass.eq(BigNumber.try_parse(1.5, 2)))
	assert_true(state.scrap.eq(BigNumber.try_parse(2.5, 1)))


func test_migrate_v1_valid_zero_scrap_with_floor_does_not_inflate_scrap() -> void:
	var env: SaveEnvelope = _load_fixture_envelope(
		"res://tests/fixtures/save_v1_valid_zero_scrap_with_floor.json"
	)
	assert_not_null(env, "v1 zero-scrap-with-floor fixture must be valid")

	var migrated_payload: Dictionary[String, Variant] = SaveMigrator.migrate_to_current(
		env.payload, env.schema_version
	)
	var v2_env: SaveEnvelope = SaveEnvelope.new()
	v2_env.schema_version = SaveEnvelope.CURRENT_SCHEMA_VERSION
	v2_env.payload = migrated_payload
	var state: GameState = v2_env.to_game_state()
	assert_not_null(state)
	state.sanitize_invariants()

	assert_true(
		state.scrap.is_zero(),
		"sanitize_invariants must NEVER inflate scrap to irreversible_scrap_floor"
	)
	assert_true(
		state.irreversible_scrap_floor.eq(BigNumber.try_parse(5.0, 1)),
		"irreversible_scrap_floor must be preserved at 50"
	)
	assert_eq(state.upgrade_levels.get(&"eng_seed_01", 0), 1)
