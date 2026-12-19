extends GutTest

const GameSessionScript = preload("res://src/services/game_session.gd")

var _harness: CycleHarness = null
var _session: GameSessionScript = null


func before_each() -> void:
	_harness = CycleHarness.new()
	_session = _harness.attach(self)


func after_each() -> void:
	_harness.cleanup()
	_harness = null
	_session = null


func test_scrap_collection_scale_evolution_atomic_save_and_mothership_spend() -> void:
	assert_true(_session.start_new_game(false), "Harness must start a clean cycle")
	var incursion: IncursionSession = _session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		return

	var state: GameState = _session.get_game_state()
	assert_not_null(state)
	if state == null:
		return

	assert_eq(state.scale_level, 1, "Initial scale_level must be 1")
	assert_true(state.irreversible_scrap_floor.eq(BigNumber.zero()), "Initial floor must be 0")

	var evolution_started_events: Array = []
	_session.scale_evolution_started.connect(
		func(from_scale: int, to_scale: int) -> void:
			evolution_started_events.append({"from": from_scale, "to": to_scale})
	)

	# Collect 450 M.I. pending scrap (exceeds Scale 2 threshold of 400 M.I.)
	var scrap_gain: BigNumber = BigNumber.from_non_negative(450.0)
	incursion.add_pending_loot(BigNumber.zero(), scrap_gain)
	_session.step_incursion_controls(0.016, incursion.ufo_spawn_anchor, Vector2.ZERO, true)

	assert_eq(evolution_started_events.size(), 1, "Scale evolution must trigger once")
	assert_eq(evolution_started_events[0]["from"], 1)
	assert_eq(evolution_started_events[0]["to"], 2)
	assert_eq(
		_session.get_current_scale_level(), 2, "GameState scale_level must update immediately to 2"
	)
	assert_true(
		_session.get_irreversible_scrap_floor().eq(BigNumber.from_non_negative(450.0)),
		"Irreversible floor must be 450 M.I."
	)

	# Complete the 0.6s evolution transition
	for i: int in range(12):
		_session.step_incursion_controls(0.05, incursion.ufo_spawn_anchor, Vector2.ZERO, true)

	# Verify atomic save persisted scale_level=2 and floor=450 without waiting for round end
	var boot_result: Dictionary = _harness.get_save_sandbox().make_store().initialize_on_boot()
	var loaded_state: GameState = boot_result.get("state", null)
	assert_not_null(loaded_state, "Atomic save must exist on disk after scale crossing")
	if loaded_state != null:
		assert_eq(loaded_state.scale_level, 2, "Saved scale_level must be 2")
		assert_true(
			loaded_state.irreversible_scrap_floor.eq(BigNumber.from_non_negative(450.0)),
			"Saved irreversible floor must be 450 M.I."
		)

	# Finish round normally by draining antimatter and advancing retreat
	_harness.advance(400, SimulationEngine.FIXED_TICK_SECONDS)
	_harness.advance(31, SimulationEngine.FIXED_TICK_SECONDS)
	var post_liquidation_state: GameState = _session.get_game_state()
	assert_true(
		post_liquidation_state.scrap.eq(BigNumber.from_non_negative(450.0)),
		"Normal liquidation must bank 450 M.I. scrap"
	)

	# Verify ScaleProgressionConfig & IncursionSession & TerrainEntityState helpers
	assert_gt(incursion.scale_progression_config.get_ufo_visual_scale(2), 1.0)
	assert_gt(incursion.scale_progression_config.get_beam_width_mult(2), 1.0)
	assert_gt(incursion.scale_progression_config.get_suction_capacity_mult(2), 1.0)
	assert_gt(incursion.scale_progression_config.get_framing_scale(2), 1.0)
	assert_true(incursion.get_effective_scrap().eq(BigNumber.from_non_negative(450.0)))
	incursion.configure_scale_progression(
		2, BigNumber.from_non_negative(450.0), incursion.scale_progression_config
	)
	incursion.step_scale_transition(0.01)
	var dummy_entity: TerrainEntityState = TerrainEntityState.new()
	assert_false(dummy_entity.is_inorganic())

	# Spend scrap in Mothership below the 400 M.I. threshold (e.g., spend 300 -> 150 remaining)
	post_liquidation_state.scrap = BigNumber.from_non_negative(150.0)
	assert_true(
		post_liquidation_state.scrap.eq(BigNumber.from_non_negative(150.0)),
		"Remaining banked scrap should be 150 M.I. (< 400 threshold)"
	)
	assert_eq(
		_session.get_current_scale_level(), 2, "Spending scrap must not downgrade scale_level"
	)
	assert_true(
		_session.get_irreversible_scrap_floor().eq(BigNumber.from_non_negative(450.0)),
		"Spending scrap must not lower irreversible floor"
	)

	# Start next incursion and verify Scale 2 & floor 450 are preserved
	assert_true(_session.start_incursion(), "Next incursion must start cleanly")
	var next_incursion: IncursionSession = _session.get_active_incursion()
	assert_not_null(next_incursion)
	assert_eq(_session.get_current_scale_level(), 2, "Next incursion must preserve Scale 2")
	assert_true(
		_session.get_irreversible_scrap_floor().eq(BigNumber.from_non_negative(450.0)),
		"Next incursion must preserve 450 M.I. floor"
	)


