extends GutTest

const _HIERARCHY_PATH: String = "res://src/core/simulation/parallax_hierarchy.gd"
const _PROFILE_PATH: String = "res://src/data/parallax/parallax_profile.gd"


func _load_script(path: String) -> GDScript:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as GDScript


func _make_default_profile() -> Resource:
	var profile_script: GDScript = _load_script(_PROFILE_PATH)
	assert_not_null(profile_script, "ParallaxProfile script must exist")
	if profile_script == null:
		return null

	var profile: Resource = profile_script.new()
	if profile.has_method("sanitize"):
		profile.call("sanitize")
	return profile


func _make_hierarchy() -> RefCounted:
	var script: GDScript = _load_script(_HIERARCHY_PATH)
	assert_not_null(script, "ParallaxHierarchy script must exist")
	if script == null:
		return null
	return script.new()


func test_sun_and_ground_factors_are_constants() -> void:
	var hierarchy: RefCounted = _make_hierarchy()
	var profile: Resource = _make_default_profile()
	if hierarchy == null or profile == null:
		return

	assert_almost_eq(float(hierarchy.call("sun_factor", profile)), 0.0, 1e-6)
	assert_almost_eq(float(hierarchy.call("ground_factor", profile)), 1.0, 1e-6)


func test_profile_factors_are_monotonic_across_slots_and_scales() -> void:
	var profile: Resource = _make_default_profile()
	if profile == null:
		return

	assert_almost_eq(float(profile.get(&"sun_factor")), 0.0, 1e-6)
	assert_almost_eq(float(profile.get(&"ground_factor")), 1.0, 1e-6)

	var slots: Array = profile.get(&"depth_slots")
	assert_eq(slots.size(), 3, "Default profile must have 3 depth slots (far, mid, near)")
	if slots.size() < 3:
		return

	for scale: int in range(1, 5):
		var prev_slot_factor: float = 0.0
		for slot_idx: int in range(slots.size()):
			var slot_def: Resource = slots[slot_idx]
			var factors: Dictionary = slot_def.get(&"factors")
			var f: float = float(factors.get(scale, NAN))
			assert_false(is_nan(f) or is_inf(f), "Factor must be finite")
			assert_gt(f, prev_slot_factor, "Factors must satisfy far < mid < near")
			assert_lt(f, 1.0, "Decorative parallax factor must be < 1.0")
			prev_slot_factor = f
			if scale > 1:
				var prev_scale_f: float = float(factors.get(scale - 1, 0.0))
				assert_gte(f, prev_scale_f, "Factors must be non-decreasing by scale")


func test_active_layers_retention_promotion_and_retirement() -> void:
	var hierarchy: RefCounted = _make_hierarchy()
	var profile: Resource = _make_default_profile()
	if hierarchy == null or profile == null:
		return

	# Scale 1: origin 1 in slots {0, 1, 2}
	var s1_layers: Array = hierarchy.call("active_layers", 1, profile)
	var s1_active: Array = s1_layers.filter(
		func(l: RefCounted) -> bool: return not bool(l.get(&"retired"))
	)
	assert_eq(s1_active.size(), 3, "Scale 1 must have 3 active layers (origin 1 slots 0,1,2)")

	# Scale 2: origin 1 promoted {1, 2} + origin 2 {0, 1, 2}; origin 1 past near is retired
	var s2_layers: Array = hierarchy.call("active_layers", 2, profile)
	var has_new_bg_s2: bool = false
	var promoted_s1_slots: Array[int] = []
	var has_retired_s1: bool = false
	for layer: RefCounted in s2_layers:
		var origin: int = int(layer.get(&"origin_scale"))
		var slot_idx: int = int(layer.get(&"slot_index"))
		var retired: bool = bool(layer.get(&"retired"))
		if origin == 2 and slot_idx == 0 and not retired:
			has_new_bg_s2 = true
		if origin == 1 and not retired:
			promoted_s1_slots.append(slot_idx)
		if origin == 1 and retired:
			has_retired_s1 = true
	assert_true(has_new_bg_s2, "Scale 2 must add new background origin=2 at slot 0")
	assert_true(
		promoted_s1_slots.has(1) and promoted_s1_slots.has(2),
		"Origin 1 must promote to slots 1 and 2"
	)
	assert_true(has_retired_s1, "Origin 1 layer promoted past near must be retired=true")

	# Scale 3: retains {2, 3}, retires <= 1
	var s3_layers: Array = hierarchy.call("active_layers", 3, profile)
	for layer: RefCounted in s3_layers:
		var origin: int = int(layer.get(&"origin_scale"))
		var retired: bool = bool(layer.get(&"retired"))
		if origin <= 1:
			assert_true(retired, "Origin <= S-2 must be retired")
