extends GutTest

const _SPECIES_CONFIG_PATH: String = "res://src/core/simulation/entity_species_config.gd"
const _ABDUCTION_PARAMS_PATH: String = "res://src/core/simulation/incursion_abduction_params.gd"
const _FRAME_EVENTS_PATH: String = "res://src/core/simulation/abduction_frame_events.gd"
const _ENTITY_STATE_PATH: String = "res://src/core/simulation/terrain_entity_state.gd"


func _load_script(path: String) -> GDScript:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as GDScript


func _get_float(obj: Object, prop: StringName) -> float:
	var val: Variant = obj.get(prop)
	if val is float:
		return val
	if val is int:
		var int_val: int = val
		return float(int_val)
	return NAN


func _dict_int(dict: Dictionary, key: String) -> int:
	var val: Variant = dict.get(key)
	if val is int:
		return val
	return -999999


func _get_int(obj: Object, prop: StringName) -> int:
	var val: Variant = obj.get(prop)
	if val is int:
		return val
	return -999999


func _get_bool(obj: Object, prop: StringName) -> bool:
	var val: Variant = obj.get(prop)
	if val is bool:
		return val
	return false


func _get_string_name(obj: Object, prop: StringName) -> StringName:
	var val: Variant = obj.get(prop)
	if val is StringName:
		return val
	return &""


func _get_vec2(obj: Object, prop: StringName) -> Vector2:
	var val: Variant = obj.get(prop)
	if val is Vector2:
		return val
	return Vector2(NAN, NAN)


func _get_color(obj: Object, prop: StringName) -> Color:
	var val: Variant = obj.get(prop)
	if val is Color:
		return val
	return Color.TRANSPARENT


func _get_big_number(obj: Object, prop: StringName) -> BigNumber:
	var val: Variant = obj.get(prop)
	if val is BigNumber:
		return val
	return null


func _get_array(obj: Object, prop: StringName) -> Array:
	var val: Variant = obj.get(prop)
	if val is Array:
		return val
	return []


func _get_ref(obj: Object, prop: StringName) -> RefCounted:
	var val: Variant = obj.get(prop)
	if val is RefCounted:
		return val
	return null


func test_entity_species_config_defaults_and_enum() -> void:
	var script: GDScript = _load_script(_SPECIES_CONFIG_PATH)
	assert_not_null(script, "EntitySpeciesConfig script must exist")
	if script == null:
		return

	var config: RefCounted = script.new()
	assert_eq(_get_string_name(config, &"species_id"), &"ant")
	assert_eq(_get_int(config, &"species_category"), 0)
	assert_true(_get_bool(config, &"is_organic"))
	var base_biomass: BigNumber = _get_big_number(config, &"base_biomass")
	assert_not_null(base_biomass)
	if base_biomass != null:
		assert_true(base_biomass.eq(BigNumber.from_non_negative(5.0)))
	assert_almost_eq(_get_float(config, &"size_multiplier"), 1.0, 1e-6)
	assert_almost_eq(_get_float(config, &"weight_ratio"), 0.5, 1e-6)
	assert_almost_eq(_get_float(config, &"resistance_factor"), 1.0, 1e-6)
	assert_almost_eq(_get_float(config, &"patrol_speed"), 48.0, 1e-6)
	assert_eq(_get_vec2(config, &"visual_size"), Vector2(18.0, 10.0))
	assert_eq(_get_color(config, &"display_color"), Color(0.28, 0.12, 0.08, 1.0))

	var constants: Dictionary = script.get_script_constant_map()
	assert_true(constants.has("SpeciesCategory"))
	if constants.has("SpeciesCategory") and constants["SpeciesCategory"] is Dictionary:
		var cat: Dictionary = constants["SpeciesCategory"]
		assert_eq(_dict_int(cat, "INSECT_RODENT"), 0)
		assert_eq(_dict_int(cat, "BIRD"), 1)
		assert_eq(_dict_int(cat, "LIVESTOCK"), 2)
		assert_eq(_dict_int(cat, "HUMAN"), 3)
		assert_eq(_dict_int(cat, "INORGANIC_SCRAP"), 4)


func test_entity_species_config_sanitizes_invalid_values() -> void:
	var script: GDScript = _load_script(_SPECIES_CONFIG_PATH)
	assert_not_null(script, "EntitySpeciesConfig script must exist")
	if script == null:
		return

	var config: RefCounted = script.new()
	config.set(&"species_id", &"")
	config.set(&"base_biomass", null)
	config.set(&"size_multiplier", -2.5)
	config.set(&"weight_ratio", NAN)
	config.set(&"resistance_factor", 0.0)
	config.set(&"patrol_speed", INF)
	config.call(&"sanitize")

	assert_eq(_get_string_name(config, &"species_id"), &"ant")
	var base_biomass: BigNumber = _get_big_number(config, &"base_biomass")
	assert_not_null(base_biomass)
	if base_biomass != null:
		assert_true(base_biomass.is_zero())
	assert_almost_eq(_get_float(config, &"size_multiplier"), 0.0, 1e-6)
	assert_almost_eq(_get_float(config, &"weight_ratio"), 0.0, 1e-6)
	assert_gt(_get_float(config, &"resistance_factor"), 0.0)
	assert_almost_eq(_get_float(config, &"patrol_speed"), 0.0, 1e-6)


