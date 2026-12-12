extends GutTest

const GameSessionScript = preload("res://src/services/game_session.gd")

var _temp_settings_path: String = ""


func before_each() -> void:
	_temp_settings_path = "user://test_gs_debug_settings_%d.cfg" % Time.get_ticks_usec()
	_cleanup_dir(SaveStore.DEFAULT_SAVE_DIR)


func after_each() -> void:
	_cleanup_dir(SaveStore.DEFAULT_SAVE_DIR)
	if FileAccess.file_exists(_temp_settings_path):
		if DirAccess.remove_absolute(_temp_settings_path) != OK:
			push_warning("Could not remove temp settings: %s" % _temp_settings_path)


func _create_session() -> GameSessionScript:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	return session


func _destroy_session(session: GameSessionScript) -> void:
	remove_child(session)
	session.free()


func test_debug_tools_disabled_by_default_and_configurable() -> void:
	var session: GameSessionScript = _create_session()

	assert_false(
		session.is_debug_tools_enabled(),
		"ENABLE_DEBUG_TOOLS must default to false from project.godot"
	)
	assert_true(
		session.has_signal("debug_panel_toggled"),
		"GameSession must declare debug_panel_toggled signal"
	)

	session.configure_debug_tools_enabled(true)
	assert_true(session.is_debug_tools_enabled())

	session.configure_debug_tools_enabled(false)
	assert_false(session.is_debug_tools_enabled())

	_destroy_session(session)


func test_modal_active_refcount_tracks_nested_modals_and_clamps_at_zero() -> void:
	var session: GameSessionScript = _create_session()

	assert_false(session.is_modal_active())

	session.set_modal_active(true)
	assert_true(session.is_modal_active())

	session.set_modal_active(true)
	assert_true(session.is_modal_active())

	session.set_modal_active(false)
	assert_true(session.is_modal_active(), "Still active while one modal remains open")

	session.set_modal_active(false)
	assert_false(session.is_modal_active())

	session.set_modal_active(false)
	assert_false(session.is_modal_active(), "Refcount must clamp at 0")

	session.set_modal_active(true)
	assert_true(session.is_modal_active(), "Opening after clamped 0 must immediately be active")

	_destroy_session(session)


func test_get_current_screen_and_is_incursion_paused_track_session_lifecycle() -> void:
	var session: GameSessionScript = _create_session()

	assert_eq(session.get_current_screen(), GameSessionScript.Screen.MAIN_MENU)
	assert_false(session.is_incursion_paused())

	session.start_new_game()
	assert_eq(session.get_current_screen(), GameSessionScript.Screen.INCURSION_ZONE_1)
	assert_false(session.is_incursion_paused())

	session.set_incursion_paused(true)
	assert_true(session.is_incursion_paused())

	session.set_incursion_paused(false)
	assert_false(session.is_incursion_paused())

	_destroy_session(session)


func test_toggle_debug_panel_is_blocked_when_debug_tools_disabled() -> void:
	var session: GameSessionScript = _create_session()
	session.configure_debug_tools_enabled(false)
	watch_signals(session)

	var toggled: bool = session.toggle_debug_panel()
	assert_false(toggled, "toggle_debug_panel must return false when disabled")
	assert_false(session.is_debug_panel_visible())
	assert_signal_not_emitted(session, "debug_panel_toggled")

	_destroy_session(session)


func test_toggle_debug_panel_updates_visibility_emits_signal_without_altering_pause_or_modals() -> void:
	var session: GameSessionScript = _create_session()
	session.configure_debug_tools_enabled(true)
	session.start_new_game()
	session.set_incursion_paused(true)
	session.set_modal_active(true)
	watch_signals(session)

	assert_false(session.is_debug_panel_visible(), "Panel must start hidden by default")

	var opened: bool = session.toggle_debug_panel()
	assert_true(opened)
	assert_true(session.is_debug_panel_visible())
	assert_signal_emitted_with_parameters(session, "debug_panel_toggled", [true])
	assert_true(session.is_incursion_paused(), "Toggle must not resume paused incursion")
	assert_true(session.is_modal_active(), "Toggle must not alter active modal state")

	var closed: bool = session.toggle_debug_panel()
	assert_false(closed)
	assert_false(session.is_debug_panel_visible())
	assert_signal_emitted_with_parameters(session, "debug_panel_toggled", [false])
	assert_true(session.is_incursion_paused(), "Closing panel must not alter pause state")
	assert_true(session.is_modal_active(), "Closing panel must not alter modal state")

	_destroy_session(session)


func test_get_debug_telemetry_snapshot_reflects_menu_and_active_incursion_state() -> void:
	var session: GameSessionScript = _create_session()
	session.configure_debug_tools_enabled(true)

	var menu_snapshot: DebugTelemetrySnapshot = session.get_debug_telemetry_snapshot(60.0)
	assert_not_null(menu_snapshot)
	assert_almost_eq(menu_snapshot.fps, 60.0, 0.001)
	assert_false(menu_snapshot.has_active_incursion)
	assert_eq(menu_snapshot.active_entities_count, 0)
	assert_eq(menu_snapshot.scale_level, GameState.MIN_SCALE_LEVEL)

	session.start_new_game()
	var incursion_snapshot: DebugTelemetrySnapshot = session.get_debug_telemetry_snapshot(58.0)
	assert_not_null(incursion_snapshot)
	assert_almost_eq(incursion_snapshot.fps, 58.0, 0.001)
	assert_true(incursion_snapshot.has_active_incursion)
	assert_gt(incursion_snapshot.antimatter_max_seconds, 0.0)
	assert_gt(incursion_snapshot.antimatter_remaining_seconds, 0.0)

	_destroy_session(session)


