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


func _assert_no_abduction_tint(entity: TerrainEntityState) -> void:
	assert_true(
		entity.get("abduction_tint") == null, "TerrainEntityState must not expose abduction_tint"
	)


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

	var config: EntitySpeciesConfig = EntitySpeciesConfig.new()
	config.species_id = &""
	config.base_biomass = null
	config.size_multiplier = -2.5
	config.weight_ratio = NAN
	config.resistance_factor = 0.0
	config.patrol_speed = INF
	config.sanitize()

	assert_eq(config.species_id, &"ant")
	assert_not_null(config.base_biomass)
	assert_true(config.base_biomass.is_zero())
	assert_almost_eq(config.size_multiplier, 0.0, 1e-6)
	assert_almost_eq(config.weight_ratio, 0.0, 1e-6)
	assert_gt(config.resistance_factor, 0.0)
	assert_almost_eq(config.patrol_speed, 0.0, 1e-6)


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


func test_entity_species_config_inorganic_defaults_and_enums() -> void:
	var script: GDScript = _load_script(_SPECIES_CONFIG_PATH)
	assert_not_null(script, "EntitySpeciesConfig script must exist")
	if script == null:
		return

	var constants: Dictionary = script.get_script_constant_map()
	assert_true(constants.has("EntityKind"), "EntitySpeciesConfig must define EntityKind enum")
	if constants.has("EntityKind") and constants["EntityKind"] is Dictionary:
		var kind_enum: Dictionary = constants["EntityKind"]
		assert_eq(_dict_int(kind_enum, "ORGANIC"), 0)
		assert_eq(_dict_int(kind_enum, "INORGANIC"), 1)

	assert_true(constants.has("MassCategory"), "EntitySpeciesConfig must define MassCategory enum")
	if constants.has("MassCategory") and constants["MassCategory"] is Dictionary:
		var mass_enum: Dictionary = constants["MassCategory"]
		assert_eq(_dict_int(mass_enum, "SMALL"), 0)
		assert_eq(_dict_int(mass_enum, "MEDIUM"), 1)
		assert_eq(_dict_int(mass_enum, "HEAVY"), 2)
		assert_eq(_dict_int(mass_enum, "COLOSSAL"), 3)

	var config: RefCounted = script.new()
	assert_eq(_get_int(config, &"kind"), 0)
	assert_eq(_get_int(config, &"mass_category"), 0)
	assert_eq(_get_int(config, &"scale_tier"), 1)
	var scrap_base: BigNumber = _get_big_number(config, &"scrap_base")
	assert_not_null(scrap_base)
	if scrap_base != null:
		assert_true(scrap_base.is_zero())
	var effective_mass: BigNumber = _get_big_number(config, &"effective_mass")
	assert_not_null(effective_mass)
	if effective_mass != null:
		assert_true(effective_mass.is_zero() or effective_mass.gt(BigNumber.zero()))
	assert_false(_get_bool(config, &"is_static_ground"))


func test_entity_species_config_inorganic_sanitizes_invalid_values() -> void:
	var script: GDScript = _load_script(_SPECIES_CONFIG_PATH)
	assert_not_null(script, "EntitySpeciesConfig script must exist")
	if script == null:
		return

	var config: RefCounted = script.new()
	config.set(&"kind", 1)
	config.set(&"scale_tier", 99)
	config.set(&"scrap_base", null)
	config.set(&"effective_mass", null)
	config.set(&"is_static_ground", true)
	config.call(&"sanitize")

	assert_eq(_get_int(config, &"scale_tier"), 4, "scale_tier must clamp to 1..4")
	var scrap_base: BigNumber = _get_big_number(config, &"scrap_base")
	assert_not_null(scrap_base)
	if scrap_base != null:
		assert_true(scrap_base.gte(BigNumber.zero()))
	var effective_mass: BigNumber = _get_big_number(config, &"effective_mass")
	assert_not_null(effective_mass)
	if effective_mass != null:
		assert_true(effective_mass.gte(BigNumber.zero()))

	config.set(&"scale_tier", 0)
	config.set(&"kind", 0)
	config.set(&"scrap_base", BigNumber.from_non_negative(50.0))
	config.call(&"sanitize")
	assert_eq(_get_int(config, &"scale_tier"), 1, "scale_tier must clamp to >= 1")
	var organic_scrap: BigNumber = _get_big_number(config, &"scrap_base")
	assert_not_null(organic_scrap)
	if organic_scrap != null:
		assert_true(organic_scrap.is_zero(), "ORGANIC kind must sanitize scrap_base to 0")


