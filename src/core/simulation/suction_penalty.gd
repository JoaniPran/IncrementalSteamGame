class_name SuctionPenalty
extends RefCounted

const PENALTY_SLOPE: float = 0.90
const PENALTY_CAP: float = 0.90
const MIN_LIFT_FRACTION: float = 0.10
const LIGHT_RATIO_THRESHOLD: float = 0.10


static func is_overloaded(weight_ratio: float, max_weight_capacity: float) -> bool:
	if not _is_finite(weight_ratio) or weight_ratio < 0.0:
		return true
	if not _is_finite(max_weight_capacity) or max_weight_capacity <= 0.0:
		return true
	return weight_ratio > max_weight_capacity


static func compute_penalty_fraction(weight_ratio: float, max_weight_capacity: float) -> float:
	if is_overloaded(weight_ratio, max_weight_capacity):
		return PENALTY_CAP
	var ratio: float = _weight_ratio_to_float(weight_ratio, max_weight_capacity)
	return clampf(PENALTY_SLOPE * ratio, 0.0, PENALTY_CAP)


static func lift_speed_multiplier(weight_ratio: float, max_weight_capacity: float) -> float:
	if is_overloaded(weight_ratio, max_weight_capacity):
		return MIN_LIFT_FRACTION
	var ratio: float = _weight_ratio_to_float(weight_ratio, max_weight_capacity)
	return clampf(1.0 - (PENALTY_SLOPE * ratio), MIN_LIFT_FRACTION, 1.0)


static func _weight_ratio_to_float(weight_ratio: float, max_weight_capacity: float) -> float:
	var weight_bn: BigNumber = BigNumber.from_non_negative(weight_ratio)
	var capacity_bn: BigNumber = BigNumber.from_non_negative(max_weight_capacity)
	var ratio_bn: BigNumber = weight_bn.div(capacity_bn)
	if ratio_bn == null:
		return 1.0
	return ratio_bn.mantissa() * pow(10.0, float(ratio_bn.exponent()))


static func _is_finite(value: float) -> bool:
	return not is_nan(value) and not is_inf(value)
