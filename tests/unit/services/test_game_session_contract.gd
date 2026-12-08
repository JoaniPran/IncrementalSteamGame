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
	assert_signal_emitted_with_parameters(
		session,
		"save_completed",
		[1796683200],
		"start_new_game must trigger autosave and emit save_completed"
	)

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
