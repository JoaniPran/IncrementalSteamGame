class_name SettingsStore
extends RefCounted

const DEFAULT_SETTINGS_PATH: String = "user://settings.cfg"
const SECTION_AUDIO: String = "audio"
const SECTION_GAMEPLAY: String = "gameplay"
const KEY_MASTER_VOLUME: String = "master_volume"
const KEY_MUSIC_VOLUME: String = "music_volume"
const KEY_SFX_VOLUME: String = "sfx_volume"
const KEY_SATIRICAL_GORE: String = "satirical_gore_enabled"

var _settings_path: String = DEFAULT_SETTINGS_PATH


func _init(settings_path: String = DEFAULT_SETTINGS_PATH) -> void:
	_settings_path = settings_path


func get_settings_path() -> String:
	return _settings_path


func load_settings() -> SettingsState:
	if not FileAccess.file_exists(_settings_path):
		return SettingsState.create_defaults()

	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(_settings_path) != OK:
		return SettingsState.create_defaults()

	var master_pct: int = _read_clamped_volume(cfg, KEY_MASTER_VOLUME)
	var music_pct: int = _read_clamped_volume(cfg, KEY_MUSIC_VOLUME)
	var sfx_pct: int = _read_clamped_volume(cfg, KEY_SFX_VOLUME)
	var gore_enabled: bool = _read_gore_flag(cfg)
	return SettingsState.new(master_pct, music_pct, sfx_pct, gore_enabled)


func save_settings(state: SettingsState) -> Error:
	var target: SettingsState = state if state != null else SettingsState.create_defaults()
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value(SECTION_AUDIO, KEY_MASTER_VOLUME, target.master_volume_percent)
	cfg.set_value(SECTION_AUDIO, KEY_MUSIC_VOLUME, target.music_volume_percent)
	cfg.set_value(SECTION_AUDIO, KEY_SFX_VOLUME, target.sfx_volume_percent)
	cfg.set_value(SECTION_GAMEPLAY, KEY_SATIRICAL_GORE, target.satirical_gore_enabled)
	return cfg.save(_settings_path)


func _read_clamped_volume(cfg: ConfigFile, key: String) -> int:
	if not cfg.has_section_key(SECTION_AUDIO, key):
		return SettingsState.DEFAULT_VOLUME_PERCENT
	var raw_val: Variant = cfg.get_value(SECTION_AUDIO, key, SettingsState.DEFAULT_VOLUME_PERCENT)
	if raw_val is int:
		var parsed_int: int = str(raw_val).to_int()
		return clampi(
			parsed_int, SettingsState.MIN_VOLUME_PERCENT, SettingsState.MAX_VOLUME_PERCENT
		)
	if raw_val is float:
		var rounded: int = roundi(str(raw_val).to_float())
		return clampi(rounded, SettingsState.MIN_VOLUME_PERCENT, SettingsState.MAX_VOLUME_PERCENT)
	return SettingsState.DEFAULT_VOLUME_PERCENT


func _read_gore_flag(cfg: ConfigFile) -> bool:
	if not cfg.has_section_key(SECTION_GAMEPLAY, KEY_SATIRICAL_GORE):
		return SettingsState.DEFAULT_SATIRICAL_GORE
	var raw_val: Variant = cfg.get_value(
		SECTION_GAMEPLAY, KEY_SATIRICAL_GORE, SettingsState.DEFAULT_SATIRICAL_GORE
	)
	if raw_val is bool:
		return str(raw_val) == "true"
	return SettingsState.DEFAULT_SATIRICAL_GORE
