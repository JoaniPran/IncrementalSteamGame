# gdlint:disable=max-public-methods,max-file-lines
extends GutTest


func _reserve(session: IncursionSession) -> Object:
	var value: Variant = session.get("antimatter")
	if value is Object:
		return value
	return null


func _remaining_seconds(session: IncursionSession) -> BigNumber:
	var reserve: Object = _reserve(session)
	assert_not_null(reserve, "IncursionSession must compose an AntimatterReserve")
	if reserve == null:
		return BigNumber.zero()
	var value: Variant = reserve.get("remaining_seconds")
	if value is BigNumber:
		return value
	assert_true(false, "AntimatterReserve must expose remaining_seconds as BigNumber")
	return BigNumber.zero()


func _max_seconds(session: IncursionSession) -> BigNumber:
	var reserve: Object = _reserve(session)
	assert_not_null(reserve, "IncursionSession must compose an AntimatterReserve")
	if reserve == null:
		return BigNumber.zero()
	var value: Variant = reserve.get("max_seconds")
	if value is BigNumber:
		return value
	assert_true(false, "AntimatterReserve must expose max_seconds as BigNumber")
	return BigNumber.zero()


func test_incursion_session_zone_1_defaults_match_spec() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	assert_not_null(session)
	assert_eq(session.zone_id, &"zone_1_micro_garden")
	assert_almost_eq(session.framing_scale, 1.0, 1e-6)
	assert_true(_max_seconds(session).eq(BigNumber.from_non_negative(20.0)))
	assert_true(_remaining_seconds(session).eq(BigNumber.from_non_negative(20.0)))
	assert_almost_eq(session.ufo_integrity_percent, 100.0, 1e-6)
	assert_eq(session.ufo_spawn_anchor, Vector2(960.0, 140.0))
	assert_false(session.tractor_beam_active)
	assert_false(session.is_finished)
	assert_true(session.pending_biomass.eq(BigNumber.zero()))
	assert_true(session.pending_scrap.eq(BigNumber.zero()))


func test_incursion_session_antimatter_tick_clamps_and_finishes_at_zero() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	session.set_tractor_beam_active(true)
	assert_true(session.tractor_beam_active)

	session.apply_antimatter_tick(5.0)
	assert_true(_remaining_seconds(session).eq(BigNumber.from_non_negative(15.0)))
	assert_false(session.is_finished)

	session.apply_antimatter_tick(-3.0)
	assert_true(_remaining_seconds(session).eq(BigNumber.from_non_negative(15.0)))

	session.apply_antimatter_tick(25.0)
	assert_true(_remaining_seconds(session).is_zero())
	assert_true(session.is_finished)
	assert_false(session.tractor_beam_active)


func test_incursion_session_integrity_loot_finish_and_duplicate_state() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	session.set_ufo_integrity(150.0)
	assert_almost_eq(session.ufo_integrity_percent, 100.0, 1e-6)
	session.set_ufo_integrity(-10.0)
	assert_almost_eq(session.ufo_integrity_percent, 0.0, 1e-6)
	session.set_ufo_integrity(72.5)
	assert_almost_eq(session.ufo_integrity_percent, 72.5, 1e-6)

	session.add_pending_loot(BigNumber.from_non_negative(12.0), BigNumber.from_non_negative(4.0))
	assert_true(session.pending_biomass.eq(BigNumber.from_non_negative(12.0)))
	assert_true(session.pending_scrap.eq(BigNumber.from_non_negative(4.0)))

	var copy: IncursionSession = session.duplicate_state()
	assert_not_null(copy)
	assert_eq(copy.zone_id, session.zone_id)
	assert_almost_eq(copy.ufo_integrity_percent, 72.5, 1e-6)

	session.finish()
	assert_true(session.is_finished)
	assert_false(copy.is_finished, "Duplicate must be independent of original")

	session.set_tractor_beam_active(true)
	assert_false(session.tractor_beam_active)
	session.add_pending_loot(BigNumber.from_non_negative(5.0), BigNumber.from_non_negative(5.0))
	assert_true(session.pending_biomass.eq(BigNumber.from_non_negative(12.0)))


func test_incursion_session_step_frame_integrates_tractor_beam_and_releases_entities() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	assert_true(session.has_method("step_frame"), "IncursionSession must implement step_frame()")
	assert_true(session.has_method("set_paused"), "IncursionSession must implement set_paused()")
	assert_not_null(session.beam_state, "IncursionSession must expose beam_state")
	if not session.has_method("step_frame") or session.get("beam_state") == null:
		return

	var beam: TractorBeamState = session.beam_state
	var mouse_pos: Vector2 = session.ufo_spawn_anchor

	# Clear require_fresh_press, then activate beam
	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, mouse_pos, Vector2.ZERO, false)
	assert_false(session.tractor_beam_active)

	@warning_ignore("return_value_discarded")
	session.step_frame(0.1, mouse_pos, Vector2.ZERO, true)
	assert_true(session.tractor_beam_active)
	assert_true(beam.is_suction_enabled())

	var detected: Array[StringName] = [&"cow_a", &"cow_b"]
	beam.register_detected_entities(detected)
	var released: Array[StringName] = session.step_frame(0.016, mouse_pos, Vector2.ZERO, false)
	assert_eq(released.size(), 2)
	assert_true(released.has(&"cow_a"))
	assert_true(released.has(&"cow_b"))
	assert_false(session.tractor_beam_active)


func test_incursion_session_pause_antimatter_zero_and_integrity_zero_force_beam_off() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	assert_true(session.has_method("step_frame"), "IncursionSession must implement step_frame()")
	assert_true(session.has_method("set_paused"), "IncursionSession must implement set_paused()")
	if not session.has_method("step_frame") or not session.has_method("set_paused"):
		return

	var beam: TractorBeamState = session.beam_state
	var mouse_pos: Vector2 = session.ufo_spawn_anchor

	# Activate beam and capture an entity
	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, mouse_pos, Vector2.ZERO, false)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.1, mouse_pos, Vector2.ZERO, true)
	var pause_detected: Array[StringName] = [&"cow_pause"]
	beam.register_detected_entities(pause_detected)
	assert_true(session.tractor_beam_active)

	# Pausing forces beam OFF and returns released entities
	var pause_released: Array[StringName] = session.set_paused(true)
	assert_true(session.is_paused)
	assert_false(session.tractor_beam_active)
	assert_true(pause_released.has(&"cow_pause"))

	# Stepping while paused keeps beam OFF even with beam_held == true
	session.call("step_frame", 0.1, mouse_pos, Vector2.ZERO, true)
	assert_false(session.tractor_beam_active)

	# Unpausing still requires fresh press
	session.call("set_paused", false)
	session.call("step_frame", 0.05, mouse_pos, Vector2.ZERO, true)
	assert_false(session.tractor_beam_active)

	# Fresh press re-activates; antimatter == 0 forces beam OFF
	session.call("step_frame", 0.016, mouse_pos, Vector2.ZERO, false)
	session.call("step_frame", 0.1, mouse_pos, Vector2.ZERO, true)
	assert_true(session.tractor_beam_active)
	session.apply_antimatter_tick(25.0)
	assert_true(_remaining_seconds(session).is_zero())
	assert_false(session.tractor_beam_active)

	# New session: integrity == 0 forces beam OFF
	var session2: IncursionSession = IncursionSession.create_zone_1()
	session2.call("step_frame", 0.016, mouse_pos, Vector2.ZERO, false)
	session2.call("step_frame", 0.1, mouse_pos, Vector2.ZERO, true)
	assert_true(session2.tractor_beam_active)
	session2.set_ufo_integrity(0.0)
	session2.call("step_frame", 0.016, mouse_pos, Vector2.ZERO, true)
	assert_false(session2.tractor_beam_active)


