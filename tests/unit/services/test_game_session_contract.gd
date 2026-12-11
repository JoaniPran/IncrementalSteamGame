extends GutTest

const GameSessionScript = preload("res://src/services/game_session.gd")

var _temp_settings_path: String = ""


func before_each() -> void:
	_temp_settings_path = "user://test_gs_settings_%d.cfg" % Time.get_ticks_usec()
	_cleanup_dir(SaveStore.DEFAULT_SAVE_DIR)
	var layout_res: Resource = ResourceLoader.load(
		"res://default_bus_layout.tres", "AudioBusLayout"
	)
	if layout_res is AudioBusLayout:
		var layout: AudioBusLayout = layout_res
		AudioServer.set_bus_layout(layout)


func after_each() -> void:
	_cleanup_dir(SaveStore.DEFAULT_SAVE_DIR)
	if FileAccess.file_exists(_temp_settings_path):
		if DirAccess.remove_absolute(_temp_settings_path) != OK:
			push_warning("Could not remove temp settings: %s" % _temp_settings_path)


func test_game_session_exposes_contract_enums_and_all_ten_typed_signals() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)

	assert_eq(int(GameSessionScript.Screen.MAIN_MENU), 0)
	assert_eq(int(GameSessionScript.Screen.INCURSION_ZONE_1), 1)
	assert_eq(int(GameSessionScript.Screen.MOTHERSHIP), 2)

	assert_eq(int(GameSessionScript.NoticeKind.NONE), 0)
	assert_eq(int(GameSessionScript.NoticeKind.RECOVERED_FROM_BACKUP), 1)
	assert_eq(int(GameSessionScript.NoticeKind.CORRUPT_SAVE_UNRECOVERABLE), 2)
	assert_eq(int(GameSessionScript.NoticeKind.NEWER_SCHEMA_VERSION_BLOCKED), 3)
	assert_eq(int(GameSessionScript.NoticeKind.SAVE_WRITE_FAILED), 4)

	var expected_signals: Array[String] = [
		"screen_requested",
		"state_changed",
		"incursion_started",
		"incursion_ended",
		"upgrade_purchased",
		"prestige_completed",
		"save_completed",
		"save_failed",
		"notice_emitted",
		"settings_changed",
	]
	for sig_name: String in expected_signals:
		assert_true(session.has_signal(sig_name), "GameSession must declare signal %s" % sig_name)

	remove_child(session)
	session.free()


func test_game_session_loads_settings_on_boot_and_maps_audio_buses_linear_to_db() -> void:
	var custom_store: SettingsStore = SettingsStore.new(_temp_settings_path)
	assert_eq(custom_store.save_settings(SettingsState.new(100, 50, 0, false)), OK)

	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(custom_store, ClockProvider.MockClockProvider.new(1796683200))
	add_child(session)

	var loaded: SettingsState = session.get_settings()
	assert_eq(loaded.master_volume_percent, 100)
	assert_eq(loaded.music_volume_percent, 50)
	assert_eq(loaded.sfx_volume_percent, 0)
	assert_false(loaded.satirical_gore_enabled)

	var master_idx: int = AudioServer.get_bus_index("Master")
	var music_idx: int = AudioServer.get_bus_index("Music")
	var sfx_idx: int = AudioServer.get_bus_index("SFX")

	assert_false(AudioServer.is_bus_mute(master_idx))
	assert_almost_eq(AudioServer.get_bus_volume_db(master_idx), 0.0, 0.05)
	assert_false(AudioServer.is_bus_mute(music_idx))
	assert_almost_eq(AudioServer.get_bus_volume_db(music_idx), linear_to_db(0.5), 0.05)
	assert_true(AudioServer.is_bus_mute(sfx_idx), "0% volume must mute the SFX bus")

	watch_signals(session)
	assert_true(session.save_user_settings(80, 100, 25, true))
	assert_signal_emitted(session, "settings_changed")
	assert_false(AudioServer.is_bus_mute(sfx_idx))
	assert_almost_eq(AudioServer.get_bus_volume_db(sfx_idx), linear_to_db(0.25), 0.05)

	remove_child(session)
	session.free()


func test_game_session_process_clamps_delta_and_discounts_active_antimatter() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)

	session.start_antimatter_countdown(20.0, 20.0)
	assert_almost_eq(session.get_tracked_antimatter_seconds(), 20.0, 1e-6)

	# Frame spike of 1.0s must be clamped by SimulationEngine MAX_FRAME_DELTA=0.25s (5 ticks = 0.25s)
	session._process(1.0)
	assert_almost_eq(
		session.get_tracked_antimatter_seconds(),
		19.75,
		1e-5,
		"GameSession._process(delta) must clamp frame spike via SimulationEngine"
	)

	session.stop_antimatter_countdown()
	session._process(0.1)
	assert_almost_eq(
		session.get_tracked_antimatter_seconds(),
		19.75,
		1e-5,
		"Stopped incursion timer must not deduct Antimatter on _process"
	)

	remove_child(session)
	session.free()


func _variant_is_true(val: Variant) -> bool:
	if val is bool:
		var b: bool = val
		return b
	return false