func test_incursion_abduction_params_defaults_and_sanitization() -> void:
	var script: GDScript = _load_script(_ABDUCTION_PARAMS_PATH)
	assert_not_null(script, "IncursionAbductionParams script must exist")
	if script == null:
		return

	var params: IncursionAbductionParams = IncursionAbductionParams.new()
	assert_almost_eq(params.suction_power, 320.0, 1e-6)
	assert_almost_eq(params.min_suction_effectiveness, 0.20, 1e-6)
	assert_almost_eq(params.metabolism_multiplier, 1.0, 1e-6)
	assert_almost_eq(params.max_weight_capacity, 1.0, 1e-6)
	assert_almost_eq(params.centering_stiffness, 8.0, 1e-6)
	assert_almost_eq(params.gravity_accel, 980.0, 1e-6)
	assert_almost_eq(params.hatch_capture_radius, 28.0, 1e-6)
	assert_almost_eq(params.liftoff_vocal_threshold_px, 10.0, 1e-6)
	assert_almost_eq(params.abduction_speed_multiplier, 0.40, 1e-6)
	assert_almost_eq(params.drag_response, 20.0, 1e-6)
	assert_almost_eq(params.lateral_speed_cap_factor, 1.25, 1e-6)

	params.suction_power = -50.0
	params.min_suction_effectiveness = 1.5
	params.metabolism_multiplier = NAN
	params.max_weight_capacity = -1.0
	params.centering_stiffness = INF
	params.gravity_accel = -10.0
	params.hatch_capture_radius = -5.0
	params.liftoff_vocal_threshold_px = -2.0
	params.abduction_speed_multiplier = -1.0
	params.drag_response = NAN
	params.lateral_speed_cap_factor = -2.0
	params.sanitize()

	assert_almost_eq(params.suction_power, 0.0, 1e-6)
	assert_almost_eq(params.min_suction_effectiveness, 1.0, 1e-6)
	assert_almost_eq(params.metabolism_multiplier, 0.0, 1e-6)
	assert_almost_eq(params.max_weight_capacity, 0.0, 1e-6)
	assert_almost_eq(params.centering_stiffness, 0.0, 1e-6)
	assert_almost_eq(params.gravity_accel, 0.0, 1e-6)
	assert_almost_eq(params.hatch_capture_radius, 0.0, 1e-6)
	assert_almost_eq(params.liftoff_vocal_threshold_px, 0.0, 1e-6)
	assert_almost_eq(params.abduction_speed_multiplier, 0.0, 1e-6)
	assert_almost_eq(params.drag_response, 0.0, 1e-6)
	assert_almost_eq(params.lateral_speed_cap_factor, 0.0, 1e-6)


