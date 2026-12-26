class_name ScaleProgressionConfig
extends RefCounted

## Configurable per-scale thresholds (M.I.) and interpolated visual/gameplay parameters.
## Authoritative contract: specs/008-dynamic-camera-ufo-scaling/data-model.md

const MIN_SCALE: int = 1
const MAX_SCALE: int = 4

var thresholds: Dictionary = {
	1: BigNumber.zero(),
	2: BigNumber.try_parse(4.0, 2),
	3: BigNumber.try_parse(4.0, 3),
	4: BigNumber.try_parse(4.0, 4),
}

#agranda visualmente el OVNI.
var ufo_visual_scale: Dictionary = {
	1: 1.0,
	2: 1.35,
	3: 1.85,
	4: 2.5,
}

#ensancha el cono
var beam_width_mult: Dictionary = {
	1: 1.0,
	2: 1.3,
	3: 1.75,
	4: 2.35,
}

#aumenta el peso máximo levantable (max_weight_capacity) y 
#reclasifica enemigos de escalas anteriores como presas pasivas 
#(además de desbloquear la siguiente zona).

var suction_capacity_mult: Dictionary = {
	1: 1.0,
	2: 12.0,
	3: 28.0,
	4: 64.0,
}

#hace Zoom Out de cámara (1 / framing_scale) con anclaje vertical al horizonte, 
#ajusta la altitud y límites de vuelo (SafeAirspaceBounds), 
#escala la velocidad de vuelo para mantener constante el cruce de pantalla, 
#y escala suavemente suction_power / max_lift_speed (1.0 → 2.1) solo para 
#compensar que el OVNI vuela más alto.

var framing_scale: Dictionary = {
	1: 1.0,
	2: 1.25,
	3: 1.6,
	4: 2.1,
}

var drone_scale_mult: Dictionary = {
	1: 1.0,
	2: 1.5,
	3: 2.25,
	4: 3.5,
}


func get_threshold(scale_level: int) -> BigNumber:
	var clamped: int = clampi(scale_level, MIN_SCALE, MAX_SCALE)
	var raw: Variant = thresholds.get(clamped, BigNumber.zero())
	if raw is BigNumber:
		var threshold: BigNumber = raw
		return threshold
	return BigNumber.zero()


func get_ufo_visual_scale(scale_level: int) -> float:
	return _get_sanitized_multiplier(ufo_visual_scale, scale_level)


func get_beam_width_mult(scale_level: int) -> float:
	return _get_sanitized_multiplier(beam_width_mult, scale_level)


func get_suction_capacity_mult(scale_level: int) -> float:
	return _get_sanitized_multiplier(suction_capacity_mult, scale_level)


func get_framing_scale(scale_level: int) -> float:
	return _get_sanitized_multiplier(framing_scale, scale_level)


func get_drone_scale_mult(scale_level: int) -> float:
	return _get_sanitized_multiplier(drone_scale_mult, scale_level)


func is_valid() -> bool:
	if not _is_threshold_table_valid():
		return false
	return (
		_is_multiplier_table_valid(framing_scale)
		and _is_multiplier_table_valid(ufo_visual_scale)
		and _is_multiplier_table_valid(beam_width_mult)
		and _is_multiplier_table_valid(suction_capacity_mult)
		and _is_multiplier_table_valid(drone_scale_mult)
	)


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


func _get_sanitized_multiplier(table: Dictionary, scale_level: int) -> float:
	var clamped: int = clampi(scale_level, MIN_SCALE, MAX_SCALE)
	var raw: Variant = table.get(clamped, 1.0)
	var val: float = _to_finite_positive_float(raw)
	if val <= 0.0:
		return 1.0
	return val


func _to_finite_positive_float(raw: Variant) -> float:
	var val: float = 0.0
	if raw is float:
		val = raw
	elif raw is int:
		var int_val: int = raw
		val = float(int_val)
	else:
		return 0.0
	if not is_finite(val) or val <= 0.0:
		return 0.0
	return val


func _is_threshold_table_valid() -> bool:
	var prev: BigNumber = null
	for s: int in range(MIN_SCALE, MAX_SCALE + 1):
		if not thresholds.has(s):
			return false
		var raw: Variant = thresholds[s]
		if not (raw is BigNumber):
			return false
		var current: BigNumber = raw
		if prev != null and not current.gt(prev):
			return false
		prev = current
	return true


func _is_multiplier_table_valid(table: Dictionary) -> bool:
	var prev: float = 0.0
	for s: int in range(MIN_SCALE, MAX_SCALE + 1):
		if not table.has(s):
			return false
		var val: float = _to_finite_positive_float(table[s])
		if val <= 0.0:
			return false
		if s > MIN_SCALE and val <= prev:
			return false
		prev = val
	return true
