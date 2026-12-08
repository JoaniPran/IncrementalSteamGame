class_name MockPlatformBackend
extends PlatformBackend

var _locale: String = "es"
var _unlocked_achievements: Dictionary[StringName, bool] = {}
var _rich_presence: Dictionary[String, String] = {}


func is_steam_active() -> bool:
	return false


func get_platform_locale() -> String:
	return _locale


func set_mock_locale(locale: String) -> void:
	_locale = locale if not locale.is_empty() else "es"


func unlock_achievement(achievement_id: StringName) -> bool:
	if String(achievement_id).is_empty():
		return false
	_unlocked_achievements[achievement_id] = true
	return true


func is_achievement_unlocked(achievement_id: StringName) -> bool:
	if not _unlocked_achievements.has(achievement_id):
		return false
	return _unlocked_achievements[achievement_id]


func set_rich_presence(status_key: String, value: String) -> void:
	if status_key.is_empty():
		return
	_rich_presence[status_key] = value


func get_rich_presence(status_key: String) -> String:
	if not _rich_presence.has(status_key):
		return ""
	return _rich_presence[status_key]