func test_new_game_starts_scale_1_and_emits_contract_signals_without_prior_session() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)

	assert_true(
		session.has_method("requires_new_game_confirmation"),
		"GameSession must implement requires_new_game_confirmation()"
	)
	assert_true(session.has_method("start_new_game"), "GameSession must implement start_new_game()")
	assert_true(
		session.has_method("get_active_incursion"),
		"GameSession must implement get_active_incursion()"
	)
	if (
		not session.has_method("requires_new_game_confirmation")
		or not session.has_method("start_new_game")
		or not session.has_method("get_active_incursion")
	):
		remove_child(session)
		session.free()
		return

	assert_false(_variant_is_true(session.call("requires_new_game_confirmation")))

	watch_signals(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))
	assert_signal_emitted(session, "state_changed")
	assert_signal_emitted(session, "incursion_started")
	assert_signal_emitted_with_parameters(
		session, "screen_requested", [GameSessionScript.Screen.INCURSION_ZONE_1]
	)

	var raw_state: Variant = session.call("get_game_state")
	assert_true(raw_state is GameState)
	if raw_state is GameState:
		var state: GameState = raw_state
		assert_eq(state.scale_level, 1)
		assert_eq(state.active_zone, &"zone_1_micro_garden")
		assert_true(state.biomass.eq(BigNumber.zero()))
		assert_true(state.scrap.eq(BigNumber.zero()))
		assert_true(state.mutant_chromosomes.eq(BigNumber.zero()))

	var raw_incursion: Variant = session.call("get_active_incursion")
	assert_true(raw_incursion is RefCounted)

	remove_child(session)
	session.free()


func test_new_game_requires_confirmation_on_existing_session_and_preserves_settings() -> void:
	var custom_store: SettingsStore = SettingsStore.new(_temp_settings_path)
	assert_eq(custom_store.save_settings(SettingsState.new(70, 40, 20, false)), OK)

	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(custom_store, ClockProvider.MockClockProvider.new(1796683200))
	add_child(session)

	assert_true(
		(
			session.has_method("requires_new_game_confirmation")
			and session.has_method("start_new_game")
		)
	)
	if (
		not session.has_method("requires_new_game_confirmation")
		or not session.has_method("start_new_game")
	):
		remove_child(session)
		session.free()
		return

	assert_true(_variant_is_true(session.call("start_new_game", false)))
	assert_true(_variant_is_true(session.call("requires_new_game_confirmation")))

	assert_false(_variant_is_true(session.call("start_new_game", false)))

	assert_true(_variant_is_true(session.call("start_new_game", true)))
	var settings_after: SettingsState = session.get_settings()
	assert_eq(settings_after.master_volume_percent, 70)
	assert_eq(settings_after.music_volume_percent, 40)
	assert_eq(settings_after.sfx_volume_percent, 20)
	assert_false(settings_after.satirical_gore_enabled)

	remove_child(session)
	session.free()


func test_us2_autosave_contract_across_four_milestones_and_settings_isolation() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)

	assert_true(
		session.has_method("complete_incursion"),
		"GameSession must implement complete_incursion() for US2"
	)
	assert_true(
		session.has_method("purchase_upgrade"),
		"GameSession must implement purchase_upgrade() for US2"
	)
	assert_true(
		session.has_method("perform_prestige"),
		"GameSession must implement perform_prestige() for US2"
	)

	watch_signals(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))
	assert_signal_emitted_with_parameters(session, "save_completed", [1796683200])

	if (
		not session.has_method("complete_incursion")
		or not session.has_method("purchase_upgrade")
		or not session.has_method("perform_prestige")
	):
		remove_child(session)
		session.free()
		return

	# Milestone 2: complete_incursion
	var bio_gain: BigNumber = BigNumber.try_parse(5.0, 2)
	var scrap_gain: BigNumber = BigNumber.try_parse(5.0, 1)
	var scrap_floor: BigNumber = BigNumber.try_parse(5.0, 1)
	assert_true(
		_variant_is_true(
			session.call("complete_incursion", bio_gain, scrap_gain, scrap_floor, false)
		)
	)
	assert_signal_emitted_with_parameters(session, "incursion_ended", [false])
	assert_signal_emitted_with_parameters(
		session, "screen_requested", [GameSessionScript.Screen.MOTHERSHIP]
	)
	assert_signal_emit_count(session, "save_completed", 2)

	# Milestone 3: purchase_upgrade
	assert_true(_variant_is_true(session.call("purchase_upgrade", &"bio_seed_01")))
	assert_signal_emitted_with_parameters(session, "upgrade_purchased", [&"bio_seed_01", 1])
	assert_signal_emit_count(session, "save_completed", 3)

	# Milestone 4: perform_prestige
	var earned_chr: BigNumber = BigNumber.try_parse(1.0, 1)
	assert_true(_variant_is_true(session.call("perform_prestige", earned_chr)))
	assert_signal_emitted(session, "prestige_completed")
	assert_signal_emit_count(session, "save_completed", 4)

	# Settings isolation: save_user_settings must NOT trigger save_completed
	assert_true(session.save_user_settings(90, 80, 70, false))
	assert_signal_emitted(session, "settings_changed")
	assert_signal_emit_count(
		session,
		"save_completed",
		4,
		"save_user_settings must remain isolated from game save_completed"
	)

	remove_child(session)
	session.free()


func test_us2_save_failed_signal_is_emitted_on_persistence_error() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)

	assert_true(
		session.has_method("configure_save_store"),
		"GameSession must allow injecting SaveStore for isolated contract testing"
	)
	watch_signals(session)
	session.notify_save_failed(ERR_FILE_CANT_WRITE, "Error de escritura simulado")
	assert_signal_emitted_with_parameters(
		session, "save_failed", [ERR_FILE_CANT_WRITE, "Error de escritura simulado"]
	)

	remove_child(session)
	session.free()


func _make_temp_save_dir(suffix: String) -> String:
	return "user://test_gs_saves_%s_%d" % [suffix, Time.get_ticks_usec()]


func _copy_fixture(fixture_path: String, dest_path: String) -> void:
	var dir_path: String = dest_path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir_path):
		assert_eq(DirAccess.make_dir_recursive_absolute(dir_path), OK)
	var raw: String = FileAccess.get_file_as_string(fixture_path)
	var file: FileAccess = FileAccess.open(dest_path, FileAccess.WRITE)
	assert_true(file.store_string(raw))
	file.close()


