class_name ZoneConfig
extends RefCounted

const DEFAULT_ZONE_ID: StringName = &"zone_1_micro_garden"
const DEFAULT_DISPLAY_NAME: String = "Garden (Micro)"
const MIN_REQUIRED_SCALE: int = 1
const DEFAULT_FRAMING_SCALE: float = 1.0
const DEFAULT_PARALLAX_PROFILE_ID: StringName = &"garden_micro"

var zone_id: StringName = DEFAULT_ZONE_ID
var display_name: String = DEFAULT_DISPLAY_NAME
var required_scale: int = MIN_REQUIRED_SCALE
var framing_scale: float = DEFAULT_FRAMING_SCALE
var parallax_profile_id: StringName = DEFAULT_PARALLAX_PROFILE_ID
var organic_configs: Array[EntitySpeciesConfig] = []
var threat_configs: Array[EntitySpeciesConfig] = []
var inorganic_catalog: Resource = null


func sanitize() -> void:
	if zone_id == &"":
		zone_id = DEFAULT_ZONE_ID
	if display_name.strip_edges().is_empty():
		display_name = DEFAULT_DISPLAY_NAME
	if required_scale < MIN_REQUIRED_SCALE:
		required_scale = MIN_REQUIRED_SCALE
	if is_nan(framing_scale) or is_inf(framing_scale) or framing_scale <= 0.0:
		framing_scale = DEFAULT_FRAMING_SCALE
	if parallax_profile_id == &"":
		parallax_profile_id = DEFAULT_PARALLAX_PROFILE_ID
	organic_configs = _sanitize_species_array(organic_configs)
	threat_configs = _sanitize_species_array(threat_configs)


static func _sanitize_species_array(
	entries: Array[EntitySpeciesConfig]
) -> Array[EntitySpeciesConfig]:
	var cleaned: Array[EntitySpeciesConfig] = []
	for entry: EntitySpeciesConfig in entries:
		if entry == null:
			continue
		entry.sanitize()
		cleaned.append(entry)
	return cleaned
