extends GutTest

const CONTROLLER_PATH: String = "res://src/core/simulation/abduction_loop_controller.gd"


func _create_controller() -> RefCounted:
	assert_true(
		ResourceLoader.exists(CONTROLLER_PATH),
		"AbductionLoopController script must exist at %s" % CONTROLLER_PATH
	)
	if not ResourceLoader.exists(CONTROLLER_PATH):
		return null
	var raw_res: Resource = load(CONTROLLER_PATH)
	assert_true(raw_res is GDScript, "AbductionLoopController script must load as GDScript")
	if not (raw_res is GDScript):
		return null
	var script_res: GDScript = raw_res
	var instance: Variant = script_res.new()
	if instance is RefCounted:
		var ctrl: RefCounted = instance
		return ctrl
	return null


func _make_active_beam(ufo_pos: Vector2) -> TractorBeamState:
	var beam: TractorBeamState = TractorBeamState.new()
	beam.require_fresh_press = false
	var _released: Array[StringName] = beam.step(0.1, true, false, ufo_pos, 0.0, 820.0)
	return beam


func _make_organic_config(
	p_id: StringName,
	p_base_biomass: float,
	p_size_multiplier: float,
	p_weight_ratio: float = 0.25
) -> EntitySpeciesConfig:
	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.species_id = p_id
	cfg.species_category = EntitySpeciesConfig.SpeciesCategory.INSECT_RODENT
	cfg.is_organic = true
	cfg.base_biomass = BigNumber.from_non_negative(p_base_biomass)
	cfg.size_multiplier = p_size_multiplier
	cfg.weight_ratio = p_weight_ratio
	cfg.resistance_factor = 1.0
	return cfg


func _as_int(val: Variant) -> int:
	if val is int:
		var i: int = val
		return i
	return -1


func _as_bool(val: Variant) -> bool:
	if val is bool:
		var b: bool = val
		return b
	return false


func _as_string_name(val: Variant) -> StringName:
	if val is StringName:
		var sn: StringName = val
		return sn
	if val is String:
		var s: String = val
		return StringName(s)
	return &""


func _as_big_number(val: Variant) -> BigNumber:
	if val is BigNumber:
		var bn: BigNumber = val
		return bn
	return BigNumber.zero()


func _as_frame_events(val: Variant) -> AbductionFrameEvents:
	if val is AbductionFrameEvents:
		var ev: AbductionFrameEvents = val
		return ev
	return null


func test_abduction_controller_captures_entity_at_hatch_and_retires_pool_ready() -> void:
	var controller: RefCounted = _create_controller()
	if controller == null:
		return

	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)
	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_standard", 5.0, 1.0, 0.25)

	var entity: TerrainEntityState = TerrainEntityState.new()
	entity.reset(&"ant_01", cfg, Vector2(960.0, 210.0), 820.0, 96.0, 1824.0, 1.0)
	entity.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.call("register_entity", entity)

	var events: AbductionFrameEvents = _as_frame_events(
		controller.call("step", 0.016, ufo_pos, beam, false)
	)
	assert_not_null(events)
	assert_eq(entity.cycle_state, TerrainEntityState.CycleState.PROCESSED)
	assert_false(entity.is_active, "Captured entity must be retired pool-ready (is_active = false)")
	assert_eq(events.captured_events.size(), 1)
	assert_eq(events.blender_bursts.size(), 1)

	var captured: Dictionary = events.captured_events[0]
	assert_eq(_as_string_name(captured.get("entity_id", &"")), &"ant_01")
	var reward: BigNumber = _as_big_number(captured.get("reward", BigNumber.zero()))
	assert_true(reward.eq(BigNumber.from_non_negative(5.0)))
	assert_eq(str(captured.get("reward_display", "")), "5")
	assert_false(_as_bool(captured.get("is_large", true)))
	assert_eq(_as_int(controller.get("manual_streak")), 1)