func _cleanup_dir(dir_path: String) -> void:
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir != null and dir.list_dir_begin() == OK:
		var entry: String = dir.get_next()
		while not entry.is_empty():
			if entry != "." and entry != "..":
				var rm_err: Error = DirAccess.remove_absolute(dir_path.path_join(entry))
				if rm_err != OK:
					push_warning("Cleanup failed for %s" % entry)
			entry = dir.get_next()
		dir.list_dir_end()
	var dir_rm: Error = DirAccess.remove_absolute(dir_path)
	if dir_rm != OK:
		push_warning("Cleanup failed for %s" % dir_path)


func test_us3_boot_loaded_primary_enables_continue_summary_and_utc_clamp() -> void:
	var save_dir: String = _make_temp_save_dir("primary")
	var store: SaveStore = SaveStore.new(save_dir)
	_copy_fixture(
		"res://tests/fixtures/save_v1_valid_zero_scrap_with_floor.json", store.get_save_path()
	)

	# Clock is earlier than fixture last_saved_utc (1796683200) to verify UTC clamp (elapsed < 0 -> 0)
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1700000000)
	)
	session.call("configure_save_store", store)
	add_child(session)

	assert_true(session.has_method("can_continue"), "GameSession must implement can_continue()")
	assert_true(
		session.has_method("get_continue_summary"),
		"GameSession must implement get_continue_summary()"
	)
	assert_true(session.has_method("continue_game"), "GameSession must implement continue_game()")

	if (
		not session.has_method("can_continue")
		or not session.has_method("get_continue_summary")
		or not session.has_method("continue_game")
	):
		remove_child(session)
		session.free()
		_cleanup_dir(save_dir)
		return

	assert_true(_variant_is_true(session.call("can_continue")))
	var summary_var: Variant = session.call("get_continue_summary")
	assert_true(summary_var is Dictionary)
	if summary_var is Dictionary:
		var summary: Dictionary = summary_var
		assert_eq(str(summary.get("scale_label", "")), "Escala 1")
		assert_eq(str(summary.get("zone_label", "")), "Zona 1: Micro / Jardín")
		assert_eq(str(summary.get("chromosomes_display", "")), "2")

	watch_signals(session)
	assert_true(_variant_is_true(session.call("continue_game")))
	assert_signal_emitted(session, "state_changed")
	assert_signal_emitted_with_parameters(
		session, "screen_requested", [GameSessionScript.Screen.MOTHERSHIP]
	)
	var active_inc: IncursionSession = session.get_active_incursion()
	assert_null(active_inc, "continue_game must discard any interrupted incursion")

	remove_child(session)
	session.free()
	_cleanup_dir(save_dir)


func test_us3_boot_emits_notices_for_backup_corrupt_and_newer_schema() -> void:
	# 1. RECOVERED_FROM_BACKUP
	var dir_bak: String = _make_temp_save_dir("bak")
	var store_bak: SaveStore = SaveStore.new(dir_bak)
	_copy_fixture(
		"res://tests/fixtures/save_v1_tampered_single_byte.json", store_bak.get_save_path()
	)
	_copy_fixture(
		"res://tests/fixtures/save_v1_legacy_missing_fields.json", store_bak.get_backup_path()
	)

	var s_bak: GameSessionScript = GameSessionScript.new()
	s_bak.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	s_bak.call("configure_save_store", store_bak)
	watch_signals(s_bak)
	add_child_autofree(s_bak)
	assert_signal_emitted(s_bak, "notice_emitted")
	if s_bak.has_method("can_continue"):
		assert_true(_variant_is_true(s_bak.call("can_continue")))
	_cleanup_dir(dir_bak)

	# 2. CORRUPT_SAVE_UNRECOVERABLE
	var dir_corrupt: String = _make_temp_save_dir("corrupt")
	var store_corrupt: SaveStore = SaveStore.new(dir_corrupt)
	_copy_fixture(
		"res://tests/fixtures/save_v1_tampered_single_byte.json", store_corrupt.get_save_path()
	)
	_copy_fixture(
		"res://tests/fixtures/save_v1_tampered_single_byte.json", store_corrupt.get_backup_path()
	)

	var s_corrupt: GameSessionScript = GameSessionScript.new()
	s_corrupt.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	s_corrupt.call("configure_save_store", store_corrupt)
	watch_signals(s_corrupt)
	add_child_autofree(s_corrupt)
	assert_signal_emitted(s_corrupt, "notice_emitted")
	if s_corrupt.has_method("can_continue"):
		assert_false(_variant_is_true(s_corrupt.call("can_continue")))
	_cleanup_dir(dir_corrupt)

	# 3. NEWER_SCHEMA_VERSION_BLOCKED
	var dir_future: String = _make_temp_save_dir("future")
	var store_future: SaveStore = SaveStore.new(dir_future)
	_copy_fixture("res://tests/fixtures/save_v99_future_schema.json", store_future.get_save_path())

	var s_future: GameSessionScript = GameSessionScript.new()
	s_future.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	s_future.call("configure_save_store", store_future)
	watch_signals(s_future)
	add_child_autofree(s_future)
	assert_signal_emitted(s_future, "notice_emitted")
	if s_future.has_method("can_continue"):
		assert_false(_variant_is_true(s_future.call("can_continue")))
	assert_true(
		_variant_is_true(s_future.call("requires_new_game_confirmation")),
		"NEWER_VERSION_BLOCKED must require overwrite confirmation (FR-017)"
	)
	_cleanup_dir(dir_future)


