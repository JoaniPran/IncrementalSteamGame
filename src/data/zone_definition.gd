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

@export_group("Prey Spawning")
@export_range(1, 100, 1) var target_active_prey: int = 18
@export_range(0, 20, 1) var min_active_scrap: int = 3
@export_range(0, 10, 1) var target_active_hostiles: int = 2
@export_range(0.0, 60.0, 0.5) var first_hostile_delay_sec: float = 5.0
@export_range(0.0, 1200.0, 10.0) var hostile_min_separation_px: float = 380.0
@export_range(1, 20, 1) var cluster_size_min: int = 3
@export_range(1, 20, 1) var cluster_size_max: int = 5
@export_range(16.0, 500.0, 5.0) var cluster_radius_px: float = 95.0
@export_range(0.0, 120.0, 2.0) var cluster_min_separation_px: float = 34.0
@export var prey_spawn_weights: Array[float] = []
@export_range(0.1, 5.0, 0.05) var prey_speed_multiplier: float = 1.0
@export_range(32.0, 600.0, 10.0) var offscreen_spawn_margin_px: float = 140.0
@export_range(100.0, 1200.0, 10.0) var recycle_distance_margin_px: float = 350.0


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
