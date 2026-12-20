class_name ZoneDefinition
extends Resource

@export var zone_id: StringName = &"zone_1_micro_garden"
@export var display_name: String = "Garden (Micro)"
@export_range(1, 4, 1) var required_scale: int = 1
@export_range(0.05, 100.0, 0.05) var framing_scale: float = 1.0
@export var parallax_profile_id: StringName = &"garden_micro"
@export var parallax_profile: ParallaxProfile = null
@export var organic_entries: Array[EntitySpeciesDefinition] = []
@export var inorganic_catalog: InorganicZoneCatalog = null
@export var threat_entries: Array[EntitySpeciesDefinition] = []

@export_group("Visual Backdrop")
@export var backdrop_scene: PackedScene = null
@export var far_texture: Texture2D = null
@export var mid_texture: Texture2D = null
@export var ground_texture: Texture2D = null
@export var horizon_texture: Texture2D = null
@export var sky_modulate: Color = Color.WHITE
@export var far_modulate: Color = Color.WHITE
@export var mid_modulate: Color = Color.WHITE
@export var ground_modulate: Color = Color.WHITE
@export var horizon_modulate: Color = Color.WHITE


func to_config() -> ZoneConfig:
	var config: ZoneConfig = ZoneConfig.new()
	config.zone_id = zone_id
	config.display_name = display_name
	config.required_scale = required_scale
	config.framing_scale = framing_scale
	config.parallax_profile_id = (
		parallax_profile.profile_id
		if parallax_profile != null and parallax_profile.profile_id != &""
		else parallax_profile_id
	)
	config.organic_configs = _convert_species_entries(organic_entries)
	config.threat_configs = _convert_species_entries(threat_entries)
	config.inorganic_catalog = inorganic_catalog
	config.sanitize()
	return config


static func _convert_species_entries(
	entries: Array[EntitySpeciesDefinition]
) -> Array[EntitySpeciesConfig]:
	var configs: Array[EntitySpeciesConfig] = []
	for entry: EntitySpeciesDefinition in entries:
		if entry == null:
			continue
		var converted: EntitySpeciesConfig = entry.to_config() as EntitySpeciesConfig
		if converted != null:
			configs.append(converted)
	return configs
