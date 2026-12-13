extends Node2D

const MAIN_MENU_SCENE: PackedScene = preload("res://src/ui/main_menu/MainMenu.tscn")
const INCURSION_ZONE_1_SCENE: PackedScene = preload("res://src/ui/incursion/IncursionZone1.tscn")
const MOTHERSHIP_SCENE: PackedScene = preload("res://src/ui/mothership/Mothership.tscn")
const DEBUG_OVERLAY_SCENE_PATH: String = "res://src/ui/debug/DebugOverlay.tscn"
const SCREEN_TRANSITION_DURATION_SEC: float = 0.25

var _debug_overlay: Node = null
var _transition_tween: Tween = null
var _has_mounted_initial_screen: bool = false

@onready var _screen_host: Node2D = %ScreenHost
@onready var _overlay_layer: CanvasLayer = %OverlayLayer
@onready var _transition_fade_rect: ColorRect = %TransitionFadeRect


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


func _resolve_screen_scene(target_screen: GameSession.Screen) -> PackedScene:
	match target_screen:
		GameSession.Screen.MAIN_MENU:
			return MAIN_MENU_SCENE
		GameSession.Screen.INCURSION_ZONE_1:
			return INCURSION_ZONE_1_SCENE
		GameSession.Screen.MOTHERSHIP:
			return MOTHERSHIP_SCENE
		_:
			return null


func _on_screen_requested(target_screen: GameSession.Screen) -> void:
	var target_scene: PackedScene = _resolve_screen_scene(target_screen)
	if target_scene == null:
		return
	if not _has_mounted_initial_screen:
		_has_mounted_initial_screen = true
		@warning_ignore("return_value_discarded")
		mount_screen(target_scene)
		_play_fade_in(SCREEN_TRANSITION_DURATION_SEC)
		return
	_transition_to_screen(target_scene)


func _play_fade_in(duration_sec: float) -> void:
	if _transition_fade_rect == null:
		return
	if _transition_tween != null and _transition_tween.is_valid():
		_transition_tween.kill()
	_transition_fade_rect.color.a = 1.0
	_transition_tween = create_tween()
	@warning_ignore("return_value_discarded")
	_transition_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	@warning_ignore("return_value_discarded")
	_transition_tween.set_trans(Tween.TRANS_SINE)
	@warning_ignore("return_value_discarded")
	_transition_tween.set_ease(Tween.EASE_OUT)
	@warning_ignore("return_value_discarded")
	_transition_tween.tween_property(_transition_fade_rect, "color:a", 0.0, duration_sec)


func _transition_to_screen(target_scene: PackedScene) -> void:
	if _transition_fade_rect == null:
		@warning_ignore("return_value_discarded")
		mount_screen(target_scene)
		return
	if _transition_tween != null and _transition_tween.is_valid():
		_transition_tween.kill()
	var half_duration: float = SCREEN_TRANSITION_DURATION_SEC * 0.5
	_transition_tween = create_tween()
	@warning_ignore("return_value_discarded")
	_transition_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	@warning_ignore("return_value_discarded")
	_transition_tween.set_trans(Tween.TRANS_SINE)
	@warning_ignore("return_value_discarded")
	_transition_tween.set_ease(Tween.EASE_IN_OUT)
	@warning_ignore("return_value_discarded")
	_transition_tween.tween_property(_transition_fade_rect, "color:a", 1.0, half_duration)
	@warning_ignore("return_value_discarded")
	_transition_tween.tween_callback(_swap_mounted_screen.bind(target_scene))
	@warning_ignore("return_value_discarded")
	_transition_tween.tween_property(_transition_fade_rect, "color:a", 0.0, half_duration)


func _swap_mounted_screen(target_scene: PackedScene) -> void:
	@warning_ignore("return_value_discarded")
	mount_screen(target_scene)