func test_incursion_session_step_frame_integrates_ufo_flight_pause_finish_and_params() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var flight: UfoFlightState = session.flight_state
	assert_not_null(flight, "IncursionSession must expose flight_state for US2")
	assert_true(
		session.has_method("set_ufo_tilt_angle"),
		"IncursionSession must implement set_ufo_tilt_angle()"
	)
	assert_true(
		session.has_method("set_framing_scale"),
		"IncursionSession must implement set_framing_scale()"
	)
	if (
		flight == null
		or not session.has_method("set_ufo_tilt_angle")
		or not session.has_method("set_framing_scale")
	):
		return

	# Active flight moves UFO toward cursor
	var start_pos: Vector2 = flight.position
	var target_pos: Vector2 = Vector2(1300.0, 320.0)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.05, target_pos, Vector2.ZERO, false)
	var moved_pos: Vector2 = flight.position
	var active_vel: Vector2 = flight.velocity
	assert_gt(moved_pos.x, start_pos.x, "UFO must move toward cursor during active incursion")
	assert_gt(active_vel.length_squared(), 0.0, "UFO must carry velocity during active flight")

	# Pause freezes position, velocity and tilt exactly — WITHOUT zeroing velocity (G3)
	@warning_ignore("return_value_discarded")
	session.set_paused(true)
	var paused_pos: Vector2 = flight.position
	var paused_tilt: float = flight.tilt_angle_rad
	assert_eq(flight.velocity, active_vel, "Pause must freeze velocity, not zero it (G3)")
	@warning_ignore("return_value_discarded")
	session.step_frame(0.05, Vector2(300.0, 200.0), Vector2(1.0, 0.0), false)
	assert_eq(flight.position, paused_pos, "Position must freeze while paused")
	assert_eq(flight.velocity, active_vel, "Velocity must stay frozen while paused")
	assert_almost_eq(flight.tilt_angle_rad, paused_tilt, 1e-6, "Tilt must freeze while paused")

	# Unpause and update tilt_angle_rad and framing_scale
	@warning_ignore("return_value_discarded")
	session.set_paused(false)
	session.call("set_ufo_tilt_angle", 0.25)
	assert_almost_eq(flight.tilt_angle_rad, 0.25, 1e-6)
	session.call("set_framing_scale", 0.5)
	assert_almost_eq(flight.framing_scale, 0.5, 1e-6)
	assert_almost_eq(session.framing_scale, 0.5, 1e-6)

	# Finishing round freezes position and velocity
	session.finish()
	var finished_pos: Vector2 = flight.position
	@warning_ignore("return_value_discarded")
	session.step_frame(0.05, Vector2(400.0, 200.0), Vector2(-1.0, 0.0), false)
	assert_eq(flight.position, finished_pos, "Position must freeze after round finishes")
	assert_eq(flight.velocity, Vector2.ZERO, "Velocity must be zero after round finishes")


func test_us1_session_credits_pending_biomass_events_and_streak_on_capture() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var raw_controller: Variant = session.get("abduction_controller")
	assert_true(raw_controller != null, "IncursionSession must expose abduction_controller for US1")
	assert_true(
		session.has_method("get_last_abduction_events"),
		"IncursionSession must implement get_last_abduction_events() for US1"
	)
	if raw_controller == null or not session.has_method("get_last_abduction_events"):
		return
	if not (raw_controller is RefCounted):
		return
	var controller: RefCounted = raw_controller

	var mouse_pos: Vector2 = session.ufo_spawn_anchor
	# Clear fresh press and activate beam
	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, mouse_pos, Vector2.ZERO, false)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.1, mouse_pos, Vector2.ZERO, true)
	assert_true(session.tractor_beam_active)

	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.species_id = &"cow_large"
	cfg.species_category = EntitySpeciesConfig.SpeciesCategory.LIVESTOCK
	cfg.is_organic = true
	cfg.base_biomass = BigNumber.from_non_negative(25.0)
	cfg.size_multiplier = 2.0
	cfg.weight_ratio = 1.0

	var entity: TerrainEntityState = TerrainEntityState.new()
	entity.reset(&"cow_session_01", cfg, mouse_pos + Vector2(0.0, 10.0), 820.0, 96.0, 1824.0, 1.0)
	entity.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.call("register_entity", entity)

	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, mouse_pos, Vector2.ZERO, true)

	assert_true(
		session.pending_biomass.eq(BigNumber.from_non_negative(50.0)),
		"Hatch capture must credit BaseBiomass * SizeMultiplier * MetabolismMultiplier to pending_biomass"
	)
	var raw_events: Variant = session.call("get_last_abduction_events")
	assert_true(raw_events is AbductionFrameEvents)
	if raw_events is AbductionFrameEvents:
		var events: AbductionFrameEvents = raw_events
		assert_eq(events.captured_events.size(), 1)
		assert_eq(events.blender_bursts.size(), 1)

	var raw_streak: Variant = controller.get("manual_streak")
	assert_true(raw_streak is int)
	if raw_streak is int:
		var streak: int = raw_streak
		assert_eq(streak, 1, "Hatch capture must increment manual_streak in IncursionSession")


