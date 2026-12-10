extends GutTest

const TRACKER_SCRIPT_PATH: String = "res://src/core/simulation/abduction_polyphony_tracker.gd"


func _create_tracker() -> RefCounted:
	var exists: bool = ResourceLoader.exists(TRACKER_SCRIPT_PATH)
	assert_true(
		exists, "AbductionPolyphonyTracker script must exist at %s" % TRACKER_SCRIPT_PATH
	)
	if not exists:
		return null
	var script_res: Resource = ResourceLoader.load(TRACKER_SCRIPT_PATH)
	assert_not_null(script_res, "AbductionPolyphonyTracker script must load")
	if not (script_res is GDScript):
		return null
	var gd_script: GDScript = script_res
	var instance: Variant = gd_script.new()
	assert_true(instance is RefCounted, "AbductionPolyphonyTracker must extend RefCounted")
	if instance is RefCounted:
		return instance
	return null


func _as_int(value: Variant, fallback: int = -1) -> int:
	if value is int:
		return value
	return fallback


func _as_float(value: Variant, fallback: float = -1.0) -> float:
	if value is float:
		return value
	if value is int:
		var i_val: int = value
		return float(i_val)
	return fallback


func _as_bool(value: Variant) -> bool:
	return value is bool and value == true


func _as_dict(value: Variant) -> Dictionary:
	if value is Dictionary:
		return value
	return {}


func test_constants_match_data_model_spec() -> void:
	var tracker: RefCounted = _create_tracker()
	if tracker == null:
		return

	var script_res: Script = tracker.get_script()
	var consts: Dictionary = script_res.get_script_constant_map()
	assert_eq(_as_int(consts.get("MAX_PANIC_VOICES", -1)), 3)
	assert_eq(_as_int(consts.get("MAX_BLENDER_LAYERS", -1)), 3)
	assert_almost_eq(_as_float(consts.get("BLENDER_BURST_DURATION_SEC", -1.0)), 0.18, 1e-6)
	assert_almost_eq(_as_float(consts.get("MIN_VOCAL_PITCH", -1.0)), 0.9, 1e-6)
	assert_almost_eq(_as_float(consts.get("MAX_VOCAL_PITCH", -1.0)), 1.15, 1e-6)


func test_drop_new_caps_panic_voices_at_three_for_burst_of_eight_plus_entities() -> void:
	var tracker: RefCounted = _create_tracker()
	if tracker == null:
		return

	var acquired_slots: Array[int] = []
	for i: int in range(10):
		var entity_id: StringName = StringName("burst_ent_%d" % i)
		var res_var: Variant = tracker.call("try_acquire_voice", entity_id, i % 3)
		assert_true(res_var is Dictionary, "try_acquire_voice must return a Dictionary")
		if not (res_var is Dictionary):
			return
		var res: Dictionary = res_var
		if i < 3:
			assert_false(res.is_empty(), "First 3 entities must acquire a panic voice slot")
			var slot_idx: int = _as_int(res.get("slot_index", -1))
			var pitch: float = _as_float(res.get("pitch_scale", 0.0), 0.0)
			assert_true(slot_idx >= 0 and slot_idx < 3, "slot_index must be in 0..2")
			assert_false(acquired_slots.has(slot_idx), "Each active voice must use a unique slot")
			acquired_slots.append(slot_idx)
			assert_true(
				pitch >= 0.9 and pitch <= 1.15,
				"Vocal pitch_scale must be within [0.9, 1.15], got %s" % str(pitch)
			)
		else:
			assert_true(
				res.is_empty(),
				"Entities beyond 3 simultaneous voices must be dropped under drop-new policy"
			)

	assert_eq(_as_int(tracker.call("get_active_voice_count")), 3)
	# Duplicate acquire for already-active entity must not consume another slot
	var dup_dict: Dictionary = _as_dict(tracker.call("try_acquire_voice", &"burst_ent_0", 0))
	assert_true(dup_dict.is_empty())
	assert_eq(_as_int(tracker.call("get_active_voice_count")), 3)


