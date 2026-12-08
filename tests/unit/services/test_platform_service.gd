extends GutTest

const PlatformServiceScript = preload("res://src/services/platform_service.gd")


func test_base_platform_backend_defaults_are_safe_noops() -> void:
	var base_backend: PlatformBackend = PlatformBackend.new()
	assert_false(base_backend.is_steam_active())
	assert_eq(base_backend.get_platform_locale(), "es")
	assert_false(base_backend.unlock_achievement(&"any_id"))
	base_backend.set_rich_presence("status", "testing")


func test_platform_service_falls_back_to_mock_backend_without_steam_client() -> void:
	var service: PlatformServiceScript = PlatformServiceScript.new()
	add_child(service)
	assert_false(service.is_steam_active(), "Headless runtime must use MockPlatformBackend")
	assert_true(
		service.get_backend() is MockPlatformBackend,
		"Default active backend without Steam must be MockPlatformBackend"
	)
	assert_eq(service.get_platform_locale(), "es")

	assert_false(
		service.unlock_achievement(&""), "Empty achievement ID must be rejected deterministically"
	)
	assert_true(service.unlock_achievement(&"first_incursion"))
	service.set_rich_presence("zone", "Zone 1: Micro / Garden")

	var mock: MockPlatformBackend = service.get_backend() as MockPlatformBackend
	assert_true(mock.is_achievement_unlocked(&"first_incursion"))
	assert_eq(mock.get_rich_presence("zone"), "Zone 1: Micro / Garden")

	mock.set_mock_locale("en")
	assert_eq(service.get_platform_locale(), "en")

	var custom_mock: MockPlatformBackend = MockPlatformBackend.new()
	service.set_backend(custom_mock)
	assert_eq(service.get_backend(), custom_mock)

	remove_child(service)
	service.free()