func test_us2_vocal_trigger_above_10px_stop_on_release_capture_and_freeze_on_pause() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var controller: AbductionLoopController = session.abduction_controller
	var mouse_pos: Vector2 = session.ufo_spawn_anchor

	# Clear fresh press and activate tractor beam
	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, mouse_pos, Vector2.ZERO, false)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.1, mouse_pos, Vector2.ZERO, true)
	assert_true(session.tractor_beam_active)

	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.species_id = &"cow_large"
	cfg.species_category = EntitySpeciesConfig.SpeciesCategory.LIVESTOCK
	cfg.is_organic = true
	cfg.base_biomass = BigNumber.from_non_negative(25.0)
	cfg.size_multiplier = 2.0
	cfg.weight_ratio = 1.0

	# Place entity in ABDUCTING state 12 px above ground_y (exceeds 10 px threshold)
	var entity: TerrainEntityState = TerrainEntityState.new()
	entity.reset(&"cow_vocal_01", cfg, Vector2(mouse_pos.x, 820.0 - 12.0), 820.0, 96.0, 1824.0, 1.0)
	entity.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.register_entity(entity)

	@warning_ignore("return_value_discarded")
	session.step_frame(0.05, mouse_pos, Vector2.ZERO, true)
	var events: AbductionFrameEvents = session.get_last_abduction_events()
	assert_eq(
		events.vocal_started.size(),
		1,
		"Entity exceeding 10 px above ground_y in ABDUCTING must trigger vocal_started"
	)
	if events.vocal_started.size() == 1:
		var started: Dictionary = events.vocal_started[0]
		var started_id: Variant = started.get("entity_id", &"")
		assert_true(started_id is StringName)
		if started_id is StringName:
			var entity_id_val: StringName = started_id
			assert_eq(entity_id_val, &"cow_vocal_01")
		var slot_var: Variant = started.get("slot_index", -1)
		assert_true(slot_var is int)
		if slot_var is int:
			var slot_idx: int = slot_var
			assert_true(slot_idx >= 0 and slot_idx < 3)
		var pitch_var: Variant = started.get("pitch_scale", 0.0)
		assert_true(pitch_var is float)
		if pitch_var is float:
			var pitch_val: float = pitch_var
			assert_true(pitch_val >= 0.9 and pitch_val <= 1.15)
	assert_gt(entity.panic_phase_rad, 0.0, "ABDUCTING entity must advance panic_phase_rad")
	assert_true(
		absf(entity.visual_rotation_rad) <= deg_to_rad(15.0) + 1e-4,
		"Pendulum oscillation must stay within -15..+15 deg"
	)

	# Pause must immediately stop active vocals and freeze oscillation/motion
	@warning_ignore("return_value_discarded")
	session.set_paused(true)
	var pause_events: AbductionFrameEvents = session.get_last_abduction_events()
	assert_eq(
		pause_events.vocal_stopped.size(),
		1,
		"set_paused(true) must immediately emit vocal_stopped for active voices"
	)
	var frozen_phase: float = entity.panic_phase_rad
	var frozen_rot: float = entity.visual_rotation_rad
	var frozen_pos: Vector2 = entity.position
	@warning_ignore("return_value_discarded")
	session.step_frame(0.05, mouse_pos, Vector2.ZERO, true)
	assert_almost_eq(entity.panic_phase_rad, frozen_phase, 1e-6)
	assert_almost_eq(entity.visual_rotation_rad, frozen_rot, 1e-6)
	assert_eq(entity.position, frozen_pos)

	# Resume, re-activate beam, trigger vocal, then capture at hatch -> vocal_stopped
	@warning_ignore("return_value_discarded")
	session.set_paused(false)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, mouse_pos, Vector2.ZERO, false)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.1, mouse_pos, Vector2.ZERO, true)
	entity.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	entity.position = Vector2(mouse_pos.x, 820.0 - 15.0)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.05, mouse_pos, Vector2.ZERO, true)
	assert_gte(entity.active_voice_slot, 0)

	# Move to hatch for capture
	entity.position = mouse_pos + Vector2(0.0, 10.0)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, mouse_pos, Vector2.ZERO, true)
	var cap_events: AbductionFrameEvents = session.get_last_abduction_events()
	assert_eq(cap_events.captured_events.size(), 1)
	assert_eq(
		cap_events.vocal_stopped.size(), 1, "Hatch capture must immediately stop active vocal"
	)


func test_incursion_session_antimatter_composition_and_tick_delegation() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var reserve: Object = _reserve(session)
	assert_not_null(reserve, "IncursionSession.antimatter must exist")
	if reserve == null:
		return
	assert_true(reserve.has_method("apply_drain"))
	assert_true(_remaining_seconds(session).eq(BigNumber.from_non_negative(20.0)))

	session.apply_antimatter_tick(5.0)
	assert_true(_remaining_seconds(session).eq(BigNumber.from_non_negative(15.0)))
	assert_false(session.is_finished)

	session.apply_antimatter_tick(25.0)
	assert_true(_remaining_seconds(session).is_zero())
	assert_true(session.is_finished)


func test_incursion_session_pause_freezes_delegated_antimatter_reserve() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	session.apply_antimatter_tick(4.0)
	var frozen: BigNumber = _remaining_seconds(session).add(BigNumber.zero())

	@warning_ignore("return_value_discarded")
	session.set_paused(true)
	assert_true(session.is_paused)
	session.apply_antimatter_tick(5.0)
	assert_true(
		_remaining_seconds(session).eq(frozen), "apply_antimatter_tick must not drain while paused"
	)

	@warning_ignore("return_value_discarded")
	session.set_paused(false)
	session.apply_antimatter_tick(1.0)
	assert_true(
		_remaining_seconds(session).eq(frozen.sub_clamped(BigNumber.from_non_negative(1.0))),
		"Resuming must not apply delta accumulated while paused"
	)


func test_incursion_session_duplicate_antimatter_is_independent() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	session.apply_antimatter_tick(5.0)
	var copy: IncursionSession = session.duplicate_state()
	assert_not_null(_reserve(copy), "Duplicate must compose its own AntimatterReserve")
	if _reserve(copy) == null:
		return
	assert_true(_remaining_seconds(copy).eq(BigNumber.from_non_negative(15.0)))

	session.apply_antimatter_tick(3.0)
	assert_true(_remaining_seconds(session).eq(BigNumber.from_non_negative(12.0)))
	assert_true(
		_remaining_seconds(copy).eq(BigNumber.from_non_negative(15.0)),
		"Duplicate AntimatterReserve must not share state with the original"
	)


func test_incursion_session_removed_duplicate_antimatter_sources() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	assert_true(
		session.get("antimatter_seconds") == null,
		"IncursionSession must not keep the duplicate antimatter_seconds source"
	)
	assert_true(
		session.get("max_antimatter_seconds") == null,
		"IncursionSession must not keep the duplicate max_antimatter_seconds source"
	)


func _make_abducting_entity(
	session: IncursionSession, entity_id: StringName, position: Vector2
) -> TerrainEntityState:
	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.species_id = &"cow_large"
	cfg.species_category = EntitySpeciesConfig.SpeciesCategory.LIVESTOCK
	cfg.is_organic = true
	cfg.base_biomass = BigNumber.from_non_negative(25.0)
	cfg.size_multiplier = 2.0
	cfg.weight_ratio = 1.0
	var entity: TerrainEntityState = TerrainEntityState.new()
	entity.reset(entity_id, cfg, position, 820.0, 96.0, 1824.0, 1.0)
	entity.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	session.abduction_controller.register_entity(entity)
	return entity


func test_us2_finish_reason_retreat_fields_and_duration_contract() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	assert_eq(
		int(IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA),
		0,
		"FinishReason.AGOTAMIENTO_ANTIMATERIA must be the zero-valued enum entry"
	)
	assert_true(
		IncursionSession.RETREAT_DURATION_SECONDS > 0.0,
		"RETREAT_DURATION_SECONDS must be a positive parameterized duration"
	)
	assert_false(session.is_retreating, "is_retreating must default to false")
	assert_false(session.is_invulnerable, "is_invulnerable must default to false")
	assert_almost_eq(session.retreat_progress, 0.0, 1e-6, "retreat_progress must default to 0.0")


