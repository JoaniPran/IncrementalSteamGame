class_name EntitySpeciesConfig
extends RefCounted

enum SpeciesCategory {
	INSECT_RODENT = 0,
	BIRD = 1,
	LIVESTOCK = 2,
	HUMAN = 3,
	INORGANIC_SCRAP = 4,
}

const DEFAULT_SPECIES_ID: StringName = &"ant"
const MIN_RESISTANCE_FACTOR: float = 0.05

var species_id: StringName = DEFAULT_SPECIES_ID
var species_category: SpeciesCategory = SpeciesCategory.INSECT_RODENT
var is_organic: bool = true
var base_biomass: BigNumber = BigNumber.from_non_negative(5.0)
var size_multiplier: float = 1.0
var weight_ratio: float = 0.5
var resistance_factor: float = 1.0
var patrol_speed: float = 48.0
var visual_size: Vector2 = Vector2(18.0, 10.0)
var display_color: Color = Color(0.28, 0.12, 0.08, 1.0)


func sanitize() -> void:
	if species_id == &"":
		species_id = DEFAULT_SPECIES_ID
	if base_biomass == null:
		base_biomass = BigNumber.zero()
	size_multiplier = _sanitize_non_negative(size_multiplier)
	weight_ratio = _sanitize_non_negative(weight_ratio)
	if is_nan(resistance_factor) or is_inf(resistance_factor) or resistance_factor <= 0.0:
		resistance_factor = MIN_RESISTANCE_FACTOR
	patrol_speed = _sanitize_non_negative(patrol_speed)


static func _sanitize_non_negative(value: float) -> float:
	if is_nan(value) or is_inf(value) or value < 0.0:
		return 0.0
	return value
