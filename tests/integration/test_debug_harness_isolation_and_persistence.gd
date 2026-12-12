extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/Main.tscn")


func before_each() -> void:
	GameSession.configure_debug_tools_enabled(false)


func after_each() -> void:
	GameSession.configure_debug_tools_enabled(false)


func test_main_mounts_zero_debug_overlay_nodes_when_debug_tools_disabled() -> void:
	GameSession.configure_debug_tools_enabled(false)

	var main_instance: Node = MAIN_SCENE.instantiate()
	add_child(main_instance)

	var debug_overlay: Node = main_instance.find_child("DebugOverlay", true, false)
	assert_null(
		debug_overlay,
		"Main.tscn must not mount any DebugOverlay node when ENABLE_DEBUG_TOOLS is false"
	)

	remove_child(main_instance)
	main_instance.free()


func test_main_mounts_debug_overlay_after_boot_when_debug_tools_enabled() -> void:
	GameSession.configure_debug_tools_enabled(true)

	var main_instance: Node = MAIN_SCENE.instantiate()
	add_child(main_instance)

	var debug_overlay: Node = main_instance.find_child("DebugOverlay", true, false)
	assert_not_null(
		debug_overlay,
		"Main.tscn must mount DebugOverlay after boot when ENABLE_DEBUG_TOOLS is true"
	)

	remove_child(main_instance)
	main_instance.free()