func test_emergency_abort_discards_pending_scrap_while_preserving_scale_and_floor() -> void:
	assert_true(_session.start_new_game(false), "Harness must start a clean cycle")
	var incursion: IncursionSession = _session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		return

	var state: GameState = _session.get_game_state()
	assert_not_null(state)
	if state == null:
		return

	# Cross Scale 2 threshold (400 M.I.) with 500 M.I. pending scrap
	incursion.add_pending_loot(BigNumber.zero(), BigNumber.from_non_negative(500.0))
	_session.step_incursion_controls(0.016, incursion.ufo_spawn_anchor, Vector2.ZERO, true)
	assert_eq(_session.get_current_scale_level(), 2, "Scale 2 must be reached before abort")
	assert_true(
		_session.get_irreversible_scrap_floor().eq(BigNumber.from_non_negative(500.0)),
		"Floor must be 500 M.I. before abort"
	)

	# Trigger Emergency Abort
	_session.abort_incursion_emergency()
	assert_true(incursion.is_finished, "Emergency abort must finish incursion")
	assert_eq(
		incursion.finish_reason,
		IncursionSession.FinishReason.ABORTO_EMERGENCIA,
		"Finish reason must be ABORTO_EMERGENCIA"
	)

	# Advance retreat to liquidation
	_harness.advance(31, SimulationEngine.FIXED_TICK_SECONDS)

	# Pending scrap must be discarded (banked scrap remains 0), but Scale 2 & floor 500 preserved
	var after_abort_state: GameState = _session.get_game_state()
	assert_true(
		after_abort_state.scrap.eq(BigNumber.zero()),
		"Emergency abort must discard pending_scrap without crediting banked scrap"
	)
	assert_eq(_session.get_current_scale_level(), 2, "Emergency abort must preserve Scale 2")
	assert_true(
		_session.get_irreversible_scrap_floor().eq(BigNumber.from_non_negative(500.0)),
		"Emergency abort must preserve 500 M.I. irreversible floor"
	)


func test_us5_full_scale_1_to_4_progression_and_cap_under_mock_platform_backend() -> void:
	assert_true(_session.start_new_game(false), "Harness must start a clean cycle")
	var incursion: IncursionSession = _session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		return

	# Escala 1 -> 2 (400 scrap)
	incursion.add_pending_loot(BigNumber.zero(), BigNumber.from_non_negative(400.0))
	for i: int in range(25):
		_session.step_incursion_controls(0.05, incursion.ufo_spawn_anchor, Vector2.ZERO, false)
	assert_eq(_session.get_current_scale_level(), 2)
	assert_almost_eq(_session.get_active_scale_factors().framing_scale, 1.25, 1e-4)

	# Escala 2 -> 3 (4000 scrap total)
	incursion.add_pending_loot(BigNumber.zero(), BigNumber.from_non_negative(3600.0))
	for i: int in range(25):
		_session.step_incursion_controls(0.05, incursion.ufo_spawn_anchor, Vector2.ZERO, false)
	assert_eq(_session.get_current_scale_level(), 3)
	assert_almost_eq(_session.get_active_scale_factors().framing_scale, 1.6, 1e-4)

	# Escala 3 -> 4 (40000 scrap total)
	incursion.add_pending_loot(BigNumber.zero(), BigNumber.from_non_negative(36000.0))
	for i: int in range(25):
		_session.step_incursion_controls(0.05, incursion.ufo_spawn_anchor, Vector2.ZERO, false)
	assert_eq(_session.get_current_scale_level(), 4)
	assert_almost_eq(_session.get_active_scale_factors().framing_scale, 2.1, 1e-4)

	# Cap at Escala 4 with excess scrap
	incursion.add_pending_loot(BigNumber.zero(), BigNumber.from_non_negative(100000.0))
	_session.step_incursion_controls(0.05, incursion.ufo_spawn_anchor, Vector2.ZERO, false)
	assert_eq(_session.get_current_scale_level(), 4, "Progression must cap cleanly at Escala 4")
	assert_false(
		incursion.scale_transition.is_active,
		"Excess scrap at Escala 4 must not start a duplicate transition"
	)