func _bn_to_float(bn: BigNumber) -> float:
	if bn == null or bn.is_zero():
		return 0.0
	return bn.mantissa() * pow(10.0, float(bn.exponent()))


func test_execute_debug_action_emits_state_and_debug_signals_without_saving() -> void:
	var session: GameSessionScript = _create_session()
	session.configure_debug_tools_enabled(true)
	assert_true(session.start_new_game())
	assert_true(session.toggle_debug_panel())
	watch_signals(session)

	assert_true(
		session.has_signal("debug_action_executed"),
		"GameSession must declare debug_action_executed signal"
	)

	var bio_res: DebugActionResult = session.execute_debug_action(
		DebugHarnessController.Action.INJECT_BIOMASS
	)
	assert_true(bio_res.executed)
	assert_almost_eq(_bn_to_float(session.get_game_state().biomass), 1000.0, 0.001)
	assert_signal_emitted(session, "state_changed")
	assert_signal_emitted(session, "debug_action_executed")
	assert_signal_not_emitted(session, "save_completed")
	assert_signal_not_emitted(session, "settings_changed")

	var scrap_res: DebugActionResult = session.execute_debug_action(
		DebugHarnessController.Action.INJECT_SCRAP
	)
	assert_true(scrap_res.executed)
	assert_almost_eq(_bn_to_float(session.get_game_state().scrap), 1000.0, 0.001)
	assert_almost_eq(
		_bn_to_float(session.get_game_state().irreversible_scrap_floor), 0.0, 0.001
	)
	assert_signal_not_emitted(session, "save_completed")

	var chrom_res: DebugActionResult = session.execute_debug_action(
		DebugHarnessController.Action.INJECT_CHROMOSOMES
	)
	assert_true(chrom_res.executed)
	assert_almost_eq(_bn_to_float(session.get_game_state().mutant_chromosomes), 10.0, 0.001)
	assert_signal_not_emitted(session, "save_completed")

	var scale_res: DebugActionResult = session.execute_debug_action(
		DebugHarnessController.Action.ADVANCE_SCALE
	)
	assert_true(scale_res.executed)
	assert_eq(session.get_game_state().scale_level, GameState.MIN_SCALE_LEVEL + 1)
	assert_signal_not_emitted(session, "save_completed")
	assert_signal_not_emitted(session, "settings_changed")

	_destroy_session(session)


func test_execute_debug_action_refill_antimatter_emits_signal_without_saving() -> void:
	var session: GameSessionScript = _create_session()
	session.configure_debug_tools_enabled(true)
	assert_true(session.start_new_game())
	assert_true(session.toggle_debug_panel())

	var incursion: IncursionSession = session.get_active_incursion()
	assert_not_null(incursion)
	incursion.antimatter.remaining_seconds = BigNumber.from_non_negative(10.0)

	watch_signals(session)
	var refill_res: DebugActionResult = session.execute_debug_action(
		DebugHarnessController.Action.REFILL_ANTIMATTER
	)
	assert_true(refill_res.executed)
	assert_almost_eq(
		_bn_to_float(incursion.antimatter.remaining_seconds),
		_bn_to_float(incursion.antimatter.max_seconds),
		0.001
	)
	assert_signal_emitted(session, "incursion_antimatter_changed")
	assert_signal_emitted(session, "debug_action_executed")
	assert_signal_not_emitted(session, "save_completed")
	assert_signal_not_emitted(session, "settings_changed")

	_destroy_session(session)


func test_execute_debug_action_blocked_when_panel_hidden_paused_or_modal_open() -> void:
	var session: GameSessionScript = _create_session()
	session.configure_debug_tools_enabled(true)
	assert_true(session.start_new_game())
	watch_signals(session)

	var hidden_res: DebugActionResult = session.execute_debug_action(
		DebugHarnessController.Action.INJECT_BIOMASS
	)
	assert_false(hidden_res.executed)

	assert_true(session.toggle_debug_panel())
	session.set_incursion_paused(true)
	var paused_res: DebugActionResult = session.execute_debug_action(
		DebugHarnessController.Action.INJECT_BIOMASS
	)
	assert_false(paused_res.executed)

	session.set_incursion_paused(false)
	session.set_modal_active(true)
	var modal_res: DebugActionResult = session.execute_debug_action(
		DebugHarnessController.Action.INJECT_BIOMASS
	)
	assert_false(modal_res.executed)

	assert_signal_not_emitted(session, "debug_action_executed")
	assert_signal_not_emitted(session, "save_completed")
	assert_almost_eq(_bn_to_float(session.get_game_state().biomass), 0.0, 0.001)

	_destroy_session(session)


func _cleanup_dir(dir_path: String) -> void:
	var abs_path: String = ProjectSettings.globalize_path(dir_path)
	if not DirAccess.dir_exists_absolute(abs_path):
		return
	var dir: DirAccess = DirAccess.open(abs_path)
	if dir == null:
		return
	@warning_ignore("return_value_discarded")
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			@warning_ignore("return_value_discarded")
			dir.remove(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
