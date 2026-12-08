class_name SimulationEngine
extends RefCounted

const FIXED_TICK_SECONDS: float = 0.05
const MAX_FRAME_DELTA: float = 0.25
const MAX_OFFLINE_SECONDS: int = 86400
const ACCUMULATOR_EPSILON: float = 1e-9

var _accumulator: float = 0.0


static func step_antimatter(current_seconds: float, ticks: int, max_seconds: float = 20.0) -> float:
	var upper_bound: float = maxf(max_seconds, 0.0)
	var effective_ticks: int = maxi(ticks, 0)
	var updated: float = current_seconds - (float(effective_ticks) * FIXED_TICK_SECONDS)
	return clampf(updated, 0.0, upper_bound)


static func clamp_offline_elapsed(
	now_utc: int, last_saved_utc: int, max_offline: int = MAX_OFFLINE_SECONDS
) -> int:
	if now_utc <= last_saved_utc:
		return 0
	var upper_cap: int = maxi(max_offline, 0)
	return clampi(now_utc - last_saved_utc, 0, upper_cap)


func advance_frame(delta: float) -> int:
	if is_nan(delta) or is_inf(delta) or delta <= 0.0:
		return 0

	var clamped_delta: float = minf(delta, MAX_FRAME_DELTA)
	_accumulator += clamped_delta
	var ticks: int = floori((_accumulator + ACCUMULATOR_EPSILON) / FIXED_TICK_SECONDS)
	if ticks > 0:
		_accumulator = maxf(_accumulator - (float(ticks) * FIXED_TICK_SECONDS), 0.0)
	return ticks


func get_accumulator() -> float:
	return _accumulator


func reset_accumulator() -> void:
	_accumulator = 0.0
