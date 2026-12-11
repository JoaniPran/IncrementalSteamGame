extends GutTest

const RESERVE_SCRIPT_PATH: String = "res://src/core/simulation/antimatter_reserve.gd"
const DEFAULT_MAX_SECONDS: float = 20.0
const CRITICAL_THRESHOLD_PERCENT: float = 25.0

var _script: Script = null


func before_each() -> void:
	_script = load(RESERVE_SCRIPT_PATH)


func _make_reserve(max_seconds: Variant = null) -> Object:
	assert_not_null(_script, "AntimatterReserve script must exist at %s" % RESERVE_SCRIPT_PATH)
	if _script == null:
		return null
	var instance: Variant = _script.call("new", max_seconds)
	if instance is Object:
		return instance
	return null


func _as_float(value: Variant) -> float:
	if value is float:
		return value
	if value is int:
		return float(value)
	return 0.0


func _as_int(value: Variant) -> int:
	if value is int:
		return value
	return -1


func _as_bool(value: Variant) -> bool:
	if value is bool:
		return value
	return false


func _remaining(reserve: Object) -> BigNumber:
	var value: Variant = reserve.get("remaining_seconds")
	assert_true(value is BigNumber, "remaining_seconds must be a BigNumber")
	if value is BigNumber:
		return value
	return BigNumber.zero()


func _max_seconds(reserve: Object) -> BigNumber:
	var value: Variant = reserve.get("max_seconds")
	assert_true(value is BigNumber, "max_seconds must be a BigNumber")
	if value is BigNumber:
		return value
	return BigNumber.zero()


func test_defaults_use_twenty_seconds_and_are_active() -> void:
	var reserve: Object = _make_reserve()
	if reserve == null:
		return
	assert_true(_max_seconds(reserve).eq(BigNumber.from_non_negative(DEFAULT_MAX_SECONDS)))
	assert_true(_remaining(reserve).eq(BigNumber.from_non_negative(DEFAULT_MAX_SECONDS)))
	assert_eq(_as_int(reserve.get("drain_state")), 0, "Default drain_state must be ACTIVE (0)")
	assert_false(_as_bool(reserve.call("is_depleted")))
	assert_almost_eq(_as_float(reserve.call("percent")), 1.0, 1e-6)
	assert_almost_eq(_as_float(reserve.call("percent_100")), 100.0, 1e-6)
	assert_false(_as_bool(reserve.call("is_critical")), "Full tank must not be critical")


func test_max_seconds_rejects_zero_negative_nan_and_inf() -> void:
	var invalid_maxima: Array = [
		BigNumber.zero(),
		BigNumber.try_parse(-1.0, 0),
		BigNumber.try_parse(NAN, 0),
		BigNumber.try_parse(INF, 0),
	]
	for invalid_max: Variant in invalid_maxima:
		var reserve: Object = _make_reserve(invalid_max)
		if reserve == null:
			return
		assert_true(
			_max_seconds(reserve).eq(BigNumber.from_non_negative(DEFAULT_MAX_SECONDS)),
			"Invalid max_seconds must sanitize to 20 seconds"
		)
		assert_true(_remaining(reserve).eq(_max_seconds(reserve)))


func test_custom_max_seconds_starts_full() -> void:
	var reserve: Object = _make_reserve(BigNumber.from_non_negative(10.0))
	if reserve == null:
		return
	assert_true(_max_seconds(reserve).eq(BigNumber.from_non_negative(10.0)))
	assert_true(_remaining(reserve).eq(BigNumber.from_non_negative(10.0)))
	assert_almost_eq(_as_float(reserve.call("percent_100")), 100.0, 1e-6)


func test_apply_drain_decrements_and_keeps_invariants() -> void:
	var reserve: Object = _make_reserve()
	if reserve == null:
		return
	assert_false(_as_bool(reserve.call("apply_drain", 5.0)))
	assert_true(_remaining(reserve).eq(BigNumber.from_non_negative(15.0)))
	assert_almost_eq(_as_float(reserve.call("percent_100")), 75.0, 1e-6)
	assert_false(_as_bool(reserve.call("is_depleted")))


