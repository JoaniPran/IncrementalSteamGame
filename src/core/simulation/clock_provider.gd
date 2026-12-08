class_name ClockProvider
extends RefCounted


func now_utc() -> int:
	return 0


class SystemClockProvider:
	extends ClockProvider

	var _time_source: Callable

	func _init(time_source: Callable) -> void:
		_time_source = time_source

	func now_utc() -> int:
		if not _time_source.is_valid():
			return 0
		var raw_val: Variant = _time_source.call()
		if raw_val is int:
			return maxi(str(raw_val).to_int(), 0)
		if raw_val is float:
			return maxi(floori(str(raw_val).to_float()), 0)
		return 0


class MockClockProvider:
	extends ClockProvider

	var _current_utc: int = 0

	func _init(initial_utc: int = 0) -> void:
		_current_utc = maxi(initial_utc, 0)

	func now_utc() -> int:
		return _current_utc

	func set_utc(new_utc: int) -> void:
		_current_utc = maxi(new_utc, 0)

	func advance_utc(delta_seconds: int) -> void:
		_current_utc = maxi(_current_utc + delta_seconds, 0)
