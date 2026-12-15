class_name ScaleProgressionConfig
extends RefCounted

## Configurable per-scale thresholds (M.I.) and interpolated visual/gameplay parameters.

const MIN_SCALE := 1
const MAX_SCALE := 4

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
	var clamped := clampi(scale_level, MIN_SCALE, MAX_SCALE)
	return thresholds.get(clamped, BigNumber.zero())


func get_ufo_visual_scale(scale_level: int) -> float:
	var clamped := clampi(scale_level, MIN_SCALE, MAX_SCALE)
	return float(ufo_visual_scale.get(clamped, 1.0))


func get_beam_width_mult(scale_level: int) -> float:
	var clamped := clampi(scale_level, MIN_SCALE, MAX_SCALE)
	return float(beam_width_mult.get(clamped, 1.0))


func get_suction_capacity_mult(scale_level: int) -> float:
	var clamped := clampi(scale_level, MIN_SCALE, MAX_SCALE)
	return float(suction_capacity_mult.get(clamped, 1.0))


func get_framing_scale(scale_level: int) -> float:
	var clamped := clampi(scale_level, MIN_SCALE, MAX_SCALE)
	return float(framing_scale.get(clamped, 1.0))


func resolve_target_scale(
	current_scale: int, effective_scrap: BigNumber, max_unlocked_scale: int
) -> int:
	var clamped_current := clampi(current_scale, MIN_SCALE, MAX_SCALE)
	var clamped_max := clampi(max_unlocked_scale, MIN_SCALE, MAX_SCALE)
	var target := clamped_current
	for s in range(clamped_current + 1, clamped_max + 1):
		var threshold := get_threshold(s)
		if effective_scrap.gte(threshold):
			target = s
	return target
