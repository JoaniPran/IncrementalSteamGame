extends GutTest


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


func test_constants_match_data_model_spec() -> void:
	assert_eq(AbductionPolyphonyTracker.MAX_PANIC_VOICES, 3)
	assert_eq(AbductionPolyphonyTracker.MAX_BLENDER_LAYERS, 3)
	assert_almost_eq(AbductionPolyphonyTracker.BLENDER_BURST_DURATION_SEC, 0.18, 1e-6)
	assert_almost_eq(AbductionPolyphonyTracker.MIN_VOCAL_PITCH, 0.9, 1e-6)
	assert_almost_eq(AbductionPolyphonyTracker.MAX_VOCAL_PITCH, 1.15, 1e-6)


func test_drop_new_caps_panic_voices_at_three_for_burst_of_eight_plus_entities() -> void:
	var tracker: AbductionPolyphonyTracker = AbductionPolyphonyTracker.new()

	var acquired_slots: Array[int] = []
	for i: int in range(10):
		var entity_id: StringName = StringName("burst_ent_%d" % i)
		var res: Dictionary = tracker.try_acquire_voice(entity_id, i % 3)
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

	assert_eq(tracker.get_active_voice_count(), 3)
	# Duplicate acquire for already-active entity must not consume another slot
	var dup_dict: Dictionary = tracker.try_acquire_voice(&"burst_ent_0", 0)
	assert_true(dup_dict.is_empty())
	assert_eq(tracker.get_active_voice_count(), 3)


func test_release_voice_frees_slot_for_next_entity_on_capture_or_release() -> void:
	var tracker: AbductionPolyphonyTracker = AbductionPolyphonyTracker.new()

	var r0: Dictionary = tracker.try_acquire_voice(&"ent_a", 0)
	var r1: Dictionary = tracker.try_acquire_voice(&"ent_b", 1)
	var r2: Dictionary = tracker.try_acquire_voice(&"ent_c", 2)
	assert_false(r0.is_empty())
	assert_false(r1.is_empty())
	assert_false(r2.is_empty())
	assert_eq(tracker.get_active_voice_count(), 3)

	var expected_slot: int = _as_int(r1.get("slot_index", -1))
	var freed_slot: int = tracker.release_voice(&"ent_b")
	assert_eq(freed_slot, expected_slot, "release_voice must return the freed slot_index")
	assert_eq(tracker.get_active_voice_count(), 2)

	# Releasing an untracked entity returns -1
	assert_eq(tracker.release_voice(&"ent_unknown"), -1)

	# Next entity reuses the freed slot
	var r3: Dictionary = tracker.try_acquire_voice(&"ent_d", 1)
	assert_false(r3.is_empty(), "Freed slot must be reusable after capture or release")
	assert_eq(_as_int(r3.get("slot_index", -1)), expected_slot)
	var pitch_d: float = _as_float(r3.get("pitch_scale", 0.0), 0.0)
	assert_true(pitch_d >= 0.9 and pitch_d <= 1.15)
	assert_eq(tracker.get_active_voice_count(), 3)


func test_stop_all_vocals_clears_all_slots_and_returns_stopped_events_on_pause() -> void:
	var tracker: AbductionPolyphonyTracker = AbductionPolyphonyTracker.new()

	tracker.try_acquire_voice(&"pause_a", 0)
	tracker.try_acquire_voice(&"pause_b", 1)
	tracker.try_acquire_voice(&"pause_c", 2)
	assert_eq(tracker.get_active_voice_count(), 3)

	var stopped: Array[Dictionary] = tracker.stop_all_vocals()
	assert_eq(stopped.size(), 3, "stop_all_vocals must report all 3 active voices")
	var stopped_ids: Array[StringName] = []
	for entry: Dictionary in stopped:
		var eid_var: Variant = entry.get("entity_id", &"")
		if eid_var is StringName:
			stopped_ids.append(eid_var)
		var s_idx: int = _as_int(entry.get("slot_index", -1))
		assert_true(s_idx >= 0 and s_idx < 3)
	assert_true(stopped_ids.has(&"pause_a"))
	assert_true(stopped_ids.has(&"pause_b"))
	assert_true(stopped_ids.has(&"pause_c"))

	assert_eq(tracker.get_active_voice_count(), 0)
	var second_stop: Array[Dictionary] = tracker.stop_all_vocals()
	assert_eq(second_stop.size(), 0, "Second stop_all_vocals must return empty array")

	var controller: AbductionLoopController = AbductionLoopController.new()
	var ctrl_stop: AbductionFrameEvents = controller.stop_all_vocals()
	assert_eq(ctrl_stop.vocal_stopped.size(), 0)