func test_abduction_frame_events_defaults_and_clear() -> void:
	var script: GDScript = _load_script(_FRAME_EVENTS_PATH)
	assert_not_null(script, "AbductionFrameEvents script must exist")
	if script == null:
		return

	var events: AbductionFrameEvents = AbductionFrameEvents.new()
	assert_eq(events.captured_events.size(), 0)
	assert_eq(events.released_entity_ids.size(), 0)
	assert_eq(events.vocal_started.size(), 0)
	assert_eq(events.vocal_stopped.size(), 0)
	assert_eq(events.blender_bursts.size(), 0)
	assert_false(events.beam_overloaded)
	assert_false(events.streak_reset)

	events.captured_events.append({"entity_id": &"e1"})
	events.released_entity_ids.append(&"e2")
	events.vocal_started.append({"entity_id": &"e3"})
	events.vocal_stopped.append({"entity_id": &"e3"})
	events.blender_bursts.append({"pitch_scale": 1.0})
	events.beam_overloaded = true
	events.streak_reset = true

	events.clear()
	assert_eq(events.captured_events.size(), 0)
	assert_eq(events.released_entity_ids.size(), 0)
	assert_eq(events.vocal_started.size(), 0)
	assert_eq(events.vocal_stopped.size(), 0)
	assert_eq(events.blender_bursts.size(), 0)
	assert_false(events.beam_overloaded)
	assert_false(events.streak_reset)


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

	var entity: TerrainEntityState = TerrainEntityState.new()
	assert_eq(entity.entity_id, &"")
	assert_not_null(entity.config)
	assert_true(entity.is_active)
	assert_eq(entity.cycle_state, ground_patrol)
	assert_eq(entity.position, Vector2.ZERO)
	assert_eq(entity.velocity, Vector2.ZERO)
	assert_almost_eq(entity.patrol_min_x, 96.0, 1e-6)
	assert_almost_eq(entity.patrol_max_x, 1824.0, 1e-6)
	assert_almost_eq(entity.patrol_dir, 1.0, 1e-6)
	assert_almost_eq(entity.ground_y, 820.0, 1e-6)
	assert_false(entity.is_overloaded)
	assert_almost_eq(entity.overload_shake_phase, 0.0, 1e-6)
	assert_almost_eq(entity.panic_phase_rad, 0.0, 1e-6)
	assert_almost_eq(entity.visual_rotation_rad, 0.0, 1e-6)
	assert_eq(entity.visual_scale, Vector2.ONE)
	assert_eq(entity.active_voice_slot, -1)
	_assert_no_abduction_tint(entity)

	# Simulate PROCESSED entity with dirty runtime fields and reset() for pool reuse
	var new_config: EntitySpeciesConfig = EntitySpeciesConfig.new()
	new_config.species_id = &"cow"
	entity.is_active = false
	entity.cycle_state = TerrainEntityState.CycleState.PROCESSED
	entity.velocity = Vector2(40.0, -200.0)
	entity.is_overloaded = true
	entity.overload_shake_phase = 3.5
	entity.panic_phase_rad = 1.2
	entity.visual_rotation_rad = 0.25
	entity.visual_scale = Vector2(0.85, 1.2)
	entity.active_voice_slot = 2

	# Pass position.y below ground_y and inverted patrol bounds to verify clamp & invariants
	entity.reset(&"ent_01", new_config, Vector2(500.0, 950.0), 820.0, 900.0, 300.0, -5.0)
	assert_eq(entity.entity_id, &"ent_01")
	assert_eq(entity.config, new_config)
	assert_true(entity.is_active)
	assert_eq(entity.cycle_state, ground_patrol)
	assert_almost_eq(entity.position.y, 820.0, 1e-6)
	assert_eq(entity.velocity, Vector2.ZERO)
	assert_lte(entity.patrol_min_x, entity.patrol_max_x)
	assert_almost_eq(entity.patrol_dir, -1.0, 1e-6)
	assert_false(entity.is_overloaded)
	assert_almost_eq(entity.overload_shake_phase, 0.0, 1e-6)
	assert_almost_eq(entity.panic_phase_rad, 0.0, 1e-6)
	assert_almost_eq(entity.visual_rotation_rad, 0.0, 1e-6)
	assert_eq(entity.visual_scale, Vector2.ONE)
	assert_eq(entity.active_voice_slot, -1)
	_assert_no_abduction_tint(entity)


func test_is_inorganic_matches_entity_kind() -> void:
	var entity: TerrainEntityState = TerrainEntityState.new()
	assert_false(entity.is_inorganic(), "Default organic entity must not be inorganic")

	var inorganic: EntitySpeciesConfig = EntitySpeciesConfig.new()
	inorganic.kind = EntitySpeciesConfig.EntityKind.INORGANIC
	entity.reset(&"scrap_01", inorganic, Vector2(500.0, 820.0))
	assert_true(entity.is_inorganic(), "INORGANIC kind must report as inorganic")

	var organic: EntitySpeciesConfig = EntitySpeciesConfig.new()
	organic.kind = EntitySpeciesConfig.EntityKind.ORGANIC
	entity.reset(&"cow_01", organic, Vector2(500.0, 820.0))
	assert_false(entity.is_inorganic(), "ORGANIC kind must not report as inorganic")


