extends GutTest


func _make_residual_zone() -> ZoneConfig:
	var zone: ZoneConfig = ZoneConfig.new()
	zone.zone_id = &"zone_1_micro_garden"
	zone.max_simultaneous_entities = 4
	var sp: EntitySpeciesConfig = EntitySpeciesConfig.new()
	sp.species_id = &"garden_ant"
	sp.kind = EntitySpeciesConfig.EntityKind.ORGANIC
	sp.is_organic = true
	sp.weight_ratio = 0.2
	sp.effective_mass = BigNumber.from_non_negative(0.2)
	sp.base_biomass = BigNumber.from_non_negative(5.0)
	sp.visual_size = Vector2(32.0, 32.0)
	zone.organic_species = [sp]
	return zone


func _find_first_residual(session: IncursionSession) -> TerrainEntityState:
	for ent: TerrainEntityState in session.abduction_controller.entities:
		if bool(ent.get("is_residual")):
			return ent
	return null


func test_pause_freezes_residual_position_velocity_ascent_and_audio_and_resumes() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var ctrl: Variant = session.get("residual_batch_controller")
	assert_not_null(ctrl, "IncursionSession must expose residual_batch_controller")
	if ctrl == null or not session.has_method("configure_residual_scale"):
		return

	session.call("configure_residual_scale", 1, _make_residual_zone())
	var mouse_pos: Vector2 = session.ufo_spawn_anchor
	for _i: int in range(6):
		var _r: Array[StringName] = session.step_frame(0.1, mouse_pos, Vector2.ZERO, false)

	var res: TerrainEntityState = _find_first_residual(session)
	assert_not_null(res, "Residual entity must be spawned before testing pause freeze")
	if res == null:
		return

	var pos_before: Vector2 = res.position
	var vel_before: Vector2 = res.velocity
	var state_before: int = res.cycle_state

	var _paused_rel: Array[StringName] = session.set_paused(true)
	assert_eq(
		session.abduction_controller.polyphony.get_active_voice_count(),
		0,
		"Pause must freeze/stop active residual audio voices"
	)
	var _step_paused: Array[StringName] = session.step_frame(0.1, mouse_pos, Vector2.ZERO, true)
	assert_eq(res.position, pos_before, "Pause must freeze residual position exactly")
	assert_eq(res.velocity, vel_before, "Pause must freeze residual velocity exactly")
	assert_eq(res.cycle_state, state_before, "Pause must freeze residual cycle_state")

	var _unpaused: Array[StringName] = session.set_paused(false)
	assert_false(session.is_paused, "Session must resume cleanly after unpause")


func test_orbital_retreat_stops_abduction_drops_ascending_residuals_to_free_fall_and_cuts_audio() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var ctrl: Variant = session.get("residual_batch_controller")
	assert_not_null(ctrl, "IncursionSession must expose residual_batch_controller")
	if ctrl == null or not session.has_method("configure_residual_scale"):
		return

	session.call("configure_residual_scale", 1, _make_residual_zone())
	var mouse_pos: Vector2 = session.ufo_spawn_anchor
	var _c0: Array[StringName] = session.step_frame(0.016, mouse_pos, Vector2.ZERO, false)
	for _i: int in range(6):
		var _r: Array[StringName] = session.step_frame(0.1, mouse_pos, Vector2.ZERO, true)

	var res: TerrainEntityState = _find_first_residual(session)
	assert_not_null(res, "Residual entity must exist for orbital retreat test")
	if res == null:
		return
	res.position = Vector2(mouse_pos.x, 500.0)
	res.cycle_state = TerrainEntityState.CycleState.ABDUCTING

	session.finish()
	var _after: Array[StringName] = session.step_frame(0.05, mouse_pos, Vector2.ZERO, true)
	assert_false(session.tractor_beam_active, "Orbital retreat must cease abduction beam")
	assert_eq(
		res.cycle_state,
		TerrainEntityState.CycleState.FREE_FALL,
		"Ascending residual must transition to FREE_FALL on orbital retreat"
	)
	assert_eq(
		session.abduction_controller.polyphony.get_active_voice_count(),
		0,
		"Orbital retreat must cut residual audio voices"
	)


func test_mothership_return_purges_residuals_and_redeployment_regenerates_from_scale() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var ctrl: Variant = session.get("residual_batch_controller")
	assert_not_null(ctrl, "IncursionSession must expose residual_batch_controller")
	if ctrl == null or not session.has_method("configure_residual_scale"):
		return

	session.call("configure_residual_scale", 1, _make_residual_zone())
	var mouse_pos: Vector2 = session.ufo_spawn_anchor
	for _i: int in range(6):
		var _r: Array[StringName] = session.step_frame(0.1, mouse_pos, Vector2.ZERO, false)
	assert_not_null(_find_first_residual(session), "Residuals must exist prior to mothership return")

	# Returning to Mothership cleans residuals and audio
	session.on_scale_level_changed(99)
	assert_null(
		_find_first_residual(session),
		"Mothership return cleanup must purge all residual entities"
	)
	assert_eq(
		session.abduction_controller.polyphony.get_active_voice_count(),
		0,
		"Mothership return must clear audio voices"
	)

	# Fresh deployment at Scale 2 regenerates residuals from Scale 1
	var redeployed: IncursionSession = IncursionSession.create_zone_1()
	redeployed.call("configure_residual_scale", 1, _make_residual_zone())
	for _j: int in range(6):
		var _r2: Array[StringName] = redeployed.step_frame(0.1, mouse_pos, Vector2.ZERO, false)
	assert_not_null(
		_find_first_residual(redeployed),
		"Redeploying at Scale >= 2 must regenerate residual entities"
	)


func test_offline_progress_executes_zero_residual_or_parallax_updates() -> void:
	var residual_script: Variant = ResourceLoader.load(
		"res://src/core/simulation/residual_batch_controller.gd"
	)
	assert_not_null(
		residual_script,
		"ResidualBatchController must exist to verify inactive/offline zero-execution contract"
	)
	if residual_script == null:
		return
	var ctrl: Object = residual_script.new()
	var events: Object = ctrl.call("step", 360.0, false, 0.0, 960.0, false)
	assert_eq(
		events.get("spawn_batch").size(),
		0,
		"Inactive/offline step must spawn 0 residuals (FR-018, SC-008)"
	)
	assert_eq(events.get("recycled").size(), 0, "Inactive/offline step must recycle 0 residuals")
	assert_eq(events.get("purged").size(), 0, "Inactive/offline step must purge 0 residuals")