func test_us1_tractor_beam_facade_commands_signals_and_pause_contract() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)

	var expected_signals: Array[String] = [
		"tractor_beam_phase_changed",
		"tractor_beam_entities_released",
		"incursion_pause_changed",
	]
	for sig_name: String in expected_signals:
		assert_true(session.has_signal(sig_name), "GameSession must declare signal %s" % sig_name)

	var expected_methods: Array[String] = [
		"step_incursion_controls",
		"set_incursion_paused",
		"set_tractor_beam_auto_fire",
		"set_tractor_beam_params",
	]
	for method_name: String in expected_methods:
		assert_true(
			session.has_method(method_name), "GameSession must implement %s() for US1" % method_name
		)

	if (
		not session.has_method("step_incursion_controls")
		or not session.has_method("set_incursion_paused")
		or not session.has_method("set_tractor_beam_auto_fire")
		or not session.has_method("set_tractor_beam_params")
	):
		remove_child(session)
		session.free()
		return

	assert_true(_variant_is_true(session.call("start_new_game", false)))
	var incursion: IncursionSession = session.call("get_active_incursion")
	assert_not_null(incursion)

	watch_signals(session)
	session.set_tractor_beam_params(180.0, 540.0)
	var beam: TractorBeamState = incursion.beam_state
	assert_not_null(beam)
	if beam != null:
		assert_almost_eq(beam.effective_width, 180.0, 1e-6)
		assert_almost_eq(beam.effective_vertical_reach, 540.0, 1e-6)

	# Clear fresh press then activate tractor beam
	session.step_incursion_controls(0.016, incursion.ufo_spawn_anchor, Vector2.ZERO, false)
	session.step_incursion_controls(0.1, incursion.ufo_spawn_anchor, Vector2.ZERO, true)
	assert_signal_emitted(session, "tractor_beam_phase_changed")
	assert_true(incursion.tractor_beam_active)

	if beam != null:
		var detected: Array[StringName] = [&"cow_facade_01"]
		beam.register_detected_entities(detected)

	# Pause emits incursion_pause_changed and releases entities
	session.set_incursion_paused(true)
	assert_signal_emitted_with_parameters(session, "incursion_pause_changed", [true])
	assert_signal_emitted(session, "tractor_beam_entities_released")
	assert_false(incursion.tractor_beam_active)

	# Unpause and test auto_fire
	session.set_incursion_paused(false)
	assert_signal_emitted_with_parameters(session, "incursion_pause_changed", [false])
	session.set_tractor_beam_auto_fire(true)
	session.step_incursion_controls(0.1, incursion.ufo_spawn_anchor, Vector2.ZERO, false)
	assert_true(incursion.tractor_beam_active)

	remove_child(session)
	session.free()


func test_us1_tractor_beam_blocked_outside_incursion_zone_1() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)

	assert_true(
		session.has_method("step_incursion_controls"),
		"GameSession must implement step_incursion_controls()"
	)
	if not session.has_method("step_incursion_controls"):
		remove_child(session)
		session.free()
		return

	# Before starting incursion (MAIN_MENU), controls are safely ignored
	session.call("step_incursion_controls", 0.1, Vector2(960.0, 140.0), Vector2.ZERO, true)
	assert_null(session.call("get_active_incursion"))

	# Start incursion, then complete it to move to MOTHERSHIP
	assert_true(_variant_is_true(session.call("start_new_game", false)))
	var incursion: IncursionSession = session.call("get_active_incursion")
	session.call("step_incursion_controls", 0.016, incursion.ufo_spawn_anchor, Vector2.ZERO, false)
	session.call("step_incursion_controls", 0.1, incursion.ufo_spawn_anchor, Vector2.ZERO, true)
	assert_true(incursion.tractor_beam_active)

	assert_true(
		_variant_is_true(
			session.call(
				"complete_incursion", BigNumber.zero(), BigNumber.zero(), BigNumber.zero(), false
			)
		)
	)
	# In MOTHERSHIP, step_incursion_controls must keep beam off
	session.call("step_incursion_controls", 0.1, Vector2(960.0, 140.0), Vector2.ZERO, true)
	assert_false(incursion.tractor_beam_active)

	remove_child(session)
	session.free()


func test_us2_flight_blocked_in_pause_and_mothership_and_future_commands() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)

	assert_true(
		session.has_method("set_ufo_tilt_angle"),
		"GameSession must implement set_ufo_tilt_angle() for US2"
	)
	assert_true(
		session.has_method("set_incursion_framing_scale"),
		"GameSession must implement set_incursion_framing_scale() for US2"
	)

	assert_true(_variant_is_true(session.call("start_new_game", false)))
	var incursion: IncursionSession = session.call("get_active_incursion")
	assert_not_null(incursion)
	var raw_flight: Variant = incursion.get("flight_state")
	assert_not_null(raw_flight, "Active incursion must expose flight_state for US2")

	if (
		raw_flight == null
		or not session.has_method("set_ufo_tilt_angle")
		or not session.has_method("set_incursion_framing_scale")
	):
		remove_child(session)
		session.free()
		return

	# Future contract commands propagate tilt_angle_rad and framing_scale
	session.call("set_ufo_tilt_angle", 0.3)
	assert_almost_eq(float(raw_flight.get("tilt_angle_rad")), 0.3, 1e-6)
	session.call("set_incursion_framing_scale", 0.5)
	assert_almost_eq(float(raw_flight.get("framing_scale")), 0.5, 1e-6)
	assert_almost_eq(incursion.framing_scale, 0.5, 1e-6)

	# Active flight moves UFO, then Pause blocks flight
	session.call("step_incursion_controls", 0.05, Vector2(1300.0, 300.0), Vector2.ZERO, false)
	var moved_pos: Vector2 = raw_flight.get("position")
	assert_gt(moved_pos.x, incursion.ufo_spawn_anchor.x)

	session.call("set_incursion_paused", true)
	session.call("step_incursion_controls", 0.05, Vector2(400.0, 200.0), Vector2(1.0, 0.0), false)
	assert_eq(raw_flight.get("position"), moved_pos, "Flight must be blocked while paused")
	assert_eq(raw_flight.get("velocity"), Vector2.ZERO)

	# Completing incursion transitions to MOTHERSHIP and blocks flight controls
	session.call("set_incursion_paused", false)
	assert_true(
		_variant_is_true(
			session.call(
				"complete_incursion", BigNumber.zero(), BigNumber.zero(), BigNumber.zero(), false
			)
		)
	)
	var mothership_pos: Vector2 = raw_flight.get("position")
	session.call("step_incursion_controls", 0.05, Vector2(500.0, 200.0), Vector2(1.0, 0.0), false)
	assert_eq(raw_flight.get("position"), mothership_pos, "Flight must be blocked in MOTHERSHIP")

	remove_child(session)
	session.free()


