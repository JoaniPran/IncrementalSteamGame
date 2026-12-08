extends GutTest

var _temp_cfg_path: String = ""


func before_each() -> void:
	_temp_cfg_path = "user://test_settings_%d.cfg" % Time.get_ticks_usec()


func after_each() -> void:
	if FileAccess.file_exists(_temp_cfg_path):
		if DirAccess.remove_absolute(_temp_cfg_path) != OK:
			push_warning("Could not clean temp settings file: %s" % _temp_cfg_path)


func test_settings_state_defaults_and_constructor_clamping() -> void:
	var defaults: SettingsState = SettingsState.create_defaults()
	assert_eq(defaults.master_volume_percent, 100)
	assert_eq(defaults.music_volume_percent, 100)
	assert_eq(defaults.sfx_volume_percent, 100)
	assert_eq(defaults.satirical_gore_enabled, true)

	var clamped: SettingsState = SettingsState.new(-25, 180, 45, false)
	assert_eq(clamped.master_volume_percent, 0, "Negative volume must clamp to 0")
	assert_eq(clamped.music_volume_percent, 100, "Volume >100 must clamp to 100")
	assert_eq(clamped.sfx_volume_percent, 45, "Valid volume in [0, 100] must be preserved")
	assert_eq(clamped.satirical_gore_enabled, false)


func test_settings_store_missing_file_returns_defaults_and_round_trips_cleanly() -> void:
	var store: SettingsStore = SettingsStore.new(_temp_cfg_path)
	assert_eq(store.get_settings_path(), _temp_cfg_path)

	var initial: SettingsState = store.load_settings()
	assert_eq(initial.master_volume_percent, 100)
	assert_eq(initial.music_volume_percent, 100)
	assert_eq(initial.sfx_volume_percent, 100)
	assert_eq(initial.satirical_gore_enabled, true)

	var custom: SettingsState = SettingsState.new(40, 65, 0, false)
	assert_eq(store.save_settings(custom), OK, "Saving valid SettingsState must return OK")

	var reloaded: SettingsState = store.load_settings()
	assert_eq(reloaded.master_volume_percent, 40)
	assert_eq(reloaded.music_volume_percent, 65)
	assert_eq(reloaded.sfx_volume_percent, 0)
	assert_eq(reloaded.satirical_gore_enabled, false)


func test_settings_store_recovers_silently_from_corrupt_or_out_of_range_file() -> void:
	var f_bad: FileAccess = FileAccess.open(_temp_cfg_path, FileAccess.WRITE)
	assert_true(f_bad.store_string("[[[CORRUPT_NOT_INI === ???"))
	f_bad.close()

	var store: SettingsStore = SettingsStore.new(_temp_cfg_path)
	var recovered: SettingsState = store.load_settings()
	assert_eq(recovered.master_volume_percent, 100)
	assert_eq(recovered.music_volume_percent, 100)
	assert_eq(recovered.sfx_volume_percent, 100)
	assert_eq(recovered.satirical_gore_enabled, true)

	var raw_out_of_range: String = (
		"\n"
		. join(
			[
				"[audio]",
				"master_volume=-99",
				"music_volume=250",
				"[gameplay]",
				'satirical_gore_enabled="not_a_bool"',
			]
		)
	)
	var f_range: FileAccess = FileAccess.open(_temp_cfg_path, FileAccess.WRITE)
	assert_true(f_range.store_string(raw_out_of_range))
	f_range.close()

	var sanitized: SettingsState = store.load_settings()
	assert_eq(sanitized.master_volume_percent, 0, "Out-of-range negative INI key clamps to 0")
	assert_eq(sanitized.music_volume_percent, 100, "Out-of-range >100 INI key clamps to 100")
	assert_eq(sanitized.sfx_volume_percent, 100, "Missing sfx_volume key falls back to 100")
	assert_eq(sanitized.satirical_gore_enabled, true, "Invalid bool falls back to true")