func test_us2_finish_antimatter_forces_beam_off_stops_vocals_and_invulnerability() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var mouse_pos: Vector2 = session.ufo_spawn_anchor

	# Activate beam and acquire a vocal so finish() has something to stop.
	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, mouse_pos, Vector2.ZERO, false)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.1, mouse_pos, Vector2.ZERO, true)
	assert_true(session.beam_state.is_suction_enabled(), "Beam should be enabled before finish()")

	var entity: TerrainEntityState = _make_abducting_entity(
		session, &"cow_finish_01", Vector2(mouse_pos.x, 820.0 - 12.0)
	)
	var voice: Dictionary = session.abduction_controller.polyphony.try_acquire_voice(
		entity.entity_id, entity.config.species_category
	)
	assert_false(voice.is_empty(), "Setup must acquire an active vocal before finish()")
	var voice_slot: Variant = voice.get("slot_index", -1)
	if voice_slot is int:
		entity.active_voice_slot = voice_slot
	session.add_pending_loot(BigNumber.from_non_negative(7.0), BigNumber.from_non_negative(3.0))
	session.flight_state.velocity = Vector2(120.0, -40.0)

	session.finish(IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA)

	assert_true(session.is_finished, "finish() must set is_finished")
	assert_eq(
		session.finish_reason,
		IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA,
		"finish() must record the typed reason"
	)
	assert_true(session.is_retreating, "finish() must start the retreat sequence")
	assert_true(session.is_invulnerable, "finish() must enable invulnerability")
	assert_false(
		session.beam_state.is_suction_enabled(), "finish() must force the tractor beam off"
	)
	assert_false(session.tractor_beam_active, "finish() must clear tractor_beam_active")
	assert_eq(session.flight_state.velocity, Vector2.ZERO, "finish() must zero flight velocity")
	assert_eq(
		session.abduction_controller.polyphony.get_active_voice_count(),
		0,
		"finish() must stop all active vocals"
	)
	assert_true(
		session.pending_biomass.eq(BigNumber.from_non_negative(7.0)),
		"finish() must not alter already-credited pending biomass"
	)


func test_us2_step_retreat_clamps_and_sanitizes_invalid_delta() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	session.finish(IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA)
	assert_almost_eq(session.retreat_progress, 0.0, 1e-6)

	session.step_retreat(IncursionSession.RETREAT_DURATION_SECONDS * 0.5)
	assert_almost_eq(session.retreat_progress, 0.5, 1e-5, "step_retreat must advance linearly")

	var frozen: float = session.retreat_progress
	session.step_retreat(-0.5)
	assert_almost_eq(session.retreat_progress, frozen, 1e-6, "negative delta must be ignored")
	session.step_retreat(NAN)
	assert_almost_eq(session.retreat_progress, frozen, 1e-6, "NaN delta must be ignored")
	session.step_retreat(INF)
	assert_almost_eq(session.retreat_progress, frozen, 1e-6, "INF delta must be ignored")

	session.step_retreat(IncursionSession.RETREAT_DURATION_SECONDS * 10.0)
	assert_almost_eq(session.retreat_progress, 1.0, 1e-6, "step_retreat must clamp at 1.0")
	session.step_retreat(IncursionSession.RETREAT_DURATION_SECONDS)
	assert_almost_eq(session.retreat_progress, 1.0, 1e-6, "step_retreat must stay clamped at 1.0")


func test_us2_step_frame_after_finish_releases_abducting_without_crediting_loot() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var mouse_pos: Vector2 = session.ufo_spawn_anchor

	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, mouse_pos, Vector2.ZERO, false)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.1, mouse_pos, Vector2.ZERO, true)
	var entity: TerrainEntityState = _make_abducting_entity(
		session, &"cow_release_01", Vector2(mouse_pos.x, 820.0 - 40.0)
	)
	var biomass_before: BigNumber = session.pending_biomass.add(BigNumber.zero())
	var scrap_before: BigNumber = session.pending_scrap.add(BigNumber.zero())

	session.finish(IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA)
	var released: Array[StringName] = session.step_frame(0.016, mouse_pos, Vector2.ZERO, true)

	assert_eq(
		entity.cycle_state,
		TerrainEntityState.CycleState.FREE_FALL,
		"ABDUCTING entities must be released to FREE_FALL after finish()"
	)
	assert_true(released.has(&"cow_release_01"), "Released entity id must be returned")
	assert_false(
		session.beam_state.is_suction_enabled(),
		"step_frame must keep the beam force_off after finish()"
	)
	assert_true(
		session.pending_biomass.eq(biomass_before), "Released prey must not credit pending biomass"
	)
	assert_true(
		session.pending_scrap.eq(scrap_before), "Released prey must not credit pending scrap"
	)
	assert_false(
		session.get_last_abduction_events().captured_events.size() > 0,
		"No capture events may occur after finish()"
	)


func test_us2_duplicate_state_copies_finish_and_retreat_fields_independently() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	session.finish(IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA)
	session.step_retreat(IncursionSession.RETREAT_DURATION_SECONDS * 0.25)

	var copy: IncursionSession = session.duplicate_state()
	assert_true(copy.is_finished, "duplicate_state must copy is_finished")
	assert_eq(
		copy.finish_reason,
		IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA,
		"duplicate_state must copy finish_reason"
	)
	assert_true(copy.is_retreating, "duplicate_state must copy is_retreating")
	assert_true(copy.is_invulnerable, "duplicate_state must copy is_invulnerable")
	assert_almost_eq(
		copy.retreat_progress,
		session.retreat_progress,
		1e-6,
		"duplicate_state must copy retreat_progress"
	)

	session.step_retreat(IncursionSession.RETREAT_DURATION_SECONDS)
	assert_true(
		not is_equal_approx(copy.retreat_progress, session.retreat_progress),
		"Duplicate retreat progress must be independent from the original"
	)


func test_us2_pause_freezes_beam_pendulum_without_reset() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var beam: TractorBeamState = session.beam_state
	var pendulum: BeamPendulumState = beam.pendulum
	assert_not_null(pendulum, "TractorBeamState must compose a BeamPendulumState (G3)")
	if pendulum == null:
		return

	# Give the pendulum a known non-zero angle, then pause and step a frame.
	pendulum.angle_rad = 0.1
	pendulum.angular_velocity_rad_per_s = -1.5
	@warning_ignore("return_value_discarded")
	session.set_paused(true)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.1, session.ufo_spawn_anchor, Vector2.ZERO, true)

	assert_almost_eq(
		pendulum.angle_rad,
		0.1,
		1e-9,
		"set_paused(true) must freeze the pendulum without resetting it (G3)"
	)
	assert_almost_eq(
		pendulum.angular_velocity_rad_per_s,
		-1.5,
		1e-9,
		"set_paused(true) must freeze pendulum omega without resetting it (G3)"
	)