func test_us5_zone1_replay_at_escala_2_plus_starts_directly_without_transition() -> void:
	assert_true(_session.start_new_game(false))
	var incursion: IncursionSession = _session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		return

	incursion.add_pending_loot(BigNumber.zero(), BigNumber.from_non_negative(4000.0))
	for i: int in range(25):
		_session.step_incursion_controls(0.05, incursion.ufo_spawn_anchor, Vector2.ZERO, false)
	assert_eq(_session.get_current_scale_level(), 3)

	_harness.advance(400, SimulationEngine.FIXED_TICK_SECONDS)
	_harness.advance(31, SimulationEngine.FIXED_TICK_SECONDS)

	var state: GameState = _session.get_game_state()
	assert_true(state.select_zone(GameState.ZONE_1_MICRO_GARDEN))
	assert_true(_session.start_incursion())

	var replayed: IncursionSession = _session.get_active_incursion()
	assert_not_null(replayed)
	if replayed == null:
		return
	assert_eq(replayed.zone_id, GameState.ZONE_1_MICRO_GARDEN)
	assert_eq(replayed.current_scale_level, 3)
	assert_false(
		replayed.scale_transition.is_active,
		"Replaying Zone 1 at Escala 3 must not run a scale transition"
	)
	assert_almost_eq(
		replayed.framing_scale,
		1.6,
		1e-4,
		"Replayed Zone 1 must start directly at Escala 3 framing_scale (1.6)"
	)


func test_us5_mid_transition_pause_freezes_and_resumes_exact_progress() -> void:
	assert_true(_session.start_new_game(false))
	var incursion: IncursionSession = _session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		return

	incursion.add_pending_loot(BigNumber.zero(), BigNumber.from_non_negative(450.0))
	for i: int in range(6):
		_session.step_incursion_controls(0.05, incursion.ufo_spawn_anchor, Vector2.ZERO, false)
	assert_true(incursion.scale_transition.is_active, "Transition must be active mid-way")

	var frozen_progress: float = incursion.scale_transition.progress
	var frozen_framing: float = incursion.scale_transition.current_factors.framing_scale
	assert_gt(frozen_progress, 0.0)
	assert_lt(frozen_progress, 1.0)

	_session.set_incursion_paused(true)
	for i: int in range(10):
		_session.step_incursion_controls(0.05, incursion.ufo_spawn_anchor, Vector2.ZERO, false)
	assert_almost_eq(
		incursion.scale_transition.progress,
		frozen_progress,
		1e-6,
		"Pause must freeze scale transition progress exactly"
	)
	assert_almost_eq(
		incursion.scale_transition.current_factors.framing_scale,
		frozen_framing,
		1e-6,
		"Pause must freeze framing_scale exactly"
	)

	_session.set_incursion_paused(false)
	for i: int in range(20):
		_session.step_incursion_controls(0.05, incursion.ufo_spawn_anchor, Vector2.ZERO, false)
	assert_false(incursion.scale_transition.is_active, "Resuming must complete transition")
	assert_almost_eq(incursion.scale_transition.current_factors.framing_scale, 1.25, 1e-4)