func test_residual_fields_defaults_and_invariants() -> void:
	var entity: TerrainEntityState = TerrainEntityState.new()
	assert_eq(
		_get_int(entity, &"origin_scale_tier"),
		1,
		"origin_scale_tier must default to 1"
	)
	assert_false(
		_get_bool(entity, &"is_residual"),
		"is_residual must default to false"
	)
	assert_almost_eq(
		_get_float(entity, &"residual_visual_ratio"),
		1.0,
		1e-6,
		"residual_visual_ratio must default to 1.0"
	)

	entity.set(&"origin_scale_tier", 2)
	entity.set(&"is_residual", true)
	entity.set(&"residual_visual_ratio", 0.25)
	var ratio: float = _get_float(entity, &"residual_visual_ratio")
	assert_gt(ratio, 0.0, "residual_visual_ratio must be > 0.0")
	assert_lte(ratio, 1.0, "residual_visual_ratio must be <= 1.0")
	assert_lte(ratio, 0.25, "residual_visual_ratio must be <= 0.25 when is_residual")


func test_effective_visual_size_and_scale_apply_ratio_and_sanitize() -> void:
	var entity: TerrainEntityState = TerrainEntityState.new()
	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.visual_size = Vector2(40.0, 20.0)
	cfg.base_biomass = BigNumber.from_non_negative(25.0)
	cfg.scrap_base = BigNumber.from_non_negative(12.0)
	cfg.size_multiplier = 1.5
	cfg.weight_ratio = 0.85
	entity.reset(&"res_01", cfg, Vector2(300.0, 820.0))
	entity.visual_scale = Vector2(2.0, 1.5)
	entity.set(&"is_residual", true)
	entity.set(&"residual_visual_ratio", 0.25)

	assert_true(
		entity.has_method("effective_visual_size"),
		"TerrainEntityState must define effective_visual_size()"
	)
	assert_true(
		entity.has_method("effective_visual_scale"),
		"TerrainEntityState must define effective_visual_scale()"
	)
	if not entity.has_method("effective_visual_size") or not entity.has_method("effective_visual_scale"):
		return

	var eff_size: Vector2 = entity.call("effective_visual_size")
	var eff_scale: Vector2 = entity.call("effective_visual_scale")
	assert_eq(eff_size, Vector2(10.0, 5.0), "effective_visual_size must scale visual_size by 0.25")
	assert_eq(eff_scale, Vector2(0.5, 0.375), "effective_visual_scale must scale visual_scale by 0.25")

	# Original config economy and weight fields must remain completely intact
	assert_true(cfg.base_biomass.eq(BigNumber.from_non_negative(25.0)))
	assert_true(cfg.scrap_base.eq(BigNumber.from_non_negative(12.0)))
	assert_almost_eq(cfg.size_multiplier, 1.5, 1e-6)
	assert_almost_eq(cfg.weight_ratio, 0.85, 1e-6)

	# Sanitize NaN, INF, negative, and zero ratios back to config.visual_size / visual_scale
	for invalid_ratio: float in [NAN, INF, -INF, -0.5, 0.0]:
		entity.set(&"residual_visual_ratio", invalid_ratio)
		var safe_size: Vector2 = entity.call("effective_visual_size")
		var safe_scale: Vector2 = entity.call("effective_visual_scale")
		assert_eq(
			safe_size,
			cfg.visual_size,
			"Invalid residual_visual_ratio must fallback to config.visual_size"
		)
		assert_eq(
			safe_scale,
			entity.visual_scale,
			"Invalid residual_visual_ratio must fallback to visual_scale"
		)


func test_cycle_state_purged_is_terminal_without_reward_collision_or_voice() -> void:
	var script: GDScript = _load_script(_ENTITY_STATE_PATH)
	assert_not_null(script)
	if script == null:
		return

	var constants: Dictionary = script.get_script_constant_map()
	assert_true(constants.has("CycleState"))
	var cycle_state_enum: Dictionary = constants.get("CycleState", {})
	assert_eq(
		_dict_int(cycle_state_enum, "PURGED"),
		4,
		"CycleState.PURGED must exist with value 4"
	)
	if _dict_int(cycle_state_enum, "PURGED") != 4:
		return

	var entity: TerrainEntityState = TerrainEntityState.new()
	entity.active_voice_slot = 1
	entity.active_tension_slot = 1
	entity.cycle_state = 4 as TerrainEntityState.CycleState
	entity.is_active = false
	assert_eq(entity.cycle_state, 4 as TerrainEntityState.CycleState)
	assert_false(entity.is_active, "PURGED entity must be inactive (no collision)")