func test_us2_retreat_levels_hull_tilt_to_zero() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var flight: UfoFlightState = session.flight_state

	session.set_ufo_tilt_angle(0.3)
	flight.velocity = Vector2(120.0, -40.0)
	assert_almost_eq(flight.tilt_angle_rad, 0.3, 1e-6)

	session.finish(IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA)
	assert_eq(flight.velocity, Vector2.ZERO, "finish() must zero velocity (G4)")

	for _i: int in range(6):
		session.step_retreat(0.25)

	assert_almost_eq(flight.tilt_angle_rad, 0.0, 1e-2, "retreat must level hull tilt toward 0 (G4)")


func test_us2_retreat_levels_beam_pendulum_to_zero() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var beam: TractorBeamState = session.beam_state
	var pendulum: BeamPendulumState = beam.pendulum
	assert_not_null(pendulum, "TractorBeamState must compose a BeamPendulumState (G4)")
	if pendulum == null:
		return

	pendulum.angle_rad = 0.12
	pendulum.angular_velocity_rad_per_s = -2.0

	session.finish(IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA)
	for _i: int in range(6):
		session.step_retreat(0.25)

	assert_almost_eq(
		pendulum.angle_rad, 0.0, 1e-2, "retreat must level the beam pendulum toward 0 (G4)"
	)


func test_us2_new_incursion_resets_velocity_tilt_and_pendulum() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var flight: UfoFlightState = session.flight_state
	var beam: TractorBeamState = session.beam_state
	var pendulum: BeamPendulumState = beam.pendulum
	assert_not_null(pendulum, "TractorBeamState must compose a BeamPendulumState (G5)")
	if pendulum == null:
		return

	assert_eq(flight.velocity, Vector2.ZERO, "new incursion must start with velocity 0 (G5)")
	assert_almost_eq(flight.tilt_angle_rad, 0.0, 1e-6, "new incursion must start with tilt 0 (G5)")
	assert_almost_eq(pendulum.angle_rad, 0.0, 1e-6, "new incursion must reset pendulum angle (G5)")
	assert_almost_eq(
		pendulum.angular_velocity_rad_per_s,
		0.0,
		1e-6,
		"new incursion must reset pendulum omega (G5)"
	)


func test_us2_pause_during_retreat_freezes_without_leveling_or_ascent() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var flight: UfoFlightState = session.flight_state

	session.set_ufo_tilt_angle(0.3)
	session.finish(IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA)
	assert_almost_eq(session.retreat_progress, 0.0, 1e-6)

	@warning_ignore("return_value_discarded")
	session.set_paused(true)
	var frozen_tilt: float = flight.tilt_angle_rad
	var frozen_progress: float = session.retreat_progress
	session.step_retreat(0.5)

	assert_almost_eq(
		session.retreat_progress,
		frozen_progress,
		1e-6,
		"step_retreat must not advance ascent while paused (G3)"
	)
	assert_almost_eq(
		flight.tilt_angle_rad,
		frozen_tilt,
		1e-6,
		"step_retreat must not level hull tilt while paused (G3)"
	)


func test_inorganic_spawn_controller_lifecycle_in_session() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	assert_not_null(session.inorganic_spawn_controller)
	assert_eq(session.consume_pending_inorganic_spawns(), 0)

	# Step 5.0s (default respawn interval) -> 1 spawn
	# Note: step_flight_and_beam clamps dt to MAX_FRAME_DELTA,
	# so step in 0.5s increments or configure faster interval
	var catalog: InorganicZoneCatalog = InorganicZoneCatalog.new()
	catalog.respawn_interval_seconds = 0.2
	catalog.max_simultaneous_inorganics = 2
	session.configure_inorganic_spawner(catalog)

	@warning_ignore("return_value_discarded")
	session.step_frame(0.25, Vector2.ZERO, Vector2.ZERO, false)
	assert_eq(session.consume_pending_inorganic_spawns(), 1)
	assert_eq(session.inorganic_spawn_controller.active_inorganic_count, 1)

	# Paused freezes spawning
	@warning_ignore("return_value_discarded")
	session.set_paused(true)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.25, Vector2.ZERO, Vector2.ZERO, false)
	assert_eq(session.consume_pending_inorganic_spawns(), 0)
	@warning_ignore("return_value_discarded")
	session.set_paused(false)

	# Release capture slot
	session.notify_inorganic_processed()
	assert_eq(session.inorganic_spawn_controller.active_inorganic_count, 0)

	# Finish stops spawning
	session.finish(IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.25, Vector2.ZERO, Vector2.ZERO, false)
	assert_eq(session.consume_pending_inorganic_spawns(), 0)


func _make_us3_inorganic_config(
	id_val: StringName,
	base_scrap_val: float = 15.0,
	weight_val: float = 1.0,
	size_mult: float = 1.0
) -> EntitySpeciesConfig:
	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.species_id = id_val
	cfg.kind = EntitySpeciesConfig.EntityKind.INORGANIC
	cfg.is_organic = false
	cfg.effective_mass = BigNumber.from_non_negative(weight_val)
	cfg.scrap_base = BigNumber.from_non_negative(base_scrap_val)
	cfg.size_multiplier = size_mult
	return cfg


func test_us3_inorganic_capture_credits_scrap_resets_streak_no_antimatter_regen() -> void:
	var session: IncursionSession = IncursionSession.new(
		&"zone_1", 1.0, 45.0, Vector2(960.0, 200.0)
	)
	var antimatter_before: String = session.antimatter.remaining_seconds.format_display()
	session.abduction_controller.manual_streak = 4
	session.abduction_controller.params.active_inorganic_bonuses = 2.0
	# Deploy beam (release fresh press first)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, Vector2(960.0, 200.0), Vector2.ZERO, false)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.25, Vector2(960.0, 200.0), Vector2.ZERO, true)

	var cfg: EntitySpeciesConfig = _make_us3_inorganic_config(&"scrap_car_01", 15.0, 1.0, 1.0)
	var ent: TerrainEntityState = TerrainEntityState.new()
	ent.reset(&"scrap_car_01_1", cfg, session.flight_state.position, 820.0, 800.0, 1100.0, 1.0)
	ent.position = session.flight_state.position
	ent.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	session.abduction_controller.register_entity(ent)

	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, Vector2(960.0, 200.0), Vector2.ZERO, true)
	var events: AbductionFrameEvents = session.get_last_abduction_events()

	assert_eq(events.captured_events.size(), 1)
	assert_true(events.streak_reset, "Inorganic capture must emit streak_reset")
	assert_eq(
		session.abduction_controller.manual_streak, 0, "Organic Pure Streak must reset to 1.0x (0)"
	)
	assert_eq(
		session.antimatter.remaining_seconds.format_display(),
		antimatter_before,
		"Inorganic capture must NOT regenerate Antimatter"
	)
	assert_eq(
		session.pending_biomass.format_display(), "0", "Inorganic capture must not credit biomass"
	)
	assert_eq(session.pending_scrap.format_display(), "30", "15.0 * 2.0 = 30 pending_scrap")


