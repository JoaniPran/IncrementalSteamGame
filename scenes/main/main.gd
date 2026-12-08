extends Node2D

@onready var _screen_host: Node2D = %ScreenHost
@onready var _overlay_layer: CanvasLayer = %OverlayLayer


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