func test_us1_abduction_loop_facade_signals_commands_and_getters_contract() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)

	var expected_signals: Array[String] = [
		"incursion_biomass_changed",
		"incursion_streak_changed",
		"entity_abducted_feedback",
		"blender_sfx_triggered",
	]
	for sig_name: String in expected_signals:
		assert_true(
			session.has_signal(sig_name),
			"GameSession must declare signal %s for SPEC-003 US1" % sig_name
		)

	var expected_methods: Array[String] = [
		"spawn_incursion_entity",
		"get_incursion_entities",
		"get_incursion_biomass_display",
		"get_incursion_manual_streak",
		"set_incursion_abduction_params",
	]
	var all_methods_present: bool = true
	for method_name: String in expected_methods:
		var has_m: bool = session.has_method(method_name)
		assert_true(has_m, "GameSession must implement %s() for SPEC-003 US1" % method_name)
		if not has_m:
			all_methods_present = false

	if not all_methods_present:
		remove_child(session)
		session.free()
		return

	# Inactive defaults
	assert_eq(str(session.call("get_incursion_biomass_display")), "0")
	var raw_inactive_streak: Variant = session.call("get_incursion_manual_streak")
	assert_true(raw_inactive_streak is int)
	if raw_inactive_streak is int:
		var inactive_streak: int = raw_inactive_streak
		assert_eq(inactive_streak, 0)

	# Start incursion, configure params, spawn cow_large near hatch and capture
	assert_true(_variant_is_true(session.call("start_new_game", false)))
	var incursion: IncursionSession = session.call("get_active_incursion")
	assert_not_null(incursion)

	var params: IncursionAbductionParams = IncursionAbductionParams.new()
	params.metabolism_multiplier = 2.0
	session.call("set_incursion_abduction_params", params)

	var cow_res: Resource = ResourceLoader.load(
		"res://src/data/entities/cow_large.tres", "EntitySpeciesDefinition"
	)
	assert_true(cow_res is EntitySpeciesDefinition)
	if cow_res is EntitySpeciesDefinition:
		var cow_def: EntitySpeciesDefinition = cow_res
		var spawned: bool = _variant_is_true(
			session.call(
				"spawn_incursion_entity",
				&"cow_facade_01",
				cow_def,
				incursion.ufo_spawn_anchor + Vector2(0.0, 10.0),
				96.0,
				1824.0
			)
		)
		assert_true(spawned)

	var raw_entities: Variant = session.call("get_incursion_entities")
	assert_true(raw_entities is Array)
	if raw_entities is Array:
		var entities: Array = raw_entities
		assert_eq(entities.size(), 1)
		if entities.size() == 1 and entities[0] is TerrainEntityState:
			var ent: TerrainEntityState = entities[0]
			ent.cycle_state = TerrainEntityState.CycleState.ABDUCTING

	watch_signals(session)
	session.call("step_incursion_controls", 0.016, incursion.ufo_spawn_anchor, Vector2.ZERO, false)
	session.call("step_incursion_controls", 0.1, incursion.ufo_spawn_anchor, Vector2.ZERO, true)

	assert_signal_emitted(session, "incursion_biomass_changed")
	assert_signal_emitted_with_parameters(session, "incursion_streak_changed", [1])
	assert_signal_emitted(session, "entity_abducted_feedback")
	assert_signal_emitted(session, "blender_sfx_triggered")
	# 25 * 2.0 * 2.0 = 100
	assert_eq(str(session.call("get_incursion_biomass_display")), "100")
	var raw_streak: Variant = session.call("get_incursion_manual_streak")
	assert_true(raw_streak is int)
	if raw_streak is int:
		var streak: int = raw_streak
		assert_eq(streak, 1)

	remove_child(session)
	session.free()


func test_us2_abduction_vocal_signals_and_pause_silencing_contract() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)

	assert_true(
		session.has_signal("abduction_vocal_started"),
		"GameSession must declare signal abduction_vocal_started for SPEC-003 US2"
	)
	assert_true(
		session.has_signal("abduction_vocal_stopped"),
		"GameSession must declare signal abduction_vocal_stopped for SPEC-003 US2"
	)

	assert_true(_variant_is_true(session.call("start_new_game", false)))
	var incursion: IncursionSession = session.call("get_active_incursion")
	assert_not_null(incursion)

	var cow_res: Resource = ResourceLoader.load(
		"res://src/data/entities/cow_large.tres", "EntitySpeciesDefinition"
	)
	assert_true(cow_res is EntitySpeciesDefinition)
	if cow_res is EntitySpeciesDefinition:
		var cow_def: EntitySpeciesDefinition = cow_res
		assert_true(
			_variant_is_true(
				session.call(
					"spawn_incursion_entity",
					&"cow_vocal_facade_01",
					cow_def,
					Vector2(incursion.ufo_spawn_anchor.x, 820.0 - 14.0),
					96.0,
					1824.0
				)
			)
		)

	var raw_entities: Variant = session.call("get_incursion_entities")
	if raw_entities is Array:
		var entities: Array = raw_entities
		if entities.size() == 1 and entities[0] is TerrainEntityState:
			var ent: TerrainEntityState = entities[0]
			ent.cycle_state = TerrainEntityState.CycleState.ABDUCTING

	watch_signals(session)
	session.call("step_incursion_controls", 0.016, incursion.ufo_spawn_anchor, Vector2.ZERO, false)
	session.call("step_incursion_controls", 0.1, incursion.ufo_spawn_anchor, Vector2.ZERO, true)

	assert_signal_emitted(session, "abduction_vocal_started")

	session.call("set_incursion_paused", true)
	assert_signal_emitted(session, "abduction_vocal_stopped")

	remove_child(session)
	session.free()