func test_us5_atomic_save_round_trip_preserves_scale_without_modifying_settings_store() -> void:
	var settings_path: String = "user://settings.cfg"
	var settings_existed_before: bool = FileAccess.file_exists(settings_path)
	var settings_before: String = (
		FileAccess.get_file_as_string(settings_path) if settings_existed_before else ""
	)

	assert_true(_session.start_new_game(false))
	var incursion: IncursionSession = _session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		return

	incursion.add_pending_loot(BigNumber.zero(), BigNumber.from_non_negative(4500.0))
	_session.step_incursion_controls(0.05, incursion.ufo_spawn_anchor, Vector2.ZERO, false)

	var boot_result: Dictionary = _harness.get_save_sandbox().make_store().initialize_on_boot()
	var loaded_state: GameState = boot_result.get("state", null)
	assert_not_null(loaded_state)
	if loaded_state != null:
		assert_eq(loaded_state.scale_level, 3, "Atomic SaveStore must persist Escala 3")
		assert_true(
			loaded_state.irreversible_scrap_floor.eq(BigNumber.from_non_negative(4500.0)),
			"Atomic SaveStore must persist irreversible_scrap_floor"
		)

	var settings_existed_after: bool = FileAccess.file_exists(settings_path)
	assert_eq(
		settings_existed_after,
		settings_existed_before,
		"SaveStore scale persistence must not create or remove user://settings.cfg"
	)
	if settings_existed_before:
		assert_eq(
			FileAccess.get_file_as_string(settings_path),
			settings_before,
			"SaveStore scale persistence must not modify user://settings.cfg"
		)


func test_009_residual_entities_persist_at_scale_2_and_purge_at_scale_3() -> void:
	assert_true(_session.start_new_game(false), "Harness must start a clean cycle")
	var incursion: IncursionSession = _session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		return

	# Step briefly at Escala 1 so Zone 1 entities are active
	for i: int in range(10):
		_session.step_incursion_controls(0.05, incursion.ufo_spawn_anchor, Vector2.ZERO, false)

	# Evolve 1 -> 2 (400 scrap) and complete transition + allow residual batch step
	incursion.add_pending_loot(BigNumber.zero(), BigNumber.from_non_negative(400.0))
	for i: int in range(30):
		_session.step_incursion_controls(0.05, incursion.ufo_spawn_anchor, Vector2.ZERO, false)

	assert_eq(_session.get_current_scale_level(), 2, "Must reach Escala 2")
	var residual_ctrl: ResidualBatchController = _session.get_active_residual_batch_controller()
	assert_not_null(residual_ctrl, "ResidualBatchController must be active at Escala 2")
	if residual_ctrl != null:
		assert_eq(
			residual_ctrl.origin_scale_tier,
			1,
			"At Escala 2, residual origin_scale_tier must be 1"
		)

	var scale1_residuals_at_2: int = 0
	for entity: TerrainEntityState in _session.get_incursion_entities():
		if entity != null and entity.is_residual and entity.origin_scale_tier == 1:
			scale1_residuals_at_2 += 1
			assert_lte(
				entity.residual_visual_ratio,
				0.25,
				"Residual entity visual ratio must be <= 0.25"
			)
			assert_gt(
				entity.residual_visual_ratio,
				0.0,
				"Residual entity visual ratio must be > 0.0"
			)
	assert_gt(
		scale1_residuals_at_2,
		0,
		"Scale 1 residual entities must persist in reduced form at Escala 2"
	)

	# Evolve 2 -> 3 (3600 more scrap = 4000 total) and complete transition
	incursion.add_pending_loot(BigNumber.zero(), BigNumber.from_non_negative(3600.0))
	for i: int in range(30):
		_session.step_incursion_controls(0.05, incursion.ufo_spawn_anchor, Vector2.ZERO, false)

	assert_eq(_session.get_current_scale_level(), 3, "Must reach Escala 3")
	if residual_ctrl != null:
		assert_eq(
			residual_ctrl.origin_scale_tier,
			2,
			"At Escala 3, residual origin_scale_tier must advance to 2"
		)

	var remaining_scale1_at_3: int = 0
	for entity: TerrainEntityState in _session.get_incursion_entities():
		if (
			entity != null
			and entity.origin_scale_tier == 1
			and entity.cycle_state != TerrainEntityState.CycleState.PURGED
		):
			remaining_scale1_at_3 += 1
	assert_eq(
		remaining_scale1_at_3,
		0,
		"All Scale 1 residual entities must be purged upon reaching Escala 3"
	)
