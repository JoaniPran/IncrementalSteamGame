class_name AbductionPolyphonyTracker
extends RefCounted

const MAX_PANIC_VOICES: int = 3
const MAX_BLENDER_LAYERS: int = 3
const MAX_MAGNETIC_TENSION_VOICES: int = 3
const MAX_METALLIC_IMPACT_LAYERS: int = 3
const BLENDER_BURST_DURATION_SEC: float = 0.18
const METALLIC_IMPACT_DURATION_SEC: float = 0.18
const MIN_VOCAL_PITCH: float = 0.9
const MAX_VOCAL_PITCH: float = 1.15

var _voice_slots: Array[StringName] = [&"", &"", &""]
var _magnetic_tension_slots: Array[StringName] = [&"", &"", &""]
var _blender_timers: Array[float] = []
var _metallic_impact_timers: Array[float] = []
var _pitch_step_counter: int = 0


func try_acquire_voice(entity_id: StringName, species_category: int) -> Dictionary:
	if entity_id == &"" or _voice_slots.has(entity_id):
		return {}

	var free_slot: int = -1
	for i: int in range(MAX_PANIC_VOICES):
		if _voice_slots[i] == &"":
			free_slot = i
			break

	if free_slot == -1:
		return {}

	_voice_slots[free_slot] = entity_id
	var pitch_scale: float = _compute_vocal_pitch(entity_id, species_category)
	return {
		"entity_id": entity_id,
		"species_category": species_category,
		"slot_index": free_slot,
		"pitch_scale": pitch_scale,
	}


func release_voice(entity_id: StringName) -> int:
	if entity_id == &"":
		return -1
	for i: int in range(MAX_PANIC_VOICES):
		if _voice_slots[i] == entity_id:
			_voice_slots[i] = &""
			return i
	return -1


func stop_all_vocals() -> Array[Dictionary]:
	var stopped: Array[Dictionary] = []
	for i: int in range(MAX_PANIC_VOICES):
		var active_id: StringName = _voice_slots[i]
		if active_id != &"":
			stopped.append({"entity_id": active_id, "slot_index": i})
			_voice_slots[i] = &""
	return stopped


func get_active_voice_count() -> int:
	var count: int = 0
	for slot_id: StringName in _voice_slots:
		if slot_id != &"":
			count += 1
	return count


func try_acquire_blender_layer() -> bool:
	if _blender_timers.size() >= MAX_BLENDER_LAYERS:
		return false
	_blender_timers.append(BLENDER_BURST_DURATION_SEC)
	return true


func step_timers(delta: float) -> void:
	if delta <= 0.0 or is_nan(delta) or is_inf(delta):
		return
	_blender_timers = _step_timer_array(_blender_timers, delta)
	_metallic_impact_timers = _step_timer_array(_metallic_impact_timers, delta)


func _step_timer_array(timers: Array[float], delta: float) -> Array[float]:
	var remaining: Array[float] = []
	for t: float in timers:
		var next_t: float = t - delta
		if next_t > 0.0:
			remaining.append(next_t)
	return remaining


func get_active_blender_count() -> int:
	return _blender_timers.size()


func try_acquire_magnetic_tension(entity_id: StringName) -> Dictionary:
	if entity_id == &"" or _magnetic_tension_slots.has(entity_id):
		return {}

	var free_slot: int = -1
	for i: int in range(MAX_MAGNETIC_TENSION_VOICES):
		if _magnetic_tension_slots[i] == &"":
			free_slot = i
			break

	if free_slot == -1:
		return {}

	_magnetic_tension_slots[free_slot] = entity_id
	return {
		"entity_id": entity_id,
		"slot_index": free_slot,
	}


func release_magnetic_tension(entity_id: StringName) -> int:
	if entity_id == &"":
		return -1
	for i: int in range(MAX_MAGNETIC_TENSION_VOICES):
		if _magnetic_tension_slots[i] == entity_id:
			_magnetic_tension_slots[i] = &""
			return i
	return -1


func stop_all_magnetic_tension() -> Array[Dictionary]:
	var stopped: Array[Dictionary] = []
	for i: int in range(MAX_MAGNETIC_TENSION_VOICES):
		var active_id: StringName = _magnetic_tension_slots[i]
		if active_id != &"":
			stopped.append({"entity_id": active_id, "slot_index": i})
			_magnetic_tension_slots[i] = &""
	return stopped


func get_active_magnetic_tension_count() -> int:
	var count: int = 0
	for slot_id: StringName in _magnetic_tension_slots:
		if slot_id != &"":
			count += 1
	return count


func try_acquire_metallic_impact() -> bool:
	if _metallic_impact_timers.size() >= MAX_METALLIC_IMPACT_LAYERS:
		return false
	_metallic_impact_timers.append(METALLIC_IMPACT_DURATION_SEC)
	return true


func get_active_metallic_impact_count() -> int:
	return _metallic_impact_timers.size()


func _compute_vocal_pitch(entity_id: StringName, species_category: int) -> float:
	_pitch_step_counter += 1
	var seed_val: int = absi(
		int(entity_id.hash()) + species_category * 31 + _pitch_step_counter * 17
	)
	var t: float = float(seed_val % 101) / 100.0
	return clampf(lerpf(MIN_VOCAL_PITCH, MAX_VOCAL_PITCH, t), MIN_VOCAL_PITCH, MAX_VOCAL_PITCH)
