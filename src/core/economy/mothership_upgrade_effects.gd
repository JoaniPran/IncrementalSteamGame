class_name MothershipUpgradeEffects
extends RefCounted

const SUCTION_VELOCITY_STEP: float = 0.25
const INORGANIC_SCRAP_STEP: float = 0.25
const POPULATION_DENSITY_STEP: float = 0.25
const BEAM_WIDTH_GROWTH_FACTOR: float = 1.50
const BEAM_WIDTH_MAX_LEVEL: int = 4
const BEAM_MAX_SCREEN_WIDTH_RATIO: float = 0.45
const BEAM_MAX_SIMULTANEOUS_TARGETS_BY_LEVEL: Array[int] = [1, 2, 4, 6, 8]
const MIN_ENABLED_SCALE_ZONE: int = 1
const MAX_ENABLED_SCALE_ZONE: int = 4


static func suction_velocity_factor(level: int) -> float:
	return 1.0 + (SUCTION_VELOCITY_STEP * float(maxi(level, 0)))


static func weight_capacity_factor(level: int) -> float:
	return 1.0 + (SUCTION_VELOCITY_STEP * float(maxi(level, 0)))


static func metabolism_factor(level: int) -> int:
	return maxi(level, 0) + 1


static func active_inorganic_scrap_multiplier(level: int) -> float:
	return 1.0 + (INORGANIC_SCRAP_STEP * float(maxi(level, 0)))


static func chassis_enabled_scale_cap(level: int) -> int:
	return clampi(level + 1, MIN_ENABLED_SCALE_ZONE, MAX_ENABLED_SCALE_ZONE)


static func population_density_multiplier(level: int) -> float:
	return 1.0 + (POPULATION_DENSITY_STEP * float(maxi(level, 0)))


static func beam_max_simultaneous_targets(level: int) -> int:
	var max_idx: int = BEAM_MAX_SIMULTANEOUS_TARGETS_BY_LEVEL.size() - 1
	var idx: int = clampi(level, 0, max_idx)
	return BEAM_MAX_SIMULTANEOUS_TARGETS_BY_LEVEL[idx]


static func beam_width_factor(level: int, growth_factor: float = BEAM_WIDTH_GROWTH_FACTOR) -> float:
	var clamped_level: int = clampi(level, 0, BEAM_WIDTH_MAX_LEVEL)
	var safe_growth: float = (
		growth_factor
		if (not is_nan(growth_factor) and not is_inf(growth_factor) and growth_factor >= 1.0)
		else BEAM_WIDTH_GROWTH_FACTOR
	)
	return pow(safe_growth, float(clamped_level))


static func compute_effective_beam_bottom_width(
	top_width: float,
	level: int,
	visible_world_width: float,
	max_screen_ratio: float = BEAM_MAX_SCREEN_WIDTH_RATIO,
	growth_factor: float = BEAM_WIDTH_GROWTH_FACTOR
) -> float:
	var safe_top: float = (
		top_width if (not is_nan(top_width) and not is_inf(top_width) and top_width > 0.0) else 0.0
	)
	if safe_top <= 0.0:
		return 0.0
	var raw_bottom: float = safe_top * beam_width_factor(level, growth_factor)
	var safe_visible: float = (
		visible_world_width
		if (
			not is_nan(visible_world_width)
			and not is_inf(visible_world_width)
			and visible_world_width > 0.0
		)
		else 0.0
	)
	var safe_ratio: float = (
		clampf(max_screen_ratio, 0.0, 1.0)
		if (not is_nan(max_screen_ratio) and not is_inf(max_screen_ratio))
		else BEAM_MAX_SCREEN_WIDTH_RATIO
	)
	if safe_visible > 0.0 and safe_ratio > 0.0:
		return minf(raw_bottom, safe_visible * safe_ratio)
	return raw_bottom


static func compute_effective_beam_depth(
	top_depth: float,
	level: int,
	ground_z_span: float,
	growth_factor: float = BEAM_WIDTH_GROWTH_FACTOR
) -> float:
	var safe_top: float = (
		top_depth if (not is_nan(top_depth) and not is_inf(top_depth) and top_depth > 0.0) else 0.0
	)
	if safe_top <= 0.0:
		return 0.0
	var raw_depth: float = safe_top * beam_width_factor(level, growth_factor)
	var safe_span: float = (
		ground_z_span
		if (not is_nan(ground_z_span) and not is_inf(ground_z_span) and ground_z_span > 0.0)
		else 0.0
	)
	if safe_span > 0.0:
		return minf(raw_depth, safe_span)
	return raw_depth


static func resolve_params(
	base: IncursionAbductionParams,
	suction_level: int,
	metabolism_level: int,
	scale_capacity_mult: float = 1.0,
	scale_framing_mult: float = 1.0,
	p_streak_multiplier: float = 1.0,
	p_chromosome_multiplier: float = 1.0,
	beam_width_level: int = 0,
) -> IncursionAbductionParams:
	var resolved: IncursionAbductionParams = IncursionAbductionParams.new()
	if base == null:
		return resolved

	var safe_scale_mult: float = (
		scale_capacity_mult
		if (
			not is_nan(scale_capacity_mult)
			and not is_inf(scale_capacity_mult)
			and scale_capacity_mult > 0.0
		)
		else 1.0
	)
	var safe_framing_mult: float = (
		scale_framing_mult
		if (
			not is_nan(scale_framing_mult)
			and not is_inf(scale_framing_mult)
			and scale_framing_mult > 0.0
		)
		else 1.0
	)
	resolved.suction_power = (
		IncursionAbductionParams.BASE_SUCTION_POWER
		* suction_velocity_factor(suction_level)
		* safe_framing_mult
	)
	resolved.max_lift_speed = (IncursionAbductionParams.BASE_MAX_LIFT_SPEED * safe_framing_mult)
	resolved.min_suction_effectiveness = base.min_suction_effectiveness
	resolved.metabolism_multiplier = float(metabolism_factor(metabolism_level))
	resolved.streak_multiplier = p_streak_multiplier
	resolved.chromosome_multiplier = p_chromosome_multiplier
	resolved.max_weight_capacity = (
		IncursionAbductionParams.BASE_MAX_WEIGHT_CAPACITY
		* weight_capacity_factor(suction_level)
		* safe_scale_mult
	)
	resolved.centering_stiffness = base.centering_stiffness
	resolved.gravity_accel = base.gravity_accel
	resolved.hatch_capture_radius = base.hatch_capture_radius
	resolved.liftoff_vocal_threshold_px = base.liftoff_vocal_threshold_px
	resolved.abduction_speed_multiplier = base.abduction_speed_multiplier
	resolved.drag_response = base.drag_response
	resolved.lateral_speed_cap_factor = base.lateral_speed_cap_factor
	resolved.beam_width_level = clampi(beam_width_level, 0, BEAM_WIDTH_MAX_LEVEL)
	resolved.beam_width_factor = beam_width_factor(beam_width_level)
	resolved.max_simultaneous_targets = beam_max_simultaneous_targets(beam_width_level)
	resolved.sanitize()
	return resolved
