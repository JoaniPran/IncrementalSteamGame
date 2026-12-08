class_name SaveMigrator
extends RefCounted


static func migrate_to_current(
	payload: Dictionary[String, Variant], from_version: int
) -> Dictionary[String, Variant]:
	var migrated: Dictionary[String, Variant] = {}
	for key: String in payload:
		migrated[key] = payload[key]

	var version: int = from_version
	while version < SaveEnvelope.CURRENT_SCHEMA_VERSION:
		match version:
			1:
				_migrate_v1_to_v2(migrated)
			_:
				break
		version += 1

	return migrated


static func _migrate_v1_to_v2(data: Dictionary[String, Variant]) -> void:
	if not data.has("biomass"):
		data["biomass"] = CanonicalJson.encode_big_number(BigNumber.zero())
	if not data.has("scrap"):
		data["scrap"] = CanonicalJson.encode_big_number(BigNumber.zero())
	if not data.has("mutant_chromosomes"):
		data["mutant_chromosomes"] = CanonicalJson.encode_big_number(BigNumber.zero())
	if not data.has("irreversible_scrap_floor"):
		data["irreversible_scrap_floor"] = CanonicalJson.encode_big_number(BigNumber.zero())
	if not data.has("scale_level"):
		data["scale_level"] = GameState.MIN_SCALE_LEVEL
	if not data.has("active_zone"):
		data["active_zone"] = String(GameState.ZONE_1_MICRO_GARDEN)
	if not data.has("upgrade_levels"):
		data["upgrade_levels"] = {}
	if not data.has("last_saved_utc"):
		data["last_saved_utc"] = 0