func test_us3_simultaneous_inorganic_burst_captures_credit_all_scrap_and_cap_impact_voices(
) -> void:
	var session: IncursionSession = IncursionSession.new(
		&"zone_1", 1.0, 45.0, Vector2(960.0, 200.0)
	)
	session.abduction_controller.params.active_inorganic_bonuses = 1.5
	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, Vector2(960.0, 200.0), Vector2.ZERO, false)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.25, Vector2(960.0, 200.0), Vector2.ZERO, true)
	var cfg: EntitySpeciesConfig = _make_us3_inorganic_config(&"scrap_drum", 10.0, 1.0, 1.0)

	for i: int in range(5):
		var ent: TerrainEntityState = TerrainEntityState.new()
		ent.reset(
			StringName("scrap_drum_%d" % i),
			cfg,
			session.flight_state.position,
			820.0,
			800.0,
			1100.0,
			1.0
		)
		ent.position = session.flight_state.position
		ent.cycle_state = TerrainEntityState.CycleState.ABDUCTING
		session.abduction_controller.register_entity(ent)

	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, Vector2(960.0, 200.0), Vector2.ZERO, true)
	var events: AbductionFrameEvents = session.get_last_abduction_events()

	assert_eq(events.captured_events.size(), 5)
	assert_eq(session.pending_scrap.format_display(), "75", "5 * (10 * 1.5) = 75 pending_scrap")
	assert_true(
		events.metallic_impacts.size() <= AbductionPolyphonyTracker.MAX_METALLIC_IMPACT_LAYERS,
		"Metallic impact SFX must be capped at 3 voices"
	)


func test_us3_inorganic_gate_capture_sanitizes_nan_inf_negative_bonuses() -> void:
	var session: IncursionSession = IncursionSession.new(
		&"zone_1", 1.0, 45.0, Vector2(960.0, 200.0)
	)
	var cfg: EntitySpeciesConfig = _make_us3_inorganic_config(&"scrap_nan", 12.0, 1.0, 1.0)

	for bad_bonus: float in [NAN, INF, -5.0]:
		session.abduction_controller.params.active_inorganic_bonuses = bad_bonus
		var ent: TerrainEntityState = TerrainEntityState.new()
		ent.reset(&"scrap_nan_1", cfg, Vector2(960.0, 240.0), 820.0, 800.0, 1100.0, 1.0)
		ent.cycle_state = TerrainEntityState.CycleState.ABDUCTING
		session.abduction_controller.register_entity(ent)
		@warning_ignore("return_value_discarded")
		session.step_frame(0.016, Vector2(960.0, 200.0), Vector2.ZERO, true)

	assert_eq(session.pending_scrap.format_display(), "0", "Invalid bonuses must sanitize to 0")


func test_us4_effective_scrap_crossing_triggers_scale_evolution() -> void:
	var session: IncursionSession = IncursionSession.new(
		&"zone_1", 1.0, 45.0, Vector2(960.0, 200.0)
	)

	# Credit 400 M.I. to cross Scale 2 threshold
	session.add_pending_loot(BigNumber.zero(), BigNumber.try_parse(4.0, 2))
	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, Vector2(960.0, 200.0), Vector2.ZERO, false)

	assert_eq(session.current_scale_level, 2, "Crossing 400 M.I. must evolve to scale 2")
	assert_true(
		session.scale_transition.is_active, "Scale transition must activate on threshold crossing"
	)


func test_us4_effective_scrap_and_scale_transition_contract() -> void:
	var session: IncursionSession = IncursionSession.new(
		&"zone_1", 1.0, 45.0, Vector2(960.0, 200.0)
	)

	assert_true(session.get_effective_scrap().is_zero(), "Fresh session effective scrap must be 0")

	session.add_pending_loot(BigNumber.zero(), BigNumber.try_parse(1.5, 2))
	assert_true(
		session.get_effective_scrap().eq(BigNumber.try_parse(1.5, 2)),
		"get_effective_scrap must sum the pending scrap"
	)

	# Inactive transition: step returns false without advancing
	assert_false(
		session.step_scale_transition(0.016), "Inactive scale transition must return false"
	)

	# Cross the Scale 2 threshold to activate a transition
	session.add_pending_loot(BigNumber.zero(), BigNumber.try_parse(4.0, 2))
	assert_true(
		session.scale_transition.is_active, "Threshold crossing must activate the transition"
	)

	var completed: bool = false
	for _i: int in range(70):
		completed = session.step_scale_transition(0.016)
		if completed:
			break
	assert_true(completed, "step_scale_transition must complete the 1.0s transition")
	assert_false(session.scale_transition.is_active, "Transition must deactivate after completion")


func test_us4_mid_round_evolution_reclassifies_hostile_threats_to_passive_prey() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var threat_cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	threat_cfg.species_id = &"garden_cat_threat"
	threat_cfg.kind = EntitySpeciesConfig.EntityKind.ORGANIC
	threat_cfg.is_organic = true
	threat_cfg.is_hostile_threat = true
	threat_cfg.scale_tier = 1
	threat_cfg.base_biomass = BigNumber.from_non_negative(5.0)
	threat_cfg.weight_ratio = 0.8

	var threat: ThreatState = ThreatState.new()
	threat.threat_id = &"threat_cat_01"
	threat.species_config = threat_cfg
	threat.position = Vector2(960.0, 820.0)
	threat.ground_y = 820.0
	threat.reclassify_at_scale = 2
	threat.is_hostile = true
	session.threat_controller.threats.append(threat)
	assert_eq(session.threat_controller.threats.size(), 1)

	# Cross Scale 2 threshold mid-round -> triggers on_scale_level_changed(2)
	session.add_pending_loot(BigNumber.zero(), BigNumber.try_parse(4.0, 2))
	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, session.ufo_spawn_anchor, Vector2.ZERO, false)

	assert_eq(session.current_scale_level, 2)
	assert_eq(
		session.threat_controller.threats.size(),
		0,
		"Reclassified Scale-1 threat must leave threat_controller"
	)
	var found_prey: bool = false
	for ent: TerrainEntityState in session.abduction_controller.entities:
		if ent != null and ent.entity_id == &"threat_cat_01":
			found_prey = true
			assert_false(ent.config.is_hostile_threat)
			break
	assert_true(found_prey, "Reclassified threat must be registered as passive prey")


func test_us4_zone1_incursion_isolates_catalog_from_zone2_after_mid_round_evolution() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	assert_eq(session.zone_id, IncursionSession.ZONE_1_ID)

	session.add_pending_loot(BigNumber.zero(), BigNumber.try_parse(4.0, 2))
	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, session.ufo_spawn_anchor, Vector2.ZERO, false)

	assert_eq(session.current_scale_level, 2)
	assert_eq(
		session.zone_id,
		IncursionSession.ZONE_1_ID,
		"Mid-round evolution in Zone 1 must keep zone_id isolated to Zone 1"
	)
	assert_eq(
		session.inorganic_spawn_controller.zone_id,
		IncursionSession.ZONE_1_ID,
		"Inorganic spawn controller must stay bound to Zone 1 catalog mid-round"
	)


