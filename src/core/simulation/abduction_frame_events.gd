class_name AbductionFrameEvents
extends RefCounted

var captured_events: Array[Dictionary] = []
var released_entity_ids: Array[StringName] = []
var vocal_started: Array[Dictionary] = []
var vocal_stopped: Array[Dictionary] = []
var blender_bursts: Array[Dictionary] = []
var magnetic_tension_started: Array[Dictionary] = []
var magnetic_tension_stopped: Array[Dictionary] = []
var metallic_landings: Array[Dictionary] = []
var metallic_impacts: Array[Dictionary] = []
var beam_overloaded: bool = false
var streak_reset: bool = false


func clear() -> void:
	captured_events.clear()
	released_entity_ids.clear()
	vocal_started.clear()
	vocal_stopped.clear()
	blender_bursts.clear()
	magnetic_tension_started.clear()
	magnetic_tension_stopped.clear()
	metallic_landings.clear()
	metallic_impacts.clear()
	beam_overloaded = false
	streak_reset = false