func test_blender_layers_capped_at_three_and_expire_after_burst_duration() -> void:
	var tracker: AbductionPolyphonyTracker = AbductionPolyphonyTracker.new()

	assert_true(tracker.try_acquire_blender_layer())
	assert_true(tracker.try_acquire_blender_layer())
	assert_true(tracker.try_acquire_blender_layer())
	assert_false(
		tracker.try_acquire_blender_layer(),
		"4th simultaneous blender layer must be dropped (MAX_BLENDER_LAYERS = 3)"
	)
	assert_eq(tracker.get_active_blender_count(), 3)

	tracker.step_timers(0.10)
	assert_eq(tracker.get_active_blender_count(), 3)

	tracker.step_timers(0.10)
	assert_eq(
		tracker.get_active_blender_count(),
		0,
		"Blender layers must expire after BLENDER_BURST_DURATION_SEC (0.18s)"
	)
	assert_true(tracker.try_acquire_blender_layer())
	assert_eq(tracker.get_active_blender_count(), 1)


func test_magnetic_tension_channel_is_independent_and_capped_at_three_drop_new() -> void:
	var tracker: AbductionPolyphonyTracker = AbductionPolyphonyTracker.new()

	# Fill organic panic voices first to prove magnetic tension is independent
	assert_false(tracker.try_acquire_voice(&"org_0", 0).is_empty())
	assert_false(tracker.try_acquire_voice(&"org_1", 1).is_empty())
	assert_false(tracker.try_acquire_voice(&"org_2", 2).is_empty())
	assert_eq(tracker.get_active_voice_count(), 3)

	var acquired_slots: Array[int] = []
	for i: int in range(6):
		var entity_id: StringName = StringName("mag_ent_%d" % i)
		var res: Dictionary = tracker.try_acquire_magnetic_tension(entity_id)
		if i < 3:
			assert_false(res.is_empty(), "First 3 entities must acquire magnetic tension slot")
			var slot_idx: int = _as_int(res.get("slot_index", -1))
			assert_true(slot_idx >= 0 and slot_idx < 3)
			assert_false(acquired_slots.has(slot_idx))
			acquired_slots.append(slot_idx)
		else:
			assert_true(res.is_empty(), "4th+ magnetic tension must be dropped under drop-new")

	assert_eq(tracker.get_active_magnetic_tension_count(), 3)
	assert_true(tracker.try_acquire_magnetic_tension(&"mag_ent_0").is_empty())
	assert_eq(tracker.get_active_magnetic_tension_count(), 3)


func test_release_and_stop_all_magnetic_tension_frees_slots() -> void:
	var tracker: AbductionPolyphonyTracker = AbductionPolyphonyTracker.new()

	var r0: Dictionary = tracker.try_acquire_magnetic_tension(&"mag_a")
	var r1: Dictionary = tracker.try_acquire_magnetic_tension(&"mag_b")
	var r2: Dictionary = tracker.try_acquire_magnetic_tension(&"mag_c")
	assert_false(r0.is_empty())
	assert_false(r1.is_empty())
	assert_false(r2.is_empty())

	var expected_slot: int = _as_int(r1.get("slot_index", -1))
	assert_eq(tracker.release_magnetic_tension(&"mag_b"), expected_slot)
	assert_eq(tracker.get_active_magnetic_tension_count(), 2)
	assert_eq(tracker.release_magnetic_tension(&"mag_unknown"), -1)

	var r3: Dictionary = tracker.try_acquire_magnetic_tension(&"mag_d")
	assert_eq(_as_int(r3.get("slot_index", -1)), expected_slot)

	var stopped: Array[Dictionary] = tracker.stop_all_magnetic_tension()
	assert_eq(stopped.size(), 3)
	assert_eq(tracker.get_active_magnetic_tension_count(), 0)
	assert_eq(tracker.stop_all_magnetic_tension().size(), 0)


