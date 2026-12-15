class_name ThreatFrameEvents
extends RefCounted

var telegraph_started: Array[Dictionary] = []
var attack_launched: Array[Dictionary] = []
var reclassified_passive: Array[Dictionary] = []
var projectiles_spawned: Array[Dictionary] = []
var ufo_hits: Array[Dictionary] = []


func is_empty() -> bool:
	return (
		telegraph_started.is_empty()
		and attack_launched.is_empty()
		and reclassified_passive.is_empty()
		and projectiles_spawned.is_empty()
		and ufo_hits.is_empty()
	)