func test_entity_species_definition_to_config_produces_valid_config() -> void:
	var def: EntitySpeciesDefinition = load("res://src/data/entities/cow_large.tres")
	assert_not_null(def)
	var config: RefCounted = def.to_config()
	assert_not_null(config, "EntitySpeciesDefinition.to_config() must return EntitySpeciesConfig")
	if config == null:
		return

	assert_eq(_get_string_name(config, &"species_id"), def.species_id)
	assert_eq(_get_int(config, &"species_category"), int(def.species_category))
	assert_eq(_get_bool(config, &"is_organic"), def.is_organic)
	var base_biomass: BigNumber = _get_big_number(config, &"base_biomass")
	assert_not_null(base_biomass)
	if base_biomass != null:
		assert_true(base_biomass.eq(BigNumber.from_non_negative(def.base_biomass)))
	assert_almost_eq(_get_float(config, &"size_multiplier"), def.size_multiplier, 1e-6)
	assert_almost_eq(_get_float(config, &"weight_ratio"), def.weight_ratio, 1e-6)


func test_incursion_abduction_params_defaults_and_sanitization() -> void:
	var script: GDScript = _load_script(_ABDUCTION_PARAMS_PATH)
	assert_not_null(script, "IncursionAbductionParams script must exist")
	if script == null:
		return

	var params: RefCounted = script.new()
	assert_almost_eq(_get_float(params, &"suction_power"), 320.0, 1e-6)
	assert_almost_eq(_get_float(params, &"min_suction_effectiveness"), 0.20, 1e-6)
	assert_almost_eq(_get_float(params, &"metabolism_multiplier"), 1.0, 1e-6)
	assert_almost_eq(_get_float(params, &"max_weight_capacity"), 1.0, 1e-6)
	assert_almost_eq(_get_float(params, &"centering_stiffness"), 8.0, 1e-6)
	assert_almost_eq(_get_float(params, &"gravity_accel"), 980.0, 1e-6)
	assert_almost_eq(_get_float(params, &"hatch_capture_radius"), 28.0, 1e-6)
	assert_almost_eq(_get_float(params, &"liftoff_vocal_threshold_px"), 10.0, 1e-6)

	params.set(&"suction_power", -50.0)
	params.set(&"min_suction_effectiveness", 1.5)
	params.set(&"metabolism_multiplier", NAN)
	params.set(&"max_weight_capacity", -1.0)
	params.set(&"centering_stiffness", INF)
	params.set(&"gravity_accel", -10.0)
	params.set(&"hatch_capture_radius", -5.0)
	params.set(&"liftoff_vocal_threshold_px", -2.0)
	params.call(&"sanitize")

	assert_almost_eq(_get_float(params, &"suction_power"), 0.0, 1e-6)
	assert_almost_eq(_get_float(params, &"min_suction_effectiveness"), 1.0, 1e-6)
	assert_almost_eq(_get_float(params, &"metabolism_multiplier"), 0.0, 1e-6)
	assert_almost_eq(_get_float(params, &"max_weight_capacity"), 0.0, 1e-6)
	assert_almost_eq(_get_float(params, &"centering_stiffness"), 0.0, 1e-6)
	assert_almost_eq(_get_float(params, &"gravity_accel"), 0.0, 1e-6)
	assert_almost_eq(_get_float(params, &"hatch_capture_radius"), 0.0, 1e-6)
	assert_almost_eq(_get_float(params, &"liftoff_vocal_threshold_px"), 0.0, 1e-6)


func test_abduction_frame_events_defaults_and_clear() -> void:
	var script: GDScript = _load_script(_FRAME_EVENTS_PATH)
	assert_not_null(script, "AbductionFrameEvents script must exist")
	if script == null:
		return

	var events: RefCounted = script.new()
	assert_eq(_get_array(events, &"captured_events").size(), 0)
	assert_eq(_get_array(events, &"released_entity_ids").size(), 0)
	assert_eq(_get_array(events, &"vocal_started").size(), 0)
	assert_eq(_get_array(events, &"vocal_stopped").size(), 0)
	assert_eq(_get_array(events, &"blender_bursts").size(), 0)
	assert_false(_get_bool(events, &"beam_overloaded"))
	assert_false(_get_bool(events, &"streak_reset"))

	_get_array(events, &"captured_events").append({"entity_id": &"e1"})
	_get_array(events, &"released_entity_ids").append(&"e2")
	_get_array(events, &"vocal_started").append({"entity_id": &"e3"})
	_get_array(events, &"vocal_stopped").append({"entity_id": &"e3"})
	_get_array(events, &"blender_bursts").append({"pitch_scale": 1.0})
	events.set(&"beam_overloaded", true)
	events.set(&"streak_reset", true)

	events.call(&"clear")
	assert_eq(_get_array(events, &"captured_events").size(), 0)
	assert_eq(_get_array(events, &"released_entity_ids").size(), 0)
	assert_eq(_get_array(events, &"vocal_started").size(), 0)
	assert_eq(_get_array(events, &"vocal_stopped").size(), 0)
	assert_eq(_get_array(events, &"blender_bursts").size(), 0)
	assert_false(_get_bool(events, &"beam_overloaded"))
	assert_false(_get_bool(events, &"streak_reset"))