func _bn_to_float(value: BigNumber) -> float:
	if value == null:
		return 0.0
	return value.mantissa() * pow(10.0, float(value.exponent()))


func test_us1_antimatter_signals_declared_and_start_emits_full_reserve() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)

	assert_true(
		session.has_signal("incursion_antimatter_changed"),
		"GameSession must declare incursion_antimatter_changed for SPEC-004 US1"
	)
	assert_true(
		session.has_signal("incursion_fuel_critical_changed"),
		"GameSession must declare incursion_fuel_critical_changed for SPEC-004 US1"
	)

	watch_signals(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))
	assert_signal_emitted_with_parameters(
		session, "incursion_antimatter_changed", [20.0, 20.0, 1.0]
	)
	assert_signal_emitted_with_parameters(session, "incursion_fuel_critical_changed", [false])

	var incursion: IncursionSession = session.call("get_active_incursion")
	assert_not_null(incursion)
	if incursion != null:
		assert_not_null(incursion.antimatter, "Active incursion must compose AntimatterReserve")
		assert_almost_eq(
			session.get_tracked_antimatter_seconds(),
			_bn_to_float(incursion.antimatter.remaining_seconds),
			1e-6,
			"get_tracked_antimatter_seconds() must be backed by the reserve"
		)
	assert_almost_eq(session.get_tracked_antimatter_seconds(), 20.0, 1e-6)

	remove_child(session)
	session.free()


func test_us1_process_emits_antimatter_progress_and_tracks_reserve() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))
	watch_signals(session)

	session._process(1.0)
	assert_almost_eq(
		session.get_tracked_antimatter_seconds(),
		19.75,
		1e-5,
		"Frame spike must be clamped by SimulationEngine MAX_FRAME_DELTA"
	)
	assert_signal_emitted(session, "incursion_antimatter_changed")
	var params: Array = get_signal_parameters(session, "incursion_antimatter_changed")
	assert_eq(params.size(), 3)
	if params.size() == 3:
		assert_almost_eq(float(params[0]), 19.75, 1e-5)
		assert_almost_eq(float(params[1]), 20.0, 1e-5)
		assert_almost_eq(float(params[2]), 0.9875, 1e-5)

	var incursion: IncursionSession = session.call("get_active_incursion")
	if incursion != null:
		assert_almost_eq(
			session.get_tracked_antimatter_seconds(),
			_bn_to_float(incursion.antimatter.remaining_seconds),
			1e-6
		)

	remove_child(session)
	session.free()


func test_us1_pause_freezes_reserve_and_emits_antimatter_signals() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))
	session._process(1.0)

	watch_signals(session)
	session.call("set_incursion_paused", true)
	assert_signal_emitted(session, "incursion_antimatter_changed")
	assert_signal_emitted(session, "incursion_fuel_critical_changed")

	var frozen: float = session.get_tracked_antimatter_seconds()
	session._process(1.0)
	assert_almost_eq(
		session.get_tracked_antimatter_seconds(), frozen, 1e-6, "Paused reserve must not drain"
	)

	session.call("set_incursion_paused", false)
	session._process(0.25)
	assert_almost_eq(
		session.get_tracked_antimatter_seconds(),
		frozen - 0.25,
		1e-5,
		"Resuming must not apply delta accumulated while paused"
	)

	remove_child(session)
	session.free()


func test_us1_fuel_critical_signal_emitted_when_crossing_threshold() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))
	watch_signals(session)

	for _i: int in range(61):
		session._process(1.0)

	assert_signal_emitted_with_parameters(session, "incursion_fuel_critical_changed", [true])
	assert_between(
		session.get_tracked_antimatter_seconds(), 0.0, 20.0, "Reserve must stay in bounds"
	)

	remove_child(session)
	session.free()


