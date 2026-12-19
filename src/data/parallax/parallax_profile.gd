class_name ParallaxProfile
extends Resource

const MIN_SCALE: int = 1
const MAX_SCALE: int = 4
const MIN_FACTOR: float = 0.01
const MAX_FACTOR: float = 0.99
const MIN_SLOT_STEP: float = 0.01

const DEFAULT_SLOT_IDS: Array[StringName] = [&"far", &"mid", &"near"]


class DepthSlotDefinition:
	extends Resource
	@export var slot_id: StringName = &"far"
	@export var factors: Dictionary[int, float] = {}


@export var profile_id: StringName = &"garden_micro"
@export var sun_factor: float = 0.0
@export var ground_factor: float = 1.0
@export var depth_slots: Array[DepthSlotDefinition] = []


func sanitize() -> void:
	if profile_id == &"":
		profile_id = &"garden_micro"
	sun_factor = 0.0
	ground_factor = 1.0

	if depth_slots.is_empty():
		depth_slots = _build_default_slots()

	var cleaned_slots: Array[DepthSlotDefinition] = []
	for idx: int in range(depth_slots.size()):
		var slot_def: DepthSlotDefinition = depth_slots[idx]
		if slot_def == null:
			slot_def = DepthSlotDefinition.new()
		if slot_def.slot_id == &"":
			if idx < DEFAULT_SLOT_IDS.size():
				slot_def.slot_id = DEFAULT_SLOT_IDS[idx]
			else:
				slot_def.slot_id = StringName("slot_%d" % idx)
		cleaned_slots.append(slot_def)
	depth_slots = cleaned_slots

	var slot_count: int = depth_slots.size()
	for scale: int in range(MIN_SCALE, MAX_SCALE + 1):
		var prev_slot_factor: float = 0.0
		for idx: int in range(slot_count):
			var slot_def: DepthSlotDefinition = depth_slots[idx]
			var fallback: float = _default_factor_for(idx, scale)
			var raw_val: float = slot_def.factors.get(scale, NAN)
			var val: float = raw_val if _is_finite(raw_val) else fallback
			var prev_scale_val: float = 0.0
			if scale > MIN_SCALE:
				prev_scale_val = slot_def.factors.get(scale - 1, 0.0)
			var remaining_slots: int = slot_count - 1 - idx
			var max_allowed: float = MAX_FACTOR - float(remaining_slots) * MIN_SLOT_STEP
			var min_allowed: float = maxf(
				MIN_FACTOR, maxf(prev_slot_factor + MIN_SLOT_STEP, prev_scale_val)
			)
			val = clampf(val, min_allowed, maxf(min_allowed, max_allowed))
			slot_def.factors[scale] = val
			prev_slot_factor = val


static func _build_default_slots() -> Array[DepthSlotDefinition]:
	var slots: Array[DepthSlotDefinition] = []
	for idx: int in range(DEFAULT_SLOT_IDS.size()):
		var slot_def: DepthSlotDefinition = DepthSlotDefinition.new()
		slot_def.slot_id = DEFAULT_SLOT_IDS[idx]
		for scale: int in range(MIN_SCALE, MAX_SCALE + 1):
			slot_def.factors[scale] = _default_factor_for(idx, scale)
		slots.append(slot_def)
	return slots


static func _default_factor_for(slot_index: int, scale: int) -> float:
	var table: Array = [
		{1: 0.15, 2: 0.25, 3: 0.35, 4: 0.45},
		{1: 0.30, 2: 0.42, 3: 0.55, 4: 0.68},
		{1: 0.50, 2: 0.62, 3: 0.75, 4: 0.88},
	]
	if slot_index >= 0 and slot_index < table.size():
		var slot_map: Dictionary = table[slot_index]
		if slot_map.has(scale):
			var raw: Variant = slot_map[scale]
			if raw is float:
				var f: float = raw
				return f
			if raw is int:
				var i: int = raw
				return float(i)
	return clampf(0.15 + float(slot_index) * 0.15 + float(scale - 1) * 0.10, MIN_FACTOR, MAX_FACTOR)


static func _is_finite(value: float) -> bool:
	return not is_nan(value) and not is_inf(value)
