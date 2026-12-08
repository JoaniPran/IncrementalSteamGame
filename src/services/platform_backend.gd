class_name PlatformBackend
extends RefCounted


func is_steam_active() -> bool:
	return false


func get_platform_locale() -> String:
	return "es"


func unlock_achievement(_achievement_id: StringName) -> bool:
	return false


func set_rich_presence(_status_key: String, _value: String) -> void:
	return