func test_us2_retreat_signals_auto_liquidation_and_incursion_end_on_antimatter_depletion() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	session.set_process(false)

	var expected_signals: Array[String] = [
		"incursion_retreat_started",
		"incursion_invulnerability_changed",
	]
	for sig_name: String in expected_signals:
		assert_true(
			session.has_signal(sig_name), "GameSession must declare signal %s" % sig_name
		)

	assert_true(_variant_is_true(session.call("start_new_game", false)))
	var incursion: IncursionSession = session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		remove_child(session)
		session.free()
		return

	var biomass_gain: BigNumber = BigNumber.try_parse(5.0, 2)
	var scrap_gain: BigNumber = BigNumber.try_parse(3.0, 1)
	incursion.add_pending_loot(biomass_gain, scrap_gain)
	watch_signals(session)

	# Drain the full 20 s reserve; the last tick must close the round.
	for _i: int in range(80):
		session._process(0.25)
	assert_true(incursion.is_finished, "Depleting Antimatter must finish the active incursion")
	assert_eq(
		incursion.finish_reason,
		IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA,
		"Automatic closure must use AGOTAMIENTO_ANTIMATERIA"
	)
	assert_signal_emitted_with_parameters(
		session,
		"incursion_retreat_started",
		[IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA]
	)
	assert_signal_emitted_with_parameters(
		session, "incursion_invulnerability_changed", [true]
	)
	assert_signal_emit_count(
		session,
		"incursion_retreat_started",
		1,
		"Retreat start must be emitted exactly once"
	)

	# Advance the deterministic retreat to completion.
	for _i: int in range(8):
		session._process(0.25)
	assert_almost_eq(
		incursion.retreat_progress, 1.0, 1e-6, "Retreat must complete at progress 1.0"
	)
	assert_signal_emitted_with_parameters(session, "incursion_ended", [false])
	assert_signal_emitted_with_parameters(
		session, "screen_requested", [GameSessionScript.Screen.MOTHERSHIP]
	)

	var state: GameState = session.get_game_state()
	assert_true(
		state.biomass.eq(biomass_gain),
		"Automatic liquidation must credit pending biomass exactly once"
	)
	assert_true(
		state.scrap.eq(scrap_gain), "Automatic liquidation must credit pending scrap exactly once"
	)

	remove_child(session)
	session.free()


func _read_saved_payload() -> Dictionary:
	var save_path: String = SaveStore.DEFAULT_SAVE_DIR.path_join("save.json")
	if not FileAccess.file_exists(save_path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not (parsed is Dictionary):
		return {}
	var root: Dictionary = parsed
	var payload: Variant = root.get("payload", {})
	return payload if payload is Dictionary else {}


func test_us3_catalog_includes_suction_force_and_exact_balance_purchase_is_atomic() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)

	var ids: Array[StringName] = []
	for def: UpgradeDefinition in session.get_upgrade_definitions():
		ids.append(def.id)
	assert_true(
		ids.has(&"suction_force"), "Upgrade catalog must include suction_force for US3"
	)

	assert_true(_variant_is_true(session.call("start_new_game", false)))
	var definition: UpgradeDefinition = null
	for def: UpgradeDefinition in session.get_upgrade_definitions():
		if def.id == &"suction_force":
			definition = def
	assert_not_null(definition)
	if definition == null:
		remove_child(session)
		session.free()
		return
	var cost: BigNumber = UpgradeCalculator.calculate_cost(definition, 0)
	# Fund the account with exactly the first upgrade cost (10).
	assert_true(
		_variant_is_true(session.call("complete_incursion", cost, BigNumber.zero(), null, false))
	)

	watch_signals(session)
	assert_true(
		_variant_is_true(session.call("purchase_upgrade", &"suction_force")),
		"Purchase must succeed with a balance exactly equal to the cost"
	)
	assert_signal_emitted_with_parameters(session, "upgrade_purchased", [&"suction_force", 1])
	assert_signal_emitted(session, "save_completed")
	assert_eq(session.get_game_state().get_upgrade_level(&"suction_force"), 1)
	assert_true(
		session.get_game_state().biomass.eq(BigNumber.zero()),
		"Exact-cost purchase must leave a zero balance"
	)

	var payload: Dictionary = _read_saved_payload()
	assert_eq(int(payload.get("last_saved_utc", -1)), 1796683200)
	var levels: Variant = payload.get("upgrade_levels", {})
	assert_true(levels is Dictionary)
	if levels is Dictionary:
		var levels_dict: Dictionary = levels
		assert_eq(int(levels_dict.get("suction_force", -1)), 1)

	remove_child(session)
	session.free()


func test_us3_invalid_purchases_by_funds_and_max_level_leave_state_untouched() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))

	watch_signals(session)
	assert_false(
		_variant_is_true(session.call("purchase_upgrade", &"suction_force")),
		"Purchase must fail with insufficient biomass"
	)
	assert_signal_not_emitted(session, "upgrade_purchased")
	assert_eq(session.get_game_state().get_upgrade_level(&"suction_force"), 0)

	# Fund generously so the max-level boundary is the only blocker.
	assert_true(
		_variant_is_true(
			session.call(
				"complete_incursion", BigNumber.try_parse(1.0, 12), BigNumber.zero(), null, false
			)
		)
	)
	for _i: int in range(10):
		assert_true(_variant_is_true(session.call("purchase_upgrade", &"suction_force")))
	assert_eq(session.get_game_state().get_upgrade_level(&"suction_force"), 10)
	var biomass_before: BigNumber = session.get_game_state().biomass
	assert_signal_emit_count(session, "upgrade_purchased", 10)

	assert_false(
		_variant_is_true(session.call("purchase_upgrade", &"suction_force")),
		"Purchase must fail at max level"
	)
	assert_signal_emit_count(session, "upgrade_purchased", 10)
	assert_eq(session.get_game_state().get_upgrade_level(&"suction_force"), 10)
	assert_true(
		session.get_game_state().biomass.eq(biomass_before),
		"Failed max-level purchase must not mutate the balance"
	)

	remove_child(session)
	session.free()


