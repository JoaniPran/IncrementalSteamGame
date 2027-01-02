class_name IncursionAbductionParams
extends RefCounted

const BASE_SUCTION_POWER: float = 320.0
const BASE_MAX_WEIGHT_CAPACITY: float = 1.0
const BASE_MAX_LIFT_SPEED: float = 720.0
const DEFAULT_LIFT_RAMP_SECONDS: float = 0.12
const DEFAULT_LIFT_RAMP_FLOOR: float = 0.15
const DEFAULT_MAX_SIMULTANEOUS_TARGETS: int = 2

var suction_power: float = BASE_SUCTION_POWER
var max_lift_speed: float = BASE_MAX_LIFT_SPEED
var min_suction_effectiveness: float = 0.20
var metabolism_multiplier: float = 1.0
var streak_multiplier: float = 1.0
var chromosome_multiplier: float = 1.0
var active_inorganic_bonuses: float = 1.0
var max_weight_capacity: float = BASE_MAX_WEIGHT_CAPACITY
var centering_stiffness: float = 8.0
var gravity_accel: float = 980.0
var hatch_capture_radius: float = 28.0
var liftoff_vocal_threshold_px: float = 10.0
var abduction_speed_multiplier: float = 0.40
var drag_response: float = 20.0
var lateral_speed_cap_factor: float = 1.25
var hit_loot_discount_fraction: float = 0.25
var cat_leap_damage_percent: float = 25.0
var farmer_pellet_damage_percent: float = 15.0
var beam_width_level: int = 0
var beam_width_factor: float = 1.0
var max_simultaneous_targets: int = DEFAULT_MAX_SIMULTANEOUS_TARGETS


func sanitize() -> void:
	suction_power = _sanitize_non_negative(suction_power)
	max_lift_speed = _sanitize_non_negative(max_lift_speed)
	min_suction_effectiveness = clampf(_sanitize_non_negative(min_suction_effectiveness), 0.0, 1.0)
	metabolism_multiplier = _sanitize_non_negative(metabolism_multiplier)
	streak_multiplier = _sanitize_non_negative(streak_multiplier)
	chromosome_multiplier = _sanitize_non_negative(chromosome_multiplier)
	max_weight_capacity = _sanitize_non_negative(max_weight_capacity)
	centering_stiffness = _sanitize_non_negative(centering_stiffness)
	gravity_accel = _sanitize_non_negative(gravity_accel)
	hatch_capture_radius = _sanitize_non_negative(hatch_capture_radius)
	liftoff_vocal_threshold_px = _sanitize_non_negative(liftoff_vocal_threshold_px)
	abduction_speed_multiplier = _sanitize_non_negative(abduction_speed_multiplier)
	drag_response = _sanitize_non_negative(drag_response)
	lateral_speed_cap_factor = _sanitize_non_negative(lateral_speed_cap_factor)
	hit_loot_discount_fraction = clampf(
		_sanitize_non_negative(hit_loot_discount_fraction), 0.0, 1.0
	)
	cat_leap_damage_percent = _sanitize_non_negative(cat_leap_damage_percent)
	farmer_pellet_damage_percent = _sanitize_non_negative(farmer_pellet_damage_percent)
	beam_width_level = maxi(beam_width_level, 0)
	beam_width_factor = (
		beam_width_factor
		if (
			not is_nan(beam_width_factor)
			and not is_inf(beam_width_factor)
			and beam_width_factor >= 1.0
		)
		else 1.0
	)
	max_simultaneous_targets = maxi(max_simultaneous_targets, 1)


static func _sanitize_non_negative(value: float) -> float:
	if is_nan(value) or is_inf(value) or value < 0.0:
		return 0.0
	return value