func test_abduction_controller_computes_bignumber_formula_and_scientific_format() -> void:
	var controller: RefCounted = _create_controller()
	if controller == null:
		return

	var params: IncursionAbductionParams = IncursionAbductionParams.new()
	params.metabolism_multiplier = 2.5
	controller.call("set_params", params)

	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	# Standard < 10^6: 25 * 2.0 * 2.5 = 125 (large >= 2.0)
	var cow_cfg: EntitySpeciesConfig = _make_organic_config(&"cow_large", 25.0, 2.0, 1.0)
	var cow: TerrainEntityState = TerrainEntityState.new()
	cow.reset(&"cow_01", cow_cfg, Vector2(960.0, 205.0), 820.0, 96.0, 1824.0, 1.0)
	cow.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.call("register_entity", cow)

	var events_small: AbductionFrameEvents = _as_frame_events(
		controller.call("step", 0.016, ufo_pos, beam, false)
	)
	assert_eq(events_small.captured_events.size(), 1)
	var cap_cow: Dictionary = events_small.captured_events[0]
	var cow_reward: BigNumber = _as_big_number(cap_cow.get("reward", BigNumber.zero()))
	assert_true(cow_reward.eq(BigNumber.from_non_negative(125.0)))
	assert_eq(str(cap_cow.get("reward_display", "")), "125")
	assert_true(_as_bool(cap_cow.get("is_large", false)))
	assert_eq(_as_int(controller.get("manual_streak")), 1)

	# Large >= 10^6: 250000 * 2.0 * 2.5 = 1_250_000 -> "1.25e6" (popup "+1.25e6")
	var mega_cfg: EntitySpeciesConfig = _make_organic_config(&"mega_cow", 250000.0, 2.0, 1.0)
	var mega: TerrainEntityState = TerrainEntityState.new()
	mega.reset(&"mega_01", mega_cfg, Vector2(960.0, 205.0), 820.0, 96.0, 1824.0, 1.0)
	mega.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.call("register_entity", mega)

	var events_mega: AbductionFrameEvents = _as_frame_events(
		controller.call("step", 0.016, ufo_pos, beam, false)
	)
	assert_eq(events_mega.captured_events.size(), 1)
	var cap_mega: Dictionary = events_mega.captured_events[0]
	var mega_reward: BigNumber = _as_big_number(cap_mega.get("reward", BigNumber.zero()))
	assert_true(mega_reward.eq(BigNumber.from_non_negative(1250000.0)))
	assert_eq(str(cap_mega.get("reward_display", "")), "1.25e6")
	assert_eq("+" + str(cap_mega.get("reward_display", "")), "+1.25e6")
	assert_eq(_as_int(controller.get("manual_streak")), 2)


func test_abduction_controller_sanitizes_invalid_reward_inputs_to_zero() -> void:
	var controller: RefCounted = _create_controller()
	if controller == null:
		return

	var params: IncursionAbductionParams = IncursionAbductionParams.new()
	params.metabolism_multiplier = NAN
	controller.call("set_params", params)

	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var cfg_nan: EntitySpeciesConfig = _make_organic_config(&"ant_nan", 10.0, INF, 0.25)
	var ent_nan: TerrainEntityState = TerrainEntityState.new()
	ent_nan.reset(&"ant_nan_01", cfg_nan, Vector2(960.0, 205.0), 820.0, 96.0, 1824.0, 1.0)
	ent_nan.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.call("register_entity", ent_nan)

	var events: AbductionFrameEvents = _as_frame_events(
		controller.call("step", 0.016, ufo_pos, beam, false)
	)
	assert_eq(events.captured_events.size(), 1)
	var reward: BigNumber = _as_big_number(
		events.captured_events[0].get("reward", BigNumber.from_non_negative(99.0))
	)
	assert_true(reward.eq(BigNumber.zero()), "NaN/INF reward inputs must sanitize to BigNumber.zero()")
	assert_eq(str(events.captured_events[0].get("reward_display", "")), "0")

	# Negative multiplier also sanitizes to >= 0
	var params_neg: IncursionAbductionParams = IncursionAbductionParams.new()
	params_neg.metabolism_multiplier = -5.0
	controller.call("set_params", params_neg)

	var cfg_neg: EntitySpeciesConfig = _make_organic_config(&"ant_neg", 10.0, -2.0, 0.25)
	var ent_neg: TerrainEntityState = TerrainEntityState.new()
	ent_neg.reset(&"ant_neg_01", cfg_neg, Vector2(960.0, 205.0), 820.0, 96.0, 1824.0, 1.0)
	ent_neg.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.call("register_entity", ent_neg)

	var events_neg: AbductionFrameEvents = _as_frame_events(
		controller.call("step", 0.016, ufo_pos, beam, false)
	)
	assert_eq(events_neg.captured_events.size(), 1)
	var reward_neg: BigNumber = _as_big_number(
		events_neg.captured_events[0].get("reward", BigNumber.from_non_negative(99.0))
	)
	assert_true(
		reward_neg.eq(BigNumber.zero()),
		"Negative reward multipliers must sanitize to BigNumber.zero()"
	)
