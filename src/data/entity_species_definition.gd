class_name EntitySpeciesDefinition
extends Resource

enum SpeciesCategory {
	INSECT_RODENT = 0,
	BIRD = 1,
	LIVESTOCK = 2,
	HUMAN = 3,
	INORGANIC_SCRAP = 4,
}

enum EntityKind {
	ORGANIC = 0,
	INORGANIC = 1,
}

enum MassCategory {
	SMALL = 0,
	MEDIUM = 1,
	HEAVY = 2,
	COLOSSAL = 3,
}

enum ThreatKind {
	NONE = -1,
	LEAPER = 0,
	RANGED_BURST = 1,
}

const _ENTITY_SPECIES_CONFIG_PATH: String = "res://src/core/simulation/entity_species_config.gd"

@export var species_id: StringName = &"ant"
@export var species_category: SpeciesCategory = SpeciesCategory.INSECT_RODENT
@export var is_organic: bool = true
@export var kind: EntityKind = EntityKind.ORGANIC
@export var mass_category: MassCategory = MassCategory.SMALL
@export_range(1, 4, 1) var scale_tier: int = 1
@export_range(0.0, 1000000.0, 1.0) var base_biomass: float = 5.0
@export_range(0.0, 1000000000.0, 1.0) var scrap_base: float = 0.0
@export_range(0.0, 1000000000.0, 0.1) var effective_mass: float = 0.5
@export var is_static_ground: bool = false
@export_range(0.0, 100.0, 0.1) var size_multiplier: float = 1.0
@export_range(0.0, 100.0, 0.05) var weight_ratio: float = 0.5
@export_range(0.05, 100.0, 0.05) var resistance_factor: float = 1.0
@export_range(0.0, 1000.0, 1.0) var patrol_speed: float = 48.0
@export var visual_size: Vector2 = Vector2(18.0, 10.0)
@export var display_color: Color = Color(0.28, 0.12, 0.08, 1.0)
@export var emerges_from_terrain: bool = false
@export var lift_vocal_id: StringName = &""
@export var is_hostile_threat: bool = false
@export var threat_kind: ThreatKind = ThreatKind.NONE
@export_range(0, 4, 1) var reclassify_at_scale: int = 0
@export_range(0.0, 100.0, 0.5) var attack_damage_percent: float = 0.0


func to_config() -> RefCounted:
	if not ResourceLoader.exists(_ENTITY_SPECIES_CONFIG_PATH):
		return null
	var config_script: GDScript = load(_ENTITY_SPECIES_CONFIG_PATH) as GDScript
	if config_script == null:
		return null
	var config: RefCounted = config_script.new()
	config.set(&"species_id", species_id)
	config.set(&"species_category", int(species_category))
	config.set(&"is_organic", is_organic)
	config.set(&"kind", int(kind))
	config.set(&"mass_category", int(mass_category))
	config.set(&"scale_tier", scale_tier)
	config.set(&"base_biomass", BigNumber.from_non_negative(base_biomass))
	config.set(&"scrap_base", BigNumber.from_non_negative(scrap_base))
	config.set(&"effective_mass", BigNumber.from_non_negative(effective_mass))
	config.set(&"is_static_ground", is_static_ground)
	config.set(&"size_multiplier", size_multiplier)
	config.set(&"weight_ratio", weight_ratio)
	config.set(&"resistance_factor", resistance_factor)
	config.set(&"patrol_speed", patrol_speed)
	config.set(&"visual_size", visual_size)
	config.set(&"display_color", display_color)
	config.set(&"emerges_from_terrain", emerges_from_terrain)
	config.set(&"lift_vocal_id", lift_vocal_id)
	config.set(&"is_hostile_threat", is_hostile_threat)
	config.set(&"threat_kind", int(threat_kind))
	config.set(&"reclassify_at_scale", reclassify_at_scale)
	config.set(&"attack_damage_percent", attack_damage_percent)
	return config
