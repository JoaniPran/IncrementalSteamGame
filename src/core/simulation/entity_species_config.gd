class_name EntitySpeciesConfig
extends RefCounted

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

const DEFAULT_SPECIES_ID: StringName = &"ant"
const MIN_RESISTANCE_FACTOR: float = 0.05
const MIN_SCALE_TIER: int = 1
const MAX_SCALE_TIER: int = 4

var species_id: StringName = DEFAULT_SPECIES_ID
var species_category: SpeciesCategory = SpeciesCategory.INSECT_RODENT
var kind: EntityKind = EntityKind.ORGANIC
var mass_category: MassCategory = MassCategory.SMALL
var scale_tier: int = MIN_SCALE_TIER
var is_organic: bool = true
var base_biomass: BigNumber = BigNumber.from_non_negative(5.0)
var scrap_base: BigNumber = BigNumber.zero()
var effective_mass: BigNumber = BigNumber.zero()
var is_static_ground: bool = false
var size_multiplier: float = 1.0
var weight_ratio: float = 0.5
var resistance_factor: float = 1.0
var patrol_speed: float = 48.0
var visual_size: Vector2 = Vector2(18.0, 10.0)
var display_color: Color = Color(0.28, 0.12, 0.08, 1.0)
var emerges_from_terrain: bool = false
var lift_vocal_id: StringName = &""
var is_hostile_threat: bool = false
var threat_kind: ThreatKind = ThreatKind.NONE
var reclassify_at_scale: int = 0
var attack_damage_percent: float = 0.0


func sanitize() -> void:
	if species_id == &"":
		species_id = DEFAULT_SPECIES_ID
	if base_biomass == null:
		base_biomass = BigNumber.zero()
	scale_tier = clampi(scale_tier, MIN_SCALE_TIER, MAX_SCALE_TIER)
	if scrap_base == null or kind == EntityKind.ORGANIC:
		scrap_base = BigNumber.zero()
	if effective_mass == null:
		effective_mass = BigNumber.zero()
	size_multiplier = _sanitize_non_negative(size_multiplier)
	weight_ratio = _sanitize_non_negative(weight_ratio)
	if is_nan(resistance_factor) or is_inf(resistance_factor) or resistance_factor <= 0.0:
		resistance_factor = MIN_RESISTANCE_FACTOR
	patrol_speed = _sanitize_non_negative(patrol_speed)
	reclassify_at_scale = maxi(reclassify_at_scale, 0)
	attack_damage_percent = clampf(_sanitize_non_negative(attack_damage_percent), 0.0, 100.0)


static func _sanitize_non_negative(value: float) -> float:
	if is_nan(value) or is_inf(value) or value < 0.0:
		return 0.0
	return value
