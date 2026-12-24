class_name SpriteScaleConfig2D
extends RefCounted

## Pure 2D visual scale composition helper.
##
## Keeps the base scale, tier/zone reduction, horizontal flip sign and warming
## pulse as independent inputs. `compose_scale()` always derives the final
## Vector2 from those fields so applying one effect never mutates or overwrites
## another.

const ANT_BASE_SCALE: float = 0.085
const CAT_MIN_BASE_SCALE_FACTOR: float = 6.0
const DEFAULT_ZONE_REDUCTION_PCT: float = 10.0
const MIN_TIER_SCALE_FACTOR: float = 0.1
const DEFAULT_PULSE_WARMING_SCALE: float = 1.0

var base_scale: Vector2 = Vector2.ONE
var zone_reduction_pct: float = DEFAULT_ZONE_REDUCTION_PCT
var flip_sign: float = 1.0
var pulse_warming_scale: float = DEFAULT_PULSE_WARMING_SCALE


func _init(
	p_base_scale: Vector2 = Vector2.ONE,
	p_zone_reduction_pct: float = DEFAULT_ZONE_REDUCTION_PCT
) -> void:
	base_scale = p_base_scale
	zone_reduction_pct = p_zone_reduction_pct


static func minimum_cat_base_scale() -> float:
	return ANT_BASE_SCALE * CAT_MIN_BASE_SCALE_FACTOR


func sanitized_base_scale() -> Vector2:
	return Vector2(_positive_or_one(base_scale.x), _positive_or_one(base_scale.y))


func sanitized_zone_reduction_pct() -> float:
	if is_nan(zone_reduction_pct) or is_inf(zone_reduction_pct):
		return 0.0
	return clampf(zone_reduction_pct, 0.0, 100.0)


func sanitized_flip_sign() -> float:
	return -1.0 if flip_sign < 0.0 else 1.0


func sanitized_pulse_warming_scale() -> float:
	if is_nan(pulse_warming_scale) or is_inf(pulse_warming_scale):
		return DEFAULT_PULSE_WARMING_SCALE
	if pulse_warming_scale <= 0.0:
		return DEFAULT_PULSE_WARMING_SCALE
	return pulse_warming_scale


func tier_scale_factor(tier: int = 1) -> float:
	var tier_advance: int = maxi(tier - 1, 0)
	var reduction: float = float(tier_advance) * sanitized_zone_reduction_pct() / 100.0
	return clampf(1.0 - reduction, MIN_TIER_SCALE_FACTOR, 1.0)


func set_flip_from_facing(facing: float) -> void:
	flip_sign = -1.0 if facing < 0.0 else 1.0


func set_pulse_warming_scale(p_pulse_scale: float) -> void:
	pulse_warming_scale = p_pulse_scale


func compose_scale(tier: int = 1) -> Vector2:
	var safe_base: Vector2 = sanitized_base_scale()
	var uniform: float = tier_scale_factor(tier) * sanitized_pulse_warming_scale()
	return Vector2(
		safe_base.x * uniform * sanitized_flip_sign(),
		safe_base.y * uniform
	)


static func _positive_or_one(value: float) -> float:
	if is_nan(value) or is_inf(value) or value <= 0.0:
		return 1.0
	return value