func test_us4_mid_round_evolution_preserves_game_state_upgrade_levels() -> void:
	var state: GameState = GameState.create_new_game()
	state.upgrade_levels[&"beam_width"] = 2
	state.upgrade_levels[&"suction_force"] = 3

	var session: IncursionSession = IncursionSession.create_zone_1()
	session.add_pending_loot(BigNumber.zero(), BigNumber.try_parse(4.0, 2))
	@warning_ignore("return_value_discarded")
	session.step_frame(0.016, session.ufo_spawn_anchor, Vector2.ZERO, false)
	state.scale_level = session.current_scale_level

	assert_eq(state.scale_level, 2)
	var beam_width_lvl: int = state.upgrade_levels.get(&"beam_width", -1)
	assert_eq(beam_width_lvl, 2)
	var suction_force_lvl: int = state.upgrade_levels.get(&"suction_force", -1)
	assert_eq(suction_force_lvl, 3)
	assert_eq(state.upgrade_levels.size(), 2)


func test_us5_direct_start_in_escala_2_plus_snaps_framing_without_active_transition() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	session.configure_scale_progression(3, BigNumber.try_parse(4.0, 3))

	assert_eq(session.current_scale_level, 3, "Session must start directly at Escala 3")
	assert_false(
		session.scale_transition.is_active,
		"Direct start at Escala 2+ must not trigger an active transition"
	)
	assert_almost_eq(
		session.scale_transition.current_factors.framing_scale,
		1.6,
		1e-4,
		"scale_transition.current_factors.framing_scale must snap to Escala 3 (1.6)"
	)
	assert_almost_eq(
		session.framing_scale,
		1.6,
		1e-4,
		"Session framing_scale must snap to Escala 3 (1.6) on direct start"
	)


func test_us5_escala_4_cap_prevents_duplicate_or_excess_transitions() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	session.configure_scale_progression(4, BigNumber.try_parse(4.0, 4))

	assert_eq(session.current_scale_level, 4)
	assert_false(session.scale_transition.is_active)
	assert_almost_eq(session.framing_scale, 2.1, 1e-4)

	session.add_pending_loot(BigNumber.try_parse(5.0, 3), BigNumber.try_parse(1.0, 9))
	assert_eq(
		session.current_scale_level,
		4,
		"Collecting massive scrap at Escala 4 must stay capped at Escala 4"
	)
	assert_false(
		session.scale_transition.is_active,
		"Escala 4 cap must never trigger duplicate or out-of-bounds transitions"
	)

	var clamped_session: IncursionSession = IncursionSession.create_zone_1()
	clamped_session.configure_scale_progression(6, BigNumber.try_parse(1.0, 6))
	assert_eq(
		clamped_session.current_scale_level,
		4,
		"configure_scale_progression above Escala 4 must clamp to 4"
	)
	assert_almost_eq(clamped_session.framing_scale, 2.1, 1e-4)


func test_sync_scale_unlock_to_game_state_promotes_monotonically() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	session.configure_scale_progression(3, BigNumber.try_parse(5.0, 3))
	var state: GameState = GameState.create_new_game()
	assert_eq(state.scale_level, 1)
	session.sync_scale_unlock_to_game_state(state)
	assert_eq(state.scale_level, 3)
	session.sync_scale_unlock_to_game_state(null)


func test_entity_under_ufo_shadow_is_abductable_across_scales_1_to_3() -> void:
	var config: ScaleProgressionConfig = ScaleProgressionConfig.new()
	for scale_level: int in [1, 2, 3]:
		var session: IncursionSession = IncursionSession.create_zone_1()
		session.configure_scale_progression(scale_level, config.get_threshold(scale_level))
		var hover_alt: float = 240.0 * (1.0 + (float(scale_level - 1) * 0.15))
		session.belt_scroller_hover_altitude = hover_alt
		session.ground_z_min = 610.0
		session.ground_z_max = 960.0
		session.airspace_bounds = SafeAirspaceBounds.new(
			0.0, 3840.0, 610.0 - hover_alt, 960.0 - hover_alt, 960.0, false
		)
		var target_ground: Vector2 = Vector2(1100.0, 920.0)
		session.flight_state.position = Vector2(target_ground.x, target_ground.y - hover_alt)
		var factors: ScaleEvolutionTransition.ScaleFactors = (
			session.scale_transition.get_current_factors()
		)
		session.beam_state.apply_scale_factors(
			factors.ufo_visual_scale,
			factors.beam_width_mult,
			factors.framing_scale,
			1.0,
			TractorBeamState.DEFAULT_EFFECTIVE_WIDTH,
			session.airspace_bounds.min_y,
			session.ground_z_max
		)

		var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
		cfg.species_id = &"cow_shadow_test"
		cfg.is_organic = true
		cfg.base_biomass = BigNumber.from_non_negative(10.0)
		cfg.weight_ratio = 1.0
		var entity: TerrainEntityState = TerrainEntityState.new()
		entity.reset(
			&"cow_s%d" % scale_level, cfg, target_ground, target_ground.y, 400.0, 2000.0, 1.0
		)
		session.abduction_controller.register_entity(entity)

		@warning_ignore("return_value_discarded")
		session.step_frame(0.016, session.flight_state.position, Vector2.ZERO, false)
		for _i: int in range(10):
			@warning_ignore("return_value_discarded")
			session.step_frame(0.02, session.flight_state.position, Vector2.ZERO, true)
		assert_almost_eq(
			session.beam_state.ground_contact_point.y,
			target_ground.y,
			1.0,
			(
				"Scale %d: projected shadow/beam ground_contact_point.y must match entity ground_y"
				% scale_level
			)
		)
		assert_eq(
			entity.cycle_state,
			TerrainEntityState.CycleState.ABDUCTING,
			"Scale %d: entity under UFO projected shadow must be abductable" % scale_level
		)


## 006b — deriva: finish() anula, set_framing_scale reconfigura, reset y pausa (FR-008/G4/G5)


func test_finish_annuls_drift_instantly_and_freezes_lateral_position() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var flight: UfoFlightState = session.flight_state

	flight.drift.drift_offset = Vector2(40.0, -20.0)
	flight.drift.drift_velocity = Vector2(10.0, -5.0)
	flight.position = Vector2(1100.0, 400.0)
	flight.velocity = Vector2(120.0, -40.0)

	session.finish(IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA)

	assert_eq(
		flight.drift.drift_offset,
		Vector2.ZERO,
		"finish() must annul drift offset instantly (FR-008/G4)"
	)
	assert_eq(flight.drift.drift_velocity, Vector2.ZERO, "finish() must zero drift velocity")
	assert_eq(flight.velocity, Vector2.ZERO, "finish() must zero flight velocity")
	assert_eq(
		flight.position,
		Vector2(1100.0, 400.0),
		"finish() must freeze lateral position (no residual drift slide)"
	)


