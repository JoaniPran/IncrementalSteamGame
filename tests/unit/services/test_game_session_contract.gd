extends GutTest

const GameSessionScript = preload("res://src/services/game_session.gd")

var _temp_settings_path: String = ""


func before_each() -> void:
	_temp_settings_path = "user://test_gs_settings_%d.cfg" % Time.get_ticks_usec()
	var layout_res: Resource = ResourceLoader.load(
		"res://default_bus_layout.tres", "AudioBusLayout"
	)
	if layout_res is AudioBusLayout:
		var layout: AudioBusLayout = layout_res
		AudioServer.set_bus_layout(layout)


func after_each() -> void:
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
