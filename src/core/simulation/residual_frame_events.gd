class_name ResidualFrameEvents
extends RefCounted

var spawn_batch: Array[Dictionary] = []
var recycled: Array[StringName] = []
var purged: Array[StringName] = []


func clear() -> void:
	spawn_batch.clear()
	recycled.clear()
	purged.clear()
