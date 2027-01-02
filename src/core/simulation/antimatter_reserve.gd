class_name AntimatterReserve
extends RefCounted

enum DrainState { ACTIVE = 0, PAUSED = 1 }

const DEFAULT_MAX_SECONDS_MANTISSA: float = 2.0
const DEFAULT_MAX_SECONDS_EXPONENT: int = 1
const FUEL_CRITICAL_THRESHOLD_PERCENT: float = 25.0
const CRITICAL_ALARM_MAX_INTERVAL_SEC: float = 0.90
const CRITICAL_ALARM_MIN_INTERVAL_SEC: float = 0.20

var max_seconds: BigNumber = null
var remaining_seconds: BigNumber = null
var drain_state: DrainState = DrainState.ACTIVE


func _init(p_max_seconds: BigNumber = null) -> void:
	max_seconds = _sanitize_max_seconds(p_max_seconds)
	remaining_seconds = max_seconds.add(BigNumber.zero())


func apply_drain(delta: float) -> bool:
	if drain_state == DrainState.PAUSED:
		return is_depleted()
	if is_nan(delta) or is_inf(delta) or delta <= 0.0:
		return is_depleted()
	if is_depleted():
		return false

	var drain_amount: BigNumber = BigNumber.from_non_negative(delta)
	if drain_amount == null or drain_amount.is_zero():
		return false

	remaining_seconds = remaining_seconds.sub_clamped(drain_amount)
	remaining_seconds = BigNumber.min_val(remaining_seconds, max_seconds)
	return is_depleted()


func set_paused(paused: bool) -> void:
	drain_state = DrainState.PAUSED if paused else DrainState.ACTIVE


func is_depleted() -> bool:
	return remaining_seconds.lte(BigNumber.zero())


func percent() -> float:
	if max_seconds == null or max_seconds.lte(BigNumber.zero()):
		return 0.0
	if is_depleted():
		return 0.0

	var exponent_diff: int = remaining_seconds.exponent() - max_seconds.exponent()
	var ratio: float = (
		(remaining_seconds.mantissa() / max_seconds.mantissa()) * pow(10.0, float(exponent_diff))
	)
	if is_nan(ratio):
		return 0.0
	if is_inf(ratio):
		return 1.0
	return clampf(ratio, 0.0, 1.0)


func percent_100() -> float:
	return percent() * 100.0


func is_critical() -> bool:
	if is_depleted():
		return false
	var pct: float = percent_100()
	return pct > 0.0 and pct < FUEL_CRITICAL_THRESHOLD_PERCENT


static func critical_alarm_interval_sec(percent_value: float) -> float:
	if is_nan(percent_value):
		return CRITICAL_ALARM_MAX_INTERVAL_SEC
	var normalized: float = clampf(percent_value / FUEL_CRITICAL_THRESHOLD_PERCENT, 0.0, 1.0)
	return lerpf(CRITICAL_ALARM_MIN_INTERVAL_SEC, CRITICAL_ALARM_MAX_INTERVAL_SEC, normalized)


static func _sanitize_max_seconds(candidate: BigNumber) -> BigNumber:
	if candidate == null:
		return _default_max_seconds()
	var mantissa_value: float = candidate.mantissa()
	if is_nan(mantissa_value) or is_inf(mantissa_value) or mantissa_value <= 0.0:
		return _default_max_seconds()
	return candidate.add(BigNumber.zero())


static func _default_max_seconds() -> BigNumber:
	return BigNumber.try_parse(DEFAULT_MAX_SECONDS_MANTISSA, DEFAULT_MAX_SECONDS_EXPONENT)