func test_apply_drain_ignores_non_positive_and_non_finite_delta() -> void:
	var reserve: Object = _make_reserve()
	if reserve == null:
		return
	var initial: BigNumber = _remaining(reserve).add(BigNumber.zero())
	assert_false(_as_bool(reserve.call("apply_drain", 0.0)))
	assert_false(_as_bool(reserve.call("apply_drain", -3.0)))
	assert_false(_as_bool(reserve.call("apply_drain", NAN)))
	assert_false(_as_bool(reserve.call("apply_drain", INF)))
	assert_true(_remaining(reserve).eq(initial), "Invalid deltas must not drain the reserve")


func test_apply_drain_clamps_at_exact_zero_and_returns_true_only_at_floor() -> void:
	var reserve: Object = _make_reserve()
	if reserve == null:
		return
	assert_false(_as_bool(reserve.call("apply_drain", 19.999)))
	assert_false(_as_bool(reserve.call("is_depleted")))
	assert_true(_as_bool(reserve.call("apply_drain", 50.0)), "Reaching zero must report depletion")
	assert_true(_remaining(reserve).is_zero(), "Floor must be exactly zero")
	assert_true(_as_bool(reserve.call("is_depleted")))
	assert_almost_eq(_as_float(reserve.call("percent")), 0.0, 1e-6)
	assert_almost_eq(_as_float(reserve.call("percent_100")), 0.0, 1e-6)
	assert_false(
		_as_bool(reserve.call("is_critical")), "Depleted reserve is not 'critical', it is empty"
	)


func test_paused_reserve_freezes_exactly_without_pending_delta() -> void:
	var reserve: Object = _make_reserve()
	if reserve == null:
		return
	reserve.call("apply_drain", 5.0)
	var frozen: BigNumber = _remaining(reserve).add(BigNumber.zero())

	reserve.call("set_paused", true)
	assert_eq(
		_as_int(reserve.get("drain_state")), 1, "Pausing must switch drain_state to PAUSED (1)"
	)
	assert_false(_as_bool(reserve.call("apply_drain", 5.0)))
	assert_true(_remaining(reserve).eq(frozen), "Paused reserve must not drain")

	reserve.call("set_paused", false)
	assert_eq(
		_as_int(reserve.get("drain_state")), 0, "Resuming must switch drain_state to ACTIVE (0)"
	)
	assert_true(_remaining(reserve).eq(frozen), "Resuming must not apply accumulated pending delta")
	assert_false(_as_bool(reserve.call("apply_drain", 0.1)))
	assert_true(
		_remaining(reserve).eq(frozen.sub_clamped(BigNumber.from_non_negative(0.1))),
		"After resuming only the new delta must be applied"
	)


func test_critical_threshold_is_inclusive_at_twenty_five_percent() -> void:
	var reserve: Object = _make_reserve()
	if reserve == null:
		return
	var constants: Dictionary = _script.get_script_constant_map()
	assert_almost_eq(
		float(constants.get("FUEL_CRITICAL_THRESHOLD_PERCENT", -1.0)),
		CRITICAL_THRESHOLD_PERCENT,
		1e-6
	)
	assert_false(_as_bool(reserve.call("is_critical")), "100 % must not be critical")
	reserve.call("apply_drain", 14.99)
	assert_false(_as_bool(reserve.call("is_critical")), "Just above 25 % must not be critical")
	reserve.call("apply_drain", 0.01)
	assert_almost_eq(_as_float(reserve.call("percent_100")), CRITICAL_THRESHOLD_PERCENT, 1e-4)
	assert_true(_as_bool(reserve.call("is_critical")), "Exactly 25 % must be critical")
	reserve.call("apply_drain", 0.01)
	assert_true(_as_bool(reserve.call("is_critical")), "Below 25 % must remain critical")


func test_antimatter_reserve_public_api_is_directly_covered() -> void:
	assert_not_null(_script, "AntimatterReserve script must exist")
	if _script == null:
		return
	var instance: Variant = _script.call("new")
	if not instance is AntimatterReserve:
		fail_test("AntimatterReserve script must instantiate the typed class")
		return
	var reserve: AntimatterReserve = instance
	var drained: bool = reserve.apply_drain(1.0)
	assert_false(drained)
	assert_false(reserve.is_depleted())
	assert_almost_eq(reserve.percent(), 0.95, 1e-6)
	assert_almost_eq(reserve.percent_100(), 95.0, 1e-6)
	assert_false(reserve.is_critical())
