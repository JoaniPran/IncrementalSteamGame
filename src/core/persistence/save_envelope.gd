class_name SaveEnvelope
extends RefCounted

enum StartupSaveStatus {
	NO_SAVE = 0,
	LOADED_PRIMARY = 1,
	RECOVERED_FROM_BACKUP = 2,
	CORRUPT_UNRECOVERABLE = 3,
	NEWER_VERSION_BLOCKED = 4,
}

const CURRENT_SCHEMA_VERSION: int = 2

var schema_version: int = CURRENT_SCHEMA_VERSION
var checksum_sha256: String = ""
var payload: Dictionary[String, Variant] = {}


static func from_game_state(state: GameState) -> SaveEnvelope:
	var source: GameState = state if state != null else GameState.create_new_game(0)
	var envelope: SaveEnvelope = SaveEnvelope.new()
	envelope.schema_version = CURRENT_SCHEMA_VERSION

	var levels_dict: Dictionary = {}
	for key: StringName in source.upgrade_levels:
		levels_dict[String(key)] = maxi(source.upgrade_levels[key], 0)

	var built_payload: Dictionary[String, Variant] = {
		"active_zone": String(source.active_zone),
		"biomass": CanonicalJson.encode_big_number(source.biomass),
		"irreversible_scrap_floor": CanonicalJson.encode_big_number(
			source.irreversible_scrap_floor
		),
		"last_saved_utc": maxi(source.last_saved_utc, 0),
		"mutant_chromosomes": CanonicalJson.encode_big_number(source.mutant_chromosomes),
		"scale_level": maxi(source.scale_level, GameState.MIN_SCALE_LEVEL),
		"scrap": CanonicalJson.encode_big_number(source.scrap),
		"upgrade_levels": levels_dict,
	}
	envelope.payload = built_payload
	envelope.checksum_sha256 = Checksum.sha256_hex(CanonicalJson.stringify(built_payload))
	return envelope


static func parse_and_validate(raw_json: String) -> SaveEnvelope:
	if raw_json.is_empty():
		return null
	var parser: JSON = JSON.new()
	if parser.parse(raw_json) != OK:
		return null
	if not (parser.data is Dictionary):
		return null

	var root: Dictionary = parser.data
	if (
		not root.has("schema_version")
		or not root.has("checksum_sha256")
		or not root.has("payload")
	):
		return null

	var parsed_version: int = _parse_whole_int(root["schema_version"], -1)
	if parsed_version < 1:
		return null

	var raw_checksum: Variant = root["checksum_sha256"]
	if not (raw_checksum is String):
		return null
	var checksum_str: String = raw_checksum
	if checksum_str.length() != Checksum.SHA256_HEX_LENGTH:
		return null

	var raw_payload: Variant = root["payload"]
	if not (raw_payload is Dictionary):
		return null
	var payload_dict: Dictionary = raw_payload

	var typed_payload: Dictionary[String, Variant] = {}
	for key: Variant in payload_dict.keys():
		typed_payload[str(key)] = payload_dict[key]

	var envelope: SaveEnvelope = SaveEnvelope.new()
	envelope.schema_version = parsed_version
	envelope.checksum_sha256 = checksum_str
	envelope.payload = typed_payload
	if not envelope.is_checksum_valid():
		return null
	return envelope


func is_checksum_valid() -> bool:
	return Checksum.verify_sha256(CanonicalJson.stringify(payload), checksum_sha256)


func to_canonical_json() -> String:
	var root: Dictionary = {
		"checksum_sha256": checksum_sha256,
		"payload": payload,
		"schema_version": schema_version,
	}
	return CanonicalJson.stringify(root)


func to_game_state() -> GameState:
	var biomass_val: BigNumber = CanonicalJson.decode_big_number(payload.get("biomass"))
	var scrap_val: BigNumber = CanonicalJson.decode_big_number(payload.get("scrap"))
	var chromosomes_val: BigNumber = CanonicalJson.decode_big_number(
		payload.get("mutant_chromosomes")
	)
	var floor_val: BigNumber = CanonicalJson.decode_big_number(
		payload.get("irreversible_scrap_floor")
	)
	if (
		biomass_val == null
		or scrap_val == null
		or chromosomes_val == null
		or floor_val == null
	):
		return null

	var scale_val: int = _parse_whole_int(payload.get("scale_level"), -1)
	if scale_val < GameState.MIN_SCALE_LEVEL:
		return null

	var raw_zone: Variant = payload.get("active_zone")
	if not (raw_zone is String):
		return null
	var zone_str: String = raw_zone
	if zone_str.is_empty():
		return null

	var utc_val: int = _parse_whole_int(payload.get("last_saved_utc"), -1)
	if utc_val < 0:
		return null

	var raw_levels: Variant = payload.get("upgrade_levels")
	if not (raw_levels is Dictionary):
		return null
	var levels_dict: Dictionary = raw_levels
	var typed_levels: Dictionary[StringName, int] = {}
	for key: Variant in levels_dict.keys():
		var lvl: int = _parse_whole_int(levels_dict[key], -1)
		if lvl < 0:
			return null
		typed_levels[StringName(str(key))] = lvl

	var state: GameState = GameState.new()
	state.biomass = biomass_val
	state.scrap = scrap_val
	state.mutant_chromosomes = chromosomes_val
	state.irreversible_scrap_floor = floor_val
	state.scale_level = scale_val
	state.active_zone = StringName(zone_str)
	state.upgrade_levels = typed_levels
	state.last_saved_utc = utc_val
	return state


static func _parse_whole_int(value: Variant, fallback: int) -> int:
	if value is int:
		return value
	if value is float:
		var f_val: float = value
		if is_nan(f_val) or is_inf(f_val) or floor(f_val) != f_val:
			return fallback
		return int(f_val)
	return fallback
