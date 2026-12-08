class_name SettingsState
extends RefCounted

const DEFAULT_VOLUME_PERCENT: int = 100
const MIN_VOLUME_PERCENT: int = 0
const MAX_VOLUME_PERCENT: int = 100
const DEFAULT_SATIRICAL_GORE: bool = true

var master_volume_percent: int = DEFAULT_VOLUME_PERCENT
var music_volume_percent: int = DEFAULT_VOLUME_PERCENT
var sfx_volume_percent: int = DEFAULT_VOLUME_PERCENT
var satirical_gore_enabled: bool = DEFAULT_SATIRICAL_GORE


func _init(
	master_pct: int = DEFAULT_VOLUME_PERCENT,
	music_pct: int = DEFAULT_VOLUME_PERCENT,
	sfx_pct: int = DEFAULT_VOLUME_PERCENT,
	gore_enabled: bool = DEFAULT_SATIRICAL_GORE
) -> void:
	master_volume_percent = clampi(master_pct, MIN_VOLUME_PERCENT, MAX_VOLUME_PERCENT)
	music_volume_percent = clampi(music_pct, MIN_VOLUME_PERCENT, MAX_VOLUME_PERCENT)
	sfx_volume_percent = clampi(sfx_pct, MIN_VOLUME_PERCENT, MAX_VOLUME_PERCENT)
	satirical_gore_enabled = gore_enabled


static func create_defaults() -> SettingsState:
	return SettingsState.new()
