extends GutTest

const INCURSION_PATH: String = "res://src/core/simulation/incursion_session.gd"


func _load_incursion_script() -> Script:
	assert_true(
		ResourceLoader.exists(INCURSION_PATH),
		"IncursionSession script must exist at %s" % INCURSION_PATH
	)
	if not ResourceLoader.exists(INCURSION_PATH):
		return null
	return load(INCURSION_PATH) as Script


func _prop_float(obj: Object, prop: StringName) -> float:
	var val: Variant = obj.get(prop)
	if val is float:
		var f: float = val
		return f
	if val is int:
		var i: int = val
		return float(i)
	return -9999.0


func _prop_bool(obj: Object, prop: StringName) -> bool:
	var val: Variant = obj.get(prop)
	if val is bool:
		var b: bool = val
		return b
	return false


func _prop_string_name(obj: Object, prop: StringName) -> StringName:
	var val: Variant = obj.get(prop)
	if val is StringName:
		var sn: StringName = val
		return sn
	return &""


func _prop_vector2(obj: Object, prop: StringName) -> Vector2:
	var val: Variant = obj.get(prop)
	if val is Vector2:
		var vec: Vector2 = val
		return vec
	return Vector2.ZERO


func _prop_big_number(obj: Object, prop: StringName) -> BigNumber:
	var val: Variant = obj.get(prop)
	if val is BigNumber:
		var bn: BigNumber = val
		return bn
	return null


func test_incursion_session_zone_1_defaults_match_spec() -> void:
	var script: Script = _load_incursion_script()
	if script == null:
		return

	var session: RefCounted = script.call("create_zone_1")
	assert_not_null(session)
	assert_eq(_prop_string_name(session, &"zone_id"), &"zone_1_micro_garden")
	assert_almost_eq(_prop_float(session, &"framing_scale"), 1.0, 1e-6)
	assert_almost_eq(_prop_float(session, &"max_antimatter_seconds"), 20.0, 1e-6)
	assert_almost_eq(_prop_float(session, &"antimatter_seconds"), 20.0, 1e-6)
	assert_almost_eq(_prop_float(session, &"ufo_integrity_percent"), 100.0, 1e-6)
	assert_eq(_prop_vector2(session, &"ufo_spawn_anchor"), Vector2(960.0, 140.0))
	assert_false(_prop_bool(session, &"tractor_beam_active"))
	assert_false(_prop_bool(session, &"is_finished"))

	var biomass: BigNumber = _prop_big_number(session, &"pending_biomass")
	var scrap: BigNumber = _prop_big_number(session, &"pending_scrap")
	assert_not_null(biomass)
	assert_not_null(scrap)
	assert_true(biomass.eq(BigNumber.zero()))
	assert_true(scrap.eq(BigNumber.zero()))


func test_incursion_session_antimatter_tick_clamps_and_finishes_at_zero() -> void:
	var script: Script = _load_incursion_script()
	if script == null:
		return

	var session: RefCounted = script.call("create_zone_1")
	session.call("set_tractor_beam_active", true)
	assert_true(_prop_bool(session, &"tractor_beam_active"))

	session.call("apply_antimatter_tick", 5.0)
	assert_almost_eq(_prop_float(session, &"antimatter_seconds"), 15.0, 1e-6)
	assert_false(_prop_bool(session, &"is_finished"))

	session.call("apply_antimatter_tick", -3.0)
	assert_almost_eq(_prop_float(session, &"antimatter_seconds"), 15.0, 1e-6)

	session.call("apply_antimatter_tick", 25.0)
	assert_almost_eq(_prop_float(session, &"antimatter_seconds"), 0.0, 1e-6)
	assert_true(_prop_bool(session, &"is_finished"))
	assert_false(_prop_bool(session, &"tractor_beam_active"))


func test_incursion_session_integrity_loot_finish_and_duplicate_state() -> void:
	var script: Script = _load_incursion_script()
	if script == null:
		return

	var session: RefCounted = script.call("create_zone_1")
	session.call("set_ufo_integrity", 150.0)
	assert_almost_eq(_prop_float(session, &"ufo_integrity_percent"), 100.0, 1e-6)
	session.call("set_ufo_integrity", -10.0)
	assert_almost_eq(_prop_float(session, &"ufo_integrity_percent"), 0.0, 1e-6)
	session.call("set_ufo_integrity", 72.5)
	assert_almost_eq(_prop_float(session, &"ufo_integrity_percent"), 72.5, 1e-6)

	session.call(
		"add_pending_loot", BigNumber.from_non_negative(12.0), BigNumber.from_non_negative(4.0)
	)
	assert_true(_prop_big_number(session, &"pending_biomass").eq(BigNumber.from_non_negative(12.0)))
	assert_true(_prop_big_number(session, &"pending_scrap").eq(BigNumber.from_non_negative(4.0)))

	var copy: RefCounted = session.call("duplicate_state")
	assert_not_null(copy)
	assert_eq(_prop_string_name(copy, &"zone_id"), _prop_string_name(session, &"zone_id"))
	assert_almost_eq(_prop_float(copy, &"ufo_integrity_percent"), 72.5, 1e-6)

	session.call("finish")
	assert_true(_prop_bool(session, &"is_finished"))
	assert_false(_prop_bool(copy, &"is_finished"), "Duplicate must be independent of original")

	session.call("set_tractor_beam_active", true)
	assert_false(_prop_bool(session, &"tractor_beam_active"))
	session.call(
		"add_pending_loot", BigNumber.from_non_negative(5.0), BigNumber.from_non_negative(5.0)
	)
	assert_true(_prop_big_number(session, &"pending_biomass").eq(BigNumber.from_non_negative(12.0)))
