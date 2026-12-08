extends GutTest


func test_canonical_json_sorts_keys_recursively_in_ascending_ascii_order() -> void:
	var unsorted: Dictionary = {
		"z_key": 1,
		"a_key":
		{
			"d": true,
			"b": "hello",
			"a": [3, 2, 1],
		},
		"m_key": null,
	}

	var encoded: String = CanonicalJson.stringify(unsorted)
	var expected: String = '{"a_key":{"a":[3,2,1],"b":"hello","d":true},"m_key":null,"z_key":1}'
	assert_eq(encoded, expected, "CanonicalJson must sort keys recursively and emit compact JSON")


func test_canonical_json_big_number_round_trip_is_byte_identical() -> void:
	var samples: Array[BigNumber] = [
		BigNumber.zero(),
		BigNumber.try_parse(5.0, 1),
		BigNumber.try_parse(1.25, 0),
		BigNumber.try_parse(9.87654321, 42),
		BigNumber.try_parse(1.0, 300),
	]

	for sample: BigNumber in samples:
		var encoded_dict: Dictionary = CanonicalJson.encode_big_number(sample)
		var canonical_first: String = CanonicalJson.stringify(encoded_dict)
		var decoded: BigNumber = CanonicalJson.decode_big_number(encoded_dict)

		assert_not_null(decoded, "Valid BigNumber dictionary must decode cleanly")
		assert_true(decoded.eq(sample), "Decoded BigNumber must equal original value")

		var canonical_second: String = CanonicalJson.stringify(
			CanonicalJson.encode_big_number(decoded)
		)
		assert_eq(
			canonical_second,
			canonical_first,
			"Re-encoded BigNumber canonical JSON must be byte-identical"
		)


func test_checksum_sha256_produces_64_lowercase_hex_and_detects_single_byte_change() -> void:
	var payload: String = '{"active_zone":"zone_1_micro_garden","scale_level":1}'
	var digest: String = Checksum.sha256_hex(payload)

	assert_eq(digest.length(), 64, "SHA-256 hex digest must be 64 characters")
	assert_eq(digest, digest.to_lower(), "SHA-256 hex digest must be lowercase")
	assert_true(Checksum.verify_sha256(payload, digest), "Exact payload must verify")

	var tampered: String = '{"active_zone":"zone_1_micro_garden","scale_level":2}'
	assert_false(
		Checksum.verify_sha256(tampered, digest),
		"Single-byte alteration must fail SHA-256 verification"
	)


func test_save_envelope_round_trip_and_tamper_rejection() -> void:
	var state: GameState = GameState.create_new_game(1796683200)
	state.biomass = BigNumber.try_parse(1.5, 3)
	state.scrap = BigNumber.zero()
	state.irreversible_scrap_floor = BigNumber.try_parse(5.0, 1)
	state.mutant_chromosomes = BigNumber.try_parse(2.5, 2)
	state.upgrade_levels[&"eng_seed_01"] = 1

	var envelope: SaveEnvelope = SaveEnvelope.from_game_state(state)
	assert_eq(envelope.schema_version, SaveEnvelope.CURRENT_SCHEMA_VERSION)
	assert_eq(envelope.checksum_sha256.length(), 64)
	assert_true(envelope.is_checksum_valid(), "Fresh SaveEnvelope must have valid checksum")

	var serialized: String = envelope.to_canonical_json()
	var parsed: SaveEnvelope = SaveEnvelope.parse_and_validate(serialized)
	assert_not_null(parsed, "Valid canonical SaveEnvelope JSON must parse and validate")
	assert_eq(parsed.schema_version, SaveEnvelope.CURRENT_SCHEMA_VERSION)
	assert_eq(parsed.checksum_sha256, envelope.checksum_sha256)

	var restored: GameState = parsed.to_game_state()
	assert_not_null(restored, "Validated SaveEnvelope must reconstruct GameState")
	assert_true(restored.biomass.eq(state.biomass))
	assert_true(restored.scrap.is_zero(), "Zero scrap with active floor must remain 0")
	assert_true(restored.irreversible_scrap_floor.eq(state.irreversible_scrap_floor))
	assert_true(restored.mutant_chromosomes.eq(state.mutant_chromosomes))
	assert_eq(restored.get_upgrade_level(&"eng_seed_01"), 1)
	assert_eq(restored.last_saved_utc, 1796683200)

	var tampered_json: String = serialized.replace('"scale_level":1', '"scale_level":2')
	assert_ne(tampered_json, serialized, "Tampered fixture must differ by 1 byte")
	assert_null(
		SaveEnvelope.parse_and_validate(tampered_json),
		"Single-byte tamper in payload must invalidate SaveEnvelope"
	)