func test_set_framing_scale_reconfigures_drift_dimensions() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var flight: UfoFlightState = session.flight_state

	assert_almost_eq(
		flight.drift.visible_width_px,
		SafeAirspaceBounds.DEFAULT_VIEWPORT_SIZE.x,
		1e-6,
		"default drift width must equal 1920 at framing_scale 1.0 (G5)"
	)
	assert_almost_eq(
		flight.drift.airspace_span_px,
		session.airspace_bounds.max_y - session.airspace_bounds.min_y,
		1e-6,
		"default drift span must equal airspace max_y - min_y"
	)

	session.set_framing_scale(0.5)
	assert_almost_eq(
		flight.drift.visible_width_px,
		SafeAirspaceBounds.DEFAULT_VIEWPORT_SIZE.x * 0.5,
		1e-6,
		"drift width must follow framing_scale (G5)"
	)
	assert_almost_eq(
		flight.drift.airspace_span_px,
		session.airspace_bounds.max_y - session.airspace_bounds.min_y,
		1e-6,
		"drift span must be recomputed from the rescaled airspace bounds"
	)


func test_reconfigure_drift_refreshes_dimensions_after_airspace_mutation() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var flight: UfoFlightState = session.flight_state

	# Simulate the belt-scroller rewriting airspace_bounds and framing_scale directly.
	session.airspace_bounds = SafeAirspaceBounds.new(0.0, 3840.0, 100.0, 700.0, 820.0, false)
	session.framing_scale = 0.5

	session.reconfigure_drift()

	assert_almost_eq(
		flight.drift.visible_width_px,
		SafeAirspaceBounds.DEFAULT_VIEWPORT_SIZE.x * 0.5,
		1e-6,
		"reconfigure_drift must refresh visible_width_px from the current framing_scale"
	)
	assert_almost_eq(
		flight.drift.airspace_span_px,
		session.airspace_bounds.max_y - session.airspace_bounds.min_y,
		1e-6,
		"reconfigure_drift must refresh airspace_span_px from the current airspace_bounds"
	)


func test_new_incursion_starts_with_zero_drift() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	assert_eq(
		session.flight_state.drift.drift_offset,
		Vector2.ZERO,
		"new incursion must start with zero drift offset (FR-008/G5)"
	)
	assert_eq(
		session.flight_state.drift.drift_velocity,
		Vector2.ZERO,
		"new incursion must start with zero drift velocity"
	)


func test_pause_freezes_drift_exactly() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var flight: UfoFlightState = session.flight_state
	flight.drift.drift_offset = Vector2(30.0, -15.0)
	flight.drift.drift_velocity = Vector2(5.0, -3.0)

	@warning_ignore("return_value_discarded")
	session.set_paused(true)
	@warning_ignore("return_value_discarded")
	session.step_frame(0.05, Vector2(300.0, 200.0), Vector2(1.0, 0.0), false)

	assert_eq(flight.drift.drift_offset, Vector2(30.0, -15.0), "pause must freeze drift offset")
	assert_eq(flight.drift.drift_velocity, Vector2(5.0, -3.0), "pause must freeze drift velocity")


func _make_residual_test_zone() -> ZoneConfig:
	var zone: ZoneConfig = ZoneConfig.new()
	zone.zone_id = &"zone_1_micro_garden"
	var sp: EntitySpeciesConfig = EntitySpeciesConfig.new()
	sp.species_id = &"garden_ant"
	sp.kind = EntitySpeciesConfig.EntityKind.ORGANIC
	sp.is_organic = true
	sp.weight_ratio = 0.2
	sp.effective_mass = BigNumber.from_non_negative(0.2)
	sp.base_biomass = BigNumber.from_non_negative(5.0)
	sp.visual_size = Vector2(32.0, 32.0)
	zone.organic_configs = [sp]
	return zone


func test_incursion_session_exposes_and_configures_residual_batch_controller() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var ctrl: Variant = session.get("residual_batch_controller")
	assert_not_null(ctrl, "IncursionSession must instantiate residual_batch_controller in _init")
	assert_true(
		session.has_method("configure_residual_scale"),
		"IncursionSession must define configure_residual_scale(prev_scale, prev_zone)"
	)
	if ctrl == null or not session.has_method("configure_residual_scale"):
		return
	var zone: ZoneConfig = _make_residual_test_zone()
	session.call("configure_residual_scale", 1, zone)
	assert_eq(
		int(ctrl.get("origin_scale_tier")),
		1,
		"configure_residual_scale(1, zone) must set origin_scale_tier to 1"
	)


func test_incursion_session_on_scale_level_changed_purges_older_residuals() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var ctrl: Variant = session.get("residual_batch_controller")
	assert_not_null(ctrl, "IncursionSession must expose residual_batch_controller")
	if ctrl == null or not session.has_method("configure_residual_scale"):
		return
	var zone: ZoneConfig = _make_residual_test_zone()
	session.call("configure_residual_scale", 1, zone)
	# Step to populate residual entities for origin_scale_tier == 1
	var mouse_pos: Vector2 = session.ufo_spawn_anchor
	for _i: int in range(6):
		var _r: Array[StringName] = session.step_frame(0.1, mouse_pos, Vector2.ZERO, false)

	# Transition to Scale 2 retains origin_scale_tier == 1
	session.on_scale_level_changed(2)
	var residual_count_s2: int = 0
	for ent: TerrainEntityState in session.abduction_controller.entities:
		if bool(ent.get("is_residual")):
			residual_count_s2 += 1
	assert_gt(residual_count_s2, 0, "Scale 2 must retain Scale 1 residual entities")

	# Transition to Scale 3 purges origin_scale_tier <= 1
	session.on_scale_level_changed(3)
	var residual_count_s3: int = 0
	for ent: TerrainEntityState in session.abduction_controller.entities:
		if bool(ent.get("is_residual")) and int(ent.get("origin_scale_tier")) <= 1:
			residual_count_s3 += 1
	assert_eq(
		residual_count_s3, 0, "on_scale_level_changed(3) must purge residuals with origin <= 1"
	)


func test_incursion_session_step_frame_registers_and_removes_residuals_in_abduction_controller(
) -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var ctrl: Variant = session.get("residual_batch_controller")
	assert_not_null(ctrl, "IncursionSession must expose residual_batch_controller")
	if ctrl == null or not session.has_method("configure_residual_scale"):
		return
	var zone: ZoneConfig = _make_residual_test_zone()
	session.call("configure_residual_scale", 1, zone)
	var mouse_pos: Vector2 = session.ufo_spawn_anchor
	for _i: int in range(6):
		var _r: Array[StringName] = session.step_frame(0.1, mouse_pos, Vector2.ZERO, false)

	var found_residual: bool = false
	for ent: TerrainEntityState in session.abduction_controller.entities:
		if bool(ent.get("is_residual")):
			found_residual = true
			break
	assert_true(
		found_residual,
		"step_frame must register spawned residuals from ResidualFrameEvents in abduction_controller"
	)