func test_us3_incursion_snapshot_applies_resolved_suction_params() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))

	var base_incursion: IncursionSession = session.get_active_incursion()
	assert_not_null(base_incursion)
	if base_incursion == null:
		remove_child(session)
		session.free()
		return
	assert_almost_eq(
		base_incursion.abduction_controller.params.suction_power,
		IncursionAbductionParams.BASE_SUCTION_POWER,
		1e-5,
		"Level 0 snapshot must keep base suction power"
	)
	assert_almost_eq(
		base_incursion.abduction_controller.params.max_weight_capacity,
		IncursionAbductionParams.BASE_MAX_WEIGHT_CAPACITY,
		1e-5
	)

	var definition: UpgradeDefinition = null
	for def: UpgradeDefinition in session.get_upgrade_definitions():
		if def.id == &"suction_force":
			definition = def
	assert_not_null(definition)
	if definition == null:
		remove_child(session)
		session.free()
		return
	var cost: BigNumber = UpgradeCalculator.calculate_cost(definition, 0)
	assert_true(
		_variant_is_true(session.call("complete_incursion", cost, BigNumber.zero(), null, false))
	)
	assert_true(_variant_is_true(session.call("purchase_upgrade", &"suction_force")))
	assert_true(_variant_is_true(session.call("start_incursion")))

	var incursion: IncursionSession = session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		remove_child(session)
		session.free()
		return
	assert_almost_eq(
		incursion.abduction_controller.params.suction_power,
		IncursionAbductionParams.BASE_SUCTION_POWER * 1.25,
		1e-5,
		"Level 1 snapshot must scale suction power by 1.25"
	)
	assert_almost_eq(
		incursion.abduction_controller.params.max_weight_capacity,
		IncursionAbductionParams.BASE_MAX_WEIGHT_CAPACITY * 1.25,
		1e-5,
		"Level 1 snapshot must scale weight capacity by 1.25"
	)

	remove_child(session)
	session.free()


func test_us4_catalog_includes_metabolism_and_exact_balance_purchase_is_atomic() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)

	var ids: Array[StringName] = []
	for def: UpgradeDefinition in session.get_upgrade_definitions():
		ids.append(def.id)
	assert_true(
		ids.has(&"metabolism"), "Upgrade catalog must include metabolism for US4"
	)

	assert_true(_variant_is_true(session.call("start_new_game", false)))
	var definition: UpgradeDefinition = null
	for def: UpgradeDefinition in session.get_upgrade_definitions():
		if def.id == &"metabolism":
			definition = def
	assert_not_null(definition)
	if definition == null:
		remove_child(session)
		session.free()
		return
	var cost: BigNumber = UpgradeCalculator.calculate_cost(definition, 0)
	assert_true(
		_variant_is_true(session.call("complete_incursion", cost, BigNumber.zero(), null, false))
	)

	watch_signals(session)
	assert_true(
		_variant_is_true(session.call("purchase_upgrade", &"metabolism")),
		"Metabolism purchase must succeed with a balance exactly equal to the cost"
	)
	assert_signal_emitted_with_parameters(session, "upgrade_purchased", [&"metabolism", 1])
	assert_signal_emitted(session, "save_completed")
	assert_eq(session.get_game_state().get_upgrade_level(&"metabolism"), 1)
	assert_true(
		session.get_game_state().biomass.eq(BigNumber.zero()),
		"Exact-cost metabolism purchase must leave a zero balance"
	)

	var payload: Dictionary = _read_saved_payload()
	var levels: Variant = payload.get("upgrade_levels", {})
	assert_true(levels is Dictionary)
	if levels is Dictionary:
		var levels_dict: Dictionary = levels
		assert_eq(int(levels_dict.get("metabolism", -1)), 1)

	remove_child(session)
	session.free()


func test_us4_invalid_metabolism_purchases_leave_state_untouched() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))

	watch_signals(session)
	assert_false(
		_variant_is_true(session.call("purchase_upgrade", &"metabolism")),
		"Metabolism purchase must fail with insufficient biomass"
	)
	assert_signal_not_emitted(session, "upgrade_purchased")
	assert_eq(session.get_game_state().get_upgrade_level(&"metabolism"), 0)

	assert_true(
		_variant_is_true(
			session.call(
				"complete_incursion", BigNumber.try_parse(1.0, 12), BigNumber.zero(), null, false
			)
		)
	)
	for _i: int in range(10):
		assert_true(_variant_is_true(session.call("purchase_upgrade", &"metabolism")))
	assert_eq(session.get_game_state().get_upgrade_level(&"metabolism"), 10)
	assert_signal_emit_count(session, "upgrade_purchased", 10)

	assert_false(
		_variant_is_true(session.call("purchase_upgrade", &"metabolism")),
		"Metabolism purchase must fail at max level"
	)
	assert_signal_emit_count(session, "upgrade_purchased", 10)
	assert_eq(session.get_game_state().get_upgrade_level(&"metabolism"), 10)

	remove_child(session)
	session.free()


func test_us4_incursion_snapshot_applies_resolved_metabolism_multiplier() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))

	var base_incursion: IncursionSession = session.get_active_incursion()
	assert_not_null(base_incursion)
	if base_incursion == null:
		remove_child(session)
		session.free()
		return
	assert_almost_eq(
		base_incursion.abduction_controller.params.metabolism_multiplier,
		1.0,
		1e-5,
		"Internal level 0 must keep a neutral metabolism multiplier"
	)

	var definition: UpgradeDefinition = null
	for def: UpgradeDefinition in session.get_upgrade_definitions():
		if def.id == &"metabolism":
			definition = def
	assert_not_null(definition)
	if definition == null:
		remove_child(session)
		session.free()
		return
	var cost: BigNumber = UpgradeCalculator.calculate_cost(definition, 0)
	assert_true(
		_variant_is_true(session.call("complete_incursion", cost, BigNumber.zero(), null, false))
	)
	assert_true(_variant_is_true(session.call("purchase_upgrade", &"metabolism")))
	assert_true(_variant_is_true(session.call("start_incursion")))

	var incursion: IncursionSession = session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		remove_child(session)
		session.free()
		return
	assert_almost_eq(
		incursion.abduction_controller.params.metabolism_multiplier,
		2.0,
		1e-5,
		"Internal level 1 (display level 2) must resolve metabolism multiplier to 2.0"
	)

	remove_child(session)
	session.free()
