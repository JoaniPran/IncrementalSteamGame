class_name ScaleProgressionConfig
extends RefCounted

## Configurable per-scale thresholds (M.I.) and interpolated visual/gameplay parameters.

const MIN_SCALE: int = 1
const MAX_SCALE: int = 4

var thresholds: Dictionary = {
	1: BigNumber.zero(),
	2: BigNumber.try_parse(4.0, 2),
	3: BigNumber.try_parse(4.0, 3),
	4: BigNumber.try_parse(4.0, 4),
}

var ufo_visual_scale: Dictionary = {
	1: 1.0,
	2: 1.35,
	3: 1.85,
	4: 2.5,
}

var beam_width_mult: Dictionary = {
	1: 1.0,
	2: 1.3,
	3: 1.75,
	4: 2.35,
}

var suction_capacity_mult: Dictionary = {
	1: 1.0,
	2: 2.0,
	3: 4.5,
	4: 10.0,
}

var framing_scale: Dictionary = {
	1: 1.0,
	2: 1.25,
	3: 1.6,
	4: 2.1,
}


func get_threshold(scale_level: int) -> BigNumber:
	var clamped: int = clampi(scale_level, MIN_SCALE, MAX_SCALE)
	return thresholds.get(clamped, BigNumber.zero())


func get_ufo_visual_scale(scale_level: int) -> float:
	var clamped: int = clampi(scale_level, MIN_SCALE, MAX_SCALE)
	var val: float = ufo_visual_scale.get(clamped, 1.0)
	return val


func get_beam_width_mult(scale_level: int) -> float:
	var clamped: int = clampi(scale_level, MIN_SCALE, MAX_SCALE)
	var val: float = beam_width_mult.get(clamped, 1.0)
	return val


func get_suction_capacity_mult(scale_level: int) -> float:
	var clamped: int = clampi(scale_level, MIN_SCALE, MAX_SCALE)
	var val: float = suction_capacity_mult.get(clamped, 1.0)
	return val


func get_framing_scale(scale_level: int) -> float:
	var clamped: int = clampi(scale_level, MIN_SCALE, MAX_SCALE)
	var val: float = framing_scale.get(clamped, 1.0)
	return val


func resolve_target_scale(
	current_scale: int, effective_scrap: BigNumber, max_unlocked_scale: int
) -> int:
	var clamped_current: int = clampi(current_scale, MIN_SCALE, MAX_SCALE)
	var clamped_max: int = clampi(max_unlocked_scale, MIN_SCALE, MAX_SCALE)
	var target: int = clamped_current
	for s: int in range(clamped_current + 1, clamped_max + 1):
		var threshold: BigNumber = get_threshold(s)
		if effective_scrap.gte(threshold):
			target = s
	return target
