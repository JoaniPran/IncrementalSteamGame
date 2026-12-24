class_name ParallaxHierarchy
extends RefCounted

const SUN_FACTOR_CONSTANT: float = 0.0
const GROUND_FACTOR_CONSTANT: float = 1.0


class DepthLayerSnapshot:
	extends RefCounted
	var origin_scale: int = 1
	var slot_index: int = 0
	var factor: float = 0.0
	var retired: bool = false


func sun_factor(_profile: ParallaxProfile = null) -> float:
	return SUN_FACTOR_CONSTANT


func ground_factor(_profile: ParallaxProfile = null) -> float:
	return GROUND_FACTOR_CONSTANT


func active_layers(active_scale: int, profile: ParallaxProfile) -> Array[DepthLayerSnapshot]:
	var scale: int = clampi(active_scale, ParallaxProfile.MIN_SCALE, ParallaxProfile.MAX_SCALE)
	var effective_profile: ParallaxProfile = profile
	if effective_profile == null:
		effective_profile = ParallaxProfile.new()
		effective_profile.sanitize()
	elif effective_profile.depth_slots.is_empty():
		effective_profile.sanitize()

	var slot_count: int = effective_profile.depth_slots.size()
	var snapshots: Array[DepthLayerSnapshot] = []
	for origin: int in range(ParallaxProfile.MIN_SCALE, scale + 1):
		if origin <= scale - 2:
			var retired_snap: DepthLayerSnapshot = DepthLayerSnapshot.new()
			retired_snap.origin_scale = origin
			retired_snap.slot_index = slot_count
			retired_snap.factor = 0.0
			retired_snap.retired = true
			snapshots.append(retired_snap)
			continue

		var promotion: int = scale - origin
		for base_slot: int in range(slot_count):
			var promoted_slot: int = base_slot + promotion
			var snap: DepthLayerSnapshot = DepthLayerSnapshot.new()
			snap.origin_scale = origin
			snap.slot_index = promoted_slot
			if promoted_slot >= slot_count:
				snap.retired = true
				snap.factor = 0.0
			else:
				snap.retired = false
				snap.factor = _resolve_factor(effective_profile, promoted_slot, scale)
			snapshots.append(snap)

	return snapshots


static func _resolve_factor(profile: ParallaxProfile, slot_index: int, scale: int) -> float:
	if slot_index < 0 or slot_index >= profile.depth_slots.size():
		return 0.0
	var slot_def: ParallaxProfile.DepthSlotDefinition = profile.depth_slots[slot_index]
	if slot_def == null:
		return 0.0
	var factor: float = slot_def.factors.get(scale, NAN)
	if is_nan(factor) or is_inf(factor):
		return ParallaxProfile._default_factor_for(slot_index, scale)
	return clampf(factor, ParallaxProfile.MIN_FACTOR, ParallaxProfile.MAX_FACTOR)