func test_terrain_entity_state_defaults_cycle_enum_ground_clamp_and_reset() -> void:
	var state_script: GDScript = _load_script(_ENTITY_STATE_PATH)
	var config_script: GDScript = _load_script(_SPECIES_CONFIG_PATH)
	assert_not_null(state_script, "TerrainEntityState script must exist")
	assert_not_null(config_script, "EntitySpeciesConfig script must exist")
	if state_script == null or config_script == null:
		return

	var constants: Dictionary = state_script.get_script_constant_map()
	assert_true(constants.has("CycleState"))
	var ground_patrol: int = 0
	var processed: int = 3
	if constants.has("CycleState") and constants["CycleState"] is Dictionary:
		var cycle: Dictionary = constants["CycleState"]
		assert_eq(_dict_int(cycle, "GROUND_PATROL"), 0)
		assert_eq(_dict_int(cycle, "ABDUCTING"), 1)
		assert_eq(_dict_int(cycle, "FREE_FALL"), 2)
		assert_eq(_dict_int(cycle, "PROCESSED"), 3)
		ground_patrol = _dict_int(cycle, "GROUND_PATROL")
		processed = _dict_int(cycle, "PROCESSED")

	var entity: RefCounted = state_script.new()
	assert_eq(_get_string_name(entity, &"entity_id"), &"")
	assert_not_null(_get_ref(entity, &"config"))
	assert_true(_get_bool(entity, &"is_active"))
	assert_eq(_get_int(entity, &"cycle_state"), ground_patrol)
	assert_eq(_get_vec2(entity, &"position"), Vector2.ZERO)
	assert_eq(_get_vec2(entity, &"velocity"), Vector2.ZERO)
	assert_almost_eq(_get_float(entity, &"patrol_min_x"), 96.0, 1e-6)
	assert_almost_eq(_get_float(entity, &"patrol_max_x"), 1824.0, 1e-6)
	assert_almost_eq(_get_float(entity, &"patrol_dir"), 1.0, 1e-6)
	assert_almost_eq(_get_float(entity, &"ground_y"), 820.0, 1e-6)
	assert_false(_get_bool(entity, &"is_overloaded"))
	assert_almost_eq(_get_float(entity, &"overload_shake_phase"), 0.0, 1e-6)
	assert_almost_eq(_get_float(entity, &"panic_phase_rad"), 0.0, 1e-6)
	assert_almost_eq(_get_float(entity, &"visual_rotation_rad"), 0.0, 1e-6)
	assert_eq(_get_vec2(entity, &"visual_scale"), Vector2.ONE)
	assert_eq(_get_int(entity, &"active_voice_slot"), -1)

	# Simulate PROCESSED entity with dirty runtime fields and reset() for pool reuse
	var new_config: RefCounted = config_script.new()
	new_config.set(&"species_id", &"cow")
	entity.set(&"is_active", false)
	entity.set(&"cycle_state", processed)
	entity.set(&"velocity", Vector2(40.0, -200.0))
	entity.set(&"is_overloaded", true)
	entity.set(&"overload_shake_phase", 3.5)
	entity.set(&"panic_phase_rad", 1.2)
	entity.set(&"visual_rotation_rad", 0.25)
	entity.set(&"visual_scale", Vector2(0.85, 1.2))
	entity.set(&"active_voice_slot", 2)

	# Pass position.y below ground_y and inverted patrol bounds to verify clamp & invariants
	entity.call(&"reset", &"ent_01", new_config, Vector2(500.0, 950.0), 820.0, 900.0, 300.0, -5.0)
	assert_eq(_get_string_name(entity, &"entity_id"), &"ent_01")
	assert_eq(_get_ref(entity, &"config"), new_config)
	assert_true(_get_bool(entity, &"is_active"))
	assert_eq(_get_int(entity, &"cycle_state"), ground_patrol)
	assert_almost_eq(_get_vec2(entity, &"position").y, 820.0, 1e-6)
	assert_eq(_get_vec2(entity, &"velocity"), Vector2.ZERO)
	assert_lte(_get_float(entity, &"patrol_min_x"), _get_float(entity, &"patrol_max_x"))
	assert_almost_eq(_get_float(entity, &"patrol_dir"), -1.0, 1e-6)
	assert_false(_get_bool(entity, &"is_overloaded"))
	assert_almost_eq(_get_float(entity, &"overload_shake_phase"), 0.0, 1e-6)
	assert_almost_eq(_get_float(entity, &"panic_phase_rad"), 0.0, 1e-6)
	assert_almost_eq(_get_float(entity, &"visual_rotation_rad"), 0.0, 1e-6)
	assert_eq(_get_vec2(entity, &"visual_scale"), Vector2.ONE)
	assert_eq(_get_int(entity, &"active_voice_slot"), -1)