func test_metallic_impact_channel_is_independent_and_expires_after_duration() -> void:
	var tracker: AbductionPolyphonyTracker = AbductionPolyphonyTracker.new()

	# Fill blender layers to prove metallic impact is independent
	assert_true(tracker.try_acquire_blender_layer())
	assert_true(tracker.try_acquire_blender_layer())
	assert_true(tracker.try_acquire_blender_layer())
	assert_eq(tracker.get_active_blender_count(), 3)

	assert_true(tracker.try_acquire_metallic_impact())
	assert_true(tracker.try_acquire_metallic_impact())
	assert_true(tracker.try_acquire_metallic_impact())
	assert_false(tracker.try_acquire_metallic_impact(), "4th metallic impact must be dropped")
	assert_eq(tracker.get_active_metallic_impact_count(), 3)

	tracker.step_timers(0.10)
	assert_eq(tracker.get_active_metallic_impact_count(), 3)

	tracker.step_timers(0.10)
	assert_eq(tracker.get_active_metallic_impact_count(), 0)
	assert_true(tracker.try_acquire_metallic_impact())
	assert_eq(tracker.get_active_metallic_impact_count(), 1)


func test_residual_capture_burst_under_250ms_respects_3_voice_drop_new_cap() -> void:
	var tracker: AbductionPolyphonyTracker = AbductionPolyphonyTracker.new()
	var elapsed: float = 0.0
	var acquired_panic: int = 0
	var acquired_blender: int = 0
	var acquired_magnetic: int = 0
	var acquired_impact: int = 0

	# 8 residual captures within 0.16s (< 0.25s window, FR-007 / SC-005)
	for i: int in range(8):
		var org_id: StringName = StringName("res_org_%d" % i)
		var inorg_id: StringName = StringName("res_inorg_%d" % i)
		if not tracker.try_acquire_voice(org_id, i % 3).is_empty():
			acquired_panic += 1
		if tracker.try_acquire_blender_layer():
			acquired_blender += 1
		if not tracker.try_acquire_magnetic_tension(inorg_id).is_empty():
			acquired_magnetic += 1
		if tracker.try_acquire_metallic_impact():
			acquired_impact += 1

		assert_lte(
			tracker.get_active_voice_count(),
			AbductionPolyphonyTracker.MAX_PANIC_VOICES,
			"Residual burst must never exceed 3 simultaneous panic voices"
		)
		assert_lte(
			tracker.get_active_blender_count(),
			AbductionPolyphonyTracker.MAX_BLENDER_LAYERS,
			"Residual burst must never exceed 3 simultaneous blender layers"
		)
		assert_lte(
			tracker.get_active_magnetic_tension_count(),
			AbductionPolyphonyTracker.MAX_PANIC_VOICES,
			"Residual burst must never exceed 3 simultaneous magnetic tension voices"
		)
		assert_lte(
			tracker.get_active_metallic_impact_count(),
			AbductionPolyphonyTracker.MAX_BLENDER_LAYERS,
			"Residual burst must never exceed 3 simultaneous metallic impacts"
		)
		tracker.step_timers(0.02)
		elapsed += 0.02

	assert_lt(elapsed, 0.25, "Burst duration must be strictly under 0.25s")
	assert_eq(acquired_panic, 3, "Drop-new policy must cap panic voices at 3 during burst")
	assert_eq(acquired_blender, 3, "Drop-new policy must cap blender layers at 3 during burst")
	assert_eq(acquired_magnetic, 3, "Drop-new policy must cap magnetic tension at 3 during burst")
	assert_eq(acquired_impact, 3, "Drop-new policy must cap metallic impacts at 3 during burst")
