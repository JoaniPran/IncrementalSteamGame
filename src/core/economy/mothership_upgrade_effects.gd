class_name MothershipUpgradeEffects
extends RefCounted

const SUCTION_VELOCITY_STEP: float = 0.25


static func suction_velocity_factor(level: int) -> float:
	return 1.0 + (SUCTION_VELOCITY_STEP * float(maxi(level, 0)))


static func weight_capacity_factor(level: int) -> float:
	return 1.0 + (SUCTION_VELOCITY_STEP * float(maxi(level, 0)))


static func metabolism_factor(level: int) -> int:
	return maxi(level, 0) + 1


static func resolve_params(
	base: IncursionAbductionParams, suction_level: int, metabolism_level: int
) -> IncursionAbductionParams:
	var resolved: IncursionAbductionParams = IncursionAbductionParams.new()
	if base == null:
		return resolved

	resolved.suction_power = (
		IncursionAbductionParams.BASE_SUCTION_POWER * suction_velocity_factor(suction_level)
	)
	resolved.min_suction_effectiveness = base.min_suction_effectiveness
	resolved.metabolism_multiplier = float(metabolism_factor(metabolism_level))
	resolved.max_weight_capacity = (
		IncursionAbductionParams.BASE_MAX_WEIGHT_CAPACITY * weight_capacity_factor(suction_level)
	)
	resolved.centering_stiffness = base.centering_stiffness
	resolved.gravity_accel = base.gravity_accel
	resolved.hatch_capture_radius = base.hatch_capture_radius
	resolved.liftoff_vocal_threshold_px = base.liftoff_vocal_threshold_px
	resolved.abduction_speed_multiplier = base.abduction_speed_multiplier
	resolved.drag_response = base.drag_response
	resolved.lateral_speed_cap_factor = base.lateral_speed_cap_factor
	resolved.sanitize()
	return resolved