func test_release_voice_frees_slot_for_next_entity_on_capture_or_release() -> void:
	var tracker: RefCounted = _create_tracker()
	if tracker == null:
		return

	var r0: Dictionary = _as_dict(tracker.call("try_acquire_voice", &"ent_a", 0))
	var r1: Dictionary = _as_dict(tracker.call("try_acquire_voice", &"ent_b", 1))
	var r2: Dictionary = _as_dict(tracker.call("try_acquire_voice", &"ent_c", 2))
	assert_false(r0.is_empty())
	assert_false(r1.is_empty())
	assert_false(r2.is_empty())
	assert_eq(_as_int(tracker.call("get_active_voice_count")), 3)

	var expected_slot: int = _as_int(r1.get("slot_index", -1))
	var freed_slot: int = _as_int(tracker.call("release_voice", &"ent_b"))
	assert_eq(freed_slot, expected_slot, "release_voice must return the freed slot_index")
	assert_eq(_as_int(tracker.call("get_active_voice_count")), 2)

	# Releasing an untracked entity returns -1
	assert_eq(_as_int(tracker.call("release_voice", &"ent_unknown")), -1)

	# Next entity reuses the freed slot
	var r3: Dictionary = _as_dict(tracker.call("try_acquire_voice", &"ent_d", 1))
	assert_false(r3.is_empty(), "Freed slot must be reusable after capture or release")
	assert_eq(_as_int(r3.get("slot_index", -1)), expected_slot)
	var pitch_d: float = _as_float(r3.get("pitch_scale", 0.0), 0.0)
	assert_true(pitch_d >= 0.9 and pitch_d <= 1.15)
	assert_eq(_as_int(tracker.call("get_active_voice_count")), 3)


func test_stop_all_vocals_clears_all_slots_and_returns_stopped_events_on_pause() -> void:
	var tracker: RefCounted = _create_tracker()
	if tracker == null:
		return

	tracker.call("try_acquire_voice", &"pause_a", 0)
	tracker.call("try_acquire_voice", &"pause_b", 1)
	tracker.call("try_acquire_voice", &"pause_c", 2)
	assert_eq(_as_int(tracker.call("get_active_voice_count")), 3)

	var stopped_var: Variant = tracker.call("stop_all_vocals")
	assert_true(stopped_var is Array, "stop_all_vocals must return Array[Dictionary]")
	if stopped_var is Array:
		var stopped: Array = stopped_var
		assert_eq(stopped.size(), 3, "stop_all_vocals must report all 3 active voices")
		var stopped_ids: Array[StringName] = []
		for entry_var: Variant in stopped:
			assert_true(entry_var is Dictionary)
			if entry_var is Dictionary:
				var entry: Dictionary = entry_var
				var eid_var: Variant = entry.get("entity_id", &"")
				if eid_var is StringName:
					stopped_ids.append(eid_var)
				var s_idx: int = _as_int(entry.get("slot_index", -1))
				assert_true(s_idx >= 0 and s_idx < 3)
		assert_true(stopped_ids.has(&"pause_a"))
		assert_true(stopped_ids.has(&"pause_b"))
		assert_true(stopped_ids.has(&"pause_c"))

	assert_eq(_as_int(tracker.call("get_active_voice_count")), 0)
	var second_var: Variant = tracker.call("stop_all_vocals")
	assert_true(second_var is Array)
	if second_var is Array:
		var second_stop: Array = second_var
		assert_eq(second_stop.size(), 0, "Second stop_all_vocals must return empty array")


func test_blender_layers_capped_at_three_and_expire_after_burst_duration() -> void:
	var tracker: RefCounted = _create_tracker()
	if tracker == null:
		return

	assert_true(_as_bool(tracker.call("try_acquire_blender_layer")))
	assert_true(_as_bool(tracker.call("try_acquire_blender_layer")))
	assert_true(_as_bool(tracker.call("try_acquire_blender_layer")))
	assert_false(
		_as_bool(tracker.call("try_acquire_blender_layer")),
		"4th simultaneous blender layer must be dropped (MAX_BLENDER_LAYERS = 3)"
	)
	assert_eq(_as_int(tracker.call("get_active_blender_count")), 3)

	tracker.call("step_timers", 0.10)
	assert_eq(_as_int(tracker.call("get_active_blender_count")), 3)

	tracker.call("step_timers", 0.10)
	assert_eq(
		_as_int(tracker.call("get_active_blender_count")),
		0,
		"Blender layers must expire after BLENDER_BURST_DURATION_SEC (0.18s)"
	)
	assert_true(_as_bool(tracker.call("try_acquire_blender_layer")))
	assert_eq(_as_int(tracker.call("get_active_blender_count")), 1)
