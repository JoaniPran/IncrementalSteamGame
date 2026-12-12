extends Node2D

const MAIN_MENU_SCENE: PackedScene = preload("res://src/ui/main_menu/MainMenu.tscn")
const INCURSION_ZONE_1_SCENE: PackedScene = preload("res://src/ui/incursion/IncursionZone1.tscn")
const MOTHERSHIP_SCENE: PackedScene = preload("res://src/ui/mothership/Mothership.tscn")
const DEBUG_OVERLAY_SCENE_PATH: String = "res://src/ui/debug/DebugOverlay.tscn"

var _debug_overlay: Node = null

@onready var _screen_host: Node2D = %ScreenHost
@onready var _overlay_layer: CanvasLayer = %OverlayLayer


func _ready() -> void:
	if not GameSession.screen_requested.is_connected(_on_screen_requested):
		var err: Error = GameSession.screen_requested.connect(_on_screen_requested)
		assert(err == OK)
	_on_screen_requested(GameSession.Screen.MAIN_MENU)
	if GameSession.is_debug_tools_enabled():
		_mount_debug_overlay()


func _mount_debug_overlay() -> void:
	if _debug_overlay != null:
		return
	if ResourceLoader.exists(DEBUG_OVERLAY_SCENE_PATH):
		var debug_scene: PackedScene = load(DEBUG_OVERLAY_SCENE_PATH) as PackedScene
		if debug_scene != null:
			_debug_overlay = debug_scene.instantiate()
			add_child(_debug_overlay)
			return
	var placeholder: CanvasLayer = CanvasLayer.new()
	placeholder.name = "DebugOverlay"
	placeholder.layer = 120
	placeholder.process_mode = Node.PROCESS_MODE_ALWAYS
	placeholder.visible = false
	_debug_overlay = placeholder
	add_child(_debug_overlay)


func _exit_tree() -> void:
	if GameSession.screen_requested.is_connected(_on_screen_requested):
		GameSession.screen_requested.disconnect(_on_screen_requested)


func get_screen_host() -> Node2D:
	return _screen_host


func get_overlay_layer() -> CanvasLayer:
	return _overlay_layer


func mount_screen(screen_scene: PackedScene) -> Node:
	for child: Node in _screen_host.get_children():
		_screen_host.remove_child(child)
		child.queue_free()

	var instance: Node = screen_scene.instantiate()
	_screen_host.add_child(instance)
	return instance


func _on_screen_requested(target_screen: GameSession.Screen) -> void:
	var mounted: Node = null
	match target_screen:
		GameSession.Screen.MAIN_MENU:
			mounted = mount_screen(MAIN_MENU_SCENE)
		GameSession.Screen.INCURSION_ZONE_1:
			mounted = mount_screen(INCURSION_ZONE_1_SCENE)
		GameSession.Screen.MOTHERSHIP:
			mounted = mount_screen(MOTHERSHIP_SCENE)
		_:
			pass
	if mounted == null:
		return
