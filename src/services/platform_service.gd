extends Node

var _backend: PlatformBackend = null


func _ready() -> void:
	_ensure_backend()


func is_bootstrap_ready() -> bool:
	return get_backend() != null


func get_backend() -> PlatformBackend:
	_ensure_backend()
	return _backend


func set_backend(backend: PlatformBackend) -> void:
	_backend = backend if backend != null else MockPlatformBackend.new()


func is_steam_active() -> bool:
	return get_backend().is_steam_active()


func get_platform_locale() -> String:
	return get_backend().get_platform_locale()


func unlock_achievement(achievement_id: StringName) -> bool:
	return get_backend().unlock_achievement(achievement_id)


func set_rich_presence(status_key: String, value: String) -> void:
	get_backend().set_rich_presence(status_key, value)


func _ensure_backend() -> void:
	if _backend == null:
		_backend = MockPlatformBackend.new()
