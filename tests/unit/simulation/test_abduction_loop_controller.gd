# gdlint:disable=max-public-methods,max-file-lines
extends GutTest

const CONTROLLER_PATH: String = "res://src/core/simulation/abduction_loop_controller.gd"


func _create_controller() -> AbductionLoopController:
	return AbductionLoopController.new()


func _make_active_beam(ufo_pos: Vector2) -> TractorBeamState:
	var beam: TractorBeamState = TractorBeamState.new()
	beam.require_fresh_press = false
	@warning_ignore("return_value_discarded")
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ufo_pos, 0.0, 820.0)
	return beam


func _make_organic_config(
	p_id: StringName, p_base_biomass: float, p_size_multiplier: float, p_weight_ratio: float = 0.25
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


func _assert_entity_has_no_tint(entity: TerrainEntityState) -> void:
	assert_true(
		entity.get("abduction_tint") == null, "TerrainEntityState must not expose abduction_tint"
	)


func test_abduction_controller_captures_entity_at_hatch_and_retires_pool_ready() -> void:
	var controller: AbductionLoopController = _create_controller()

	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)
	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_standard", 5.0, 1.0, 0.25)

	var entity: TerrainEntityState = TerrainEntityState.new()
	entity.reset(&"ant_01", cfg, Vector2(960.0, 210.0), 820.0, 96.0, 1824.0, 1.0)
	entity.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.register_entity(entity)

	var events: AbductionFrameEvents = controller.step(0.016, ufo_pos, beam, false)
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
	var controller: AbductionLoopController = _create_controller()

	var params: IncursionAbductionParams = IncursionAbductionParams.new()
	params.metabolism_multiplier = 2.5
	controller.set_params(params)

	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	# Standard < 10^6: 25 * 2.0 * 2.5 = 125 (large >= 2.0)
	var cow_cfg: EntitySpeciesConfig = _make_organic_config(&"cow_large", 25.0, 2.0, 1.0)
	var cow: TerrainEntityState = TerrainEntityState.new()
	cow.reset(&"cow_01", cow_cfg, Vector2(960.0, 205.0), 820.0, 96.0, 1824.0, 1.0)
	cow.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.register_entity(cow)

	var events_small: AbductionFrameEvents = controller.step(0.016, ufo_pos, beam, false)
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
	assert_eq(str(cap_mega.get("reward_display", "")), "1.25M")
	assert_eq("+" + str(cap_mega.get("reward_display", "")), "+1.25M")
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
	assert_true(
		reward.eq(BigNumber.zero()), "NaN/INF reward inputs must sanitize to BigNumber.zero()"
	)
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


func _make_inorganic_config(p_id: StringName, p_weight_ratio: float = 0.5) -> EntitySpeciesConfig:
	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.species_id = p_id
	cfg.species_category = EntitySpeciesConfig.SpeciesCategory.INORGANIC_SCRAP
	cfg.is_organic = false
	cfg.base_biomass = BigNumber.zero()
	cfg.size_multiplier = 1.0
	cfg.weight_ratio = p_weight_ratio
	cfg.resistance_factor = 1.0
	cfg.patrol_speed = 0.0
	return cfg


func test_us3_ground_patrol_stays_within_bounds_and_clamps_to_ground() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(200.0, 200.0)
	var beam: TractorBeamState = TractorBeamState.new()
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, 820.0)

	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_patrol", 5.0, 1.0, 0.25)
	cfg.patrol_speed = 100.0
	var ent: TerrainEntityState = TerrainEntityState.new()
	ent.reset(&"ant_p1", cfg, Vector2(950.0, 820.0), 820.0, 900.0, 1000.0, 1.0)
	controller.register_entity(ent)

	for _i: int in range(60):
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)
		assert_eq(ent.cycle_state, TerrainEntityState.CycleState.GROUND_PATROL)
		assert_gte(ent.position.x, 900.0)
		assert_lte(ent.position.x, 1000.0)
		assert_almost_eq(ent.position.y, 820.0, 1e-4)

	# Should have bounced off 1000.0 and reversed direction
	assert_lt(ent.patrol_dir, 0.0)


func test_us3_beam_detection_lifting_and_soft_centering() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)
	beam.effective_width = 180.0

	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_lift", 5.0, 1.0, 0.25)
	var ent: TerrainEntityState = TerrainEntityState.new()
	# Start offset 40 px to the right of beam axis (960.0), still inside half-width (60 px)
	ent.reset(&"ant_l1", cfg, Vector2(1000.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	controller.register_entity(ent)

	for _i: int in range(20):
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_eq(ent.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_lt(ent.position.y, 820.0, "Entity inside beam must lift upward")
	assert_lt(
		absf(ent.position.x - 960.0),
		40.0,
		"Entity inside beam must be softly centered toward beam axis"
	)


func test_ground_oval_detection_captures_entity_within_narrow_band() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_oval", 5.0, 1.0, 0.25)
	var ent: TerrainEntityState = TerrainEntityState.new()
	# Ground depth matches the beam's ground contact point -> inside the oval band.
	ent.reset(&"ant_oval_01", cfg, Vector2(960.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	controller.register_entity(ent)

	@warning_ignore("return_value_discarded")
	controller.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_eq(ent.cycle_state, TerrainEntityState.CycleState.ABDUCTING)


func test_ground_oval_detection_captures_entity_in_upper_half() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_upper", 5.0, 1.0, 0.25)
	var ent: TerrainEntityState = TerrainEntityState.new()
	# 10 px above the beam's ground contact point -> inside the upper half of the
	# oval band (must still capture).
	ent.reset(&"ant_upper_01", cfg, Vector2(960.0, 810.0), 810.0, 800.0, 1100.0, 1.0)
	controller.register_entity(ent)

	@warning_ignore("return_value_discarded")
	controller.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_eq(ent.cycle_state, TerrainEntityState.CycleState.ABDUCTING)


func test_ground_oval_detection_captures_entity_in_lower_half() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_lower", 5.0, 1.0, 0.25)
	var ent: TerrainEntityState = TerrainEntityState.new()
	# 15 px below the beam's ground contact point -> inside the lower half of the
	# oval band. This near semicircle previously went uncaptured.
	ent.reset(&"ant_lower_01", cfg, Vector2(960.0, 835.0), 835.0, 800.0, 1100.0, 1.0)
	controller.register_entity(ent)

	@warning_ignore("return_value_discarded")
	controller.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_eq(ent.cycle_state, TerrainEntityState.CycleState.ABDUCTING)


func test_ground_oval_detection_ignores_entity_above_the_band() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_above", 5.0, 1.0, 0.25)
	var ent: TerrainEntityState = TerrainEntityState.new()
	# 40 px above the beam's ground contact point: inside the old wide depth band
	# but outside the narrow ground-oval band.
	ent.reset(&"ant_above_01", cfg, Vector2(960.0, 780.0), 780.0, 800.0, 1100.0, 1.0)
	controller.register_entity(ent)

	for _i: int in range(10):
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_eq(ent.cycle_state, TerrainEntityState.CycleState.GROUND_PATROL)


func test_ground_oval_detection_ignores_entity_beside_the_beam() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_side", 5.0, 1.0, 0.25)
	var ent: TerrainEntityState = TerrainEntityState.new()
	# Same ground depth, but 150 px to the right of the beam axis (outside
	# effective_width/2 + body_radius).
	ent.reset(&"ant_side_01", cfg, Vector2(1110.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	controller.register_entity(ent)

	for _i: int in range(10):
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_eq(ent.cycle_state, TerrainEntityState.CycleState.GROUND_PATROL)


func test_consumption_triggers_when_entity_body_touches_lower_hatch() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_touch", 5.0, 1.0, 0.25)
	cfg.visual_size = Vector2(20.0, 60.0)
	var entity: TerrainEntityState = TerrainEntityState.new()
	# Anchor sits 60 px below the hatch (its declared body height), so the body
	# top already touches the hatch. Capture must fire without waiting for the
	# anchor to reach the hatch center.
	entity.reset(&"ant_touch_01", cfg, Vector2(960.0, 284.0), 820.0, 96.0, 1824.0, 1.0)
	entity.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.register_entity(entity)

	var events: AbductionFrameEvents = controller.step(0.016, ufo_pos, beam, false)

	assert_eq(entity.cycle_state, TerrainEntityState.CycleState.PROCESSED)
	assert_eq(events.captured_events.size(), 1)


func test_capture_emits_world_pos_at_lower_hatch() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_hatch_pos", 5.0, 1.0, 0.25)
	var entity: TerrainEntityState = TerrainEntityState.new()
	entity.reset(&"ant_hatch_pos_01", cfg, Vector2(960.0, 210.0), 820.0, 96.0, 1824.0, 1.0)
	entity.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.register_entity(entity)

	var events: AbductionFrameEvents = controller.step(0.016, ufo_pos, beam, false)

	assert_eq(events.captured_events.size(), 1)
	var captured: Dictionary = events.captured_events[0]
	var raw_pos: Variant = captured.get("world_pos", Vector2.ZERO)
	var world_pos: Vector2 = Vector2.ZERO
	if raw_pos is Vector2:
		world_pos = raw_pos
	assert_eq(
		world_pos,
		beam.hatch_world_origin,
		"Capture must anchor blood/popup origin to the UFO lower hatch"
	)


func test_us3_weight_boundary_overload_does_not_block_valid_prey() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	# Exact boundary 1.0 -> valid, lifts
	var cow_cfg: EntitySpeciesConfig = _make_organic_config(&"cow_exact", 25.0, 2.0, 1.0)
	var cow: TerrainEntityState = TerrainEntityState.new()
	cow.reset(&"cow_1", cow_cfg, Vector2(950.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	controller.register_entity(cow)

	# Just over boundary 1.001 -> overloaded, vibrates on ground
	var heavy_cfg: EntitySpeciesConfig = _make_organic_config(&"heavy_over", 50.0, 2.5, 1.001)
	var heavy: TerrainEntityState = TerrainEntityState.new()
	heavy.reset(&"heavy_1", heavy_cfg, Vector2(970.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	controller.register_entity(heavy)

	var events: AbductionFrameEvents = null
	for _i: int in range(15):
		events = controller.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_eq(cow.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_lt(cow.position.y, 820.0, "weight_ratio == 1.0 must lift normally")
	assert_false(cow.is_overloaded)

	assert_eq(heavy.cycle_state, TerrainEntityState.CycleState.GROUND_PATROL)
	assert_almost_eq(heavy.position.y, 820.0, 1e-4, "weight_ratio == 1.001 must stay on ground")
	assert_true(heavy.is_overloaded)
	assert_gt(heavy.overload_shake_phase, 0.0)
	assert_true(events.beam_overloaded)
	assert_true(beam.is_overloaded)


func test_us3_inorganic_scrap_is_completely_immune_to_beam() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var scrap_cfg: EntitySpeciesConfig = _make_inorganic_config(&"scrap_pebble", 0.5)
	var scrap: TerrainEntityState = TerrainEntityState.new()
	scrap.reset(&"scrap_1", scrap_cfg, Vector2(960.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	controller.register_entity(scrap)

	var events: AbductionFrameEvents = null
	for _i: int in range(20):
		events = controller.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_eq(scrap.cycle_state, TerrainEntityState.CycleState.GROUND_PATROL)
	assert_almost_eq(scrap.position.y, 820.0, 1e-4)
	assert_false(scrap.is_overloaded)
	assert_false(events.beam_overloaded)
	assert_false(beam.is_overloaded)


func test_us3_free_fall_on_beam_off_clamps_to_ground_and_resets_streak() -> void:
	var controller: AbductionLoopController = _create_controller()
	controller.manual_streak = 3
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_fall", 5.0, 1.0, 0.25)
	var ent: TerrainEntityState = TerrainEntityState.new()
	ent.reset(&"ant_f1", cfg, Vector2(960.0, 500.0), 820.0, 800.0, 1100.0, 1.0)
	ent.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.register_entity(ent)

	# Turn beam off -> transitions to FREE_FALL and resets manual_streak to 0
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, 820.0)
	var release_events: AbductionFrameEvents = controller.step(1.0 / 60.0, ufo_pos, beam, false)
	assert_eq(ent.cycle_state, TerrainEntityState.CycleState.FREE_FALL)
	assert_eq(controller.manual_streak, 0)
	assert_true(release_events.streak_reset)

	# Simulate falling until landing on ground_y = 820.0 with zero ground penetration
	for _i: int in range(180):
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)
		assert_lte(ent.position.y, 820.0, "Free fall must never penetrate below ground_y")

	assert_eq(ent.cycle_state, TerrainEntityState.CycleState.GROUND_PATROL)
	assert_almost_eq(ent.position.y, 820.0, 1e-4)
	assert_almost_eq(ent.velocity.y, 0.0, 1e-4)


func test_us3_fps_equivalence_30_vs_144_and_max_frame_delta_no_missed_captures() -> void:
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_fps", 5.0, 1.0, 0.25)

	# 30 FPS simulation
	var ctrl_30: AbductionLoopController = _create_controller()
	var beam_30: TractorBeamState = _make_active_beam(ufo_pos)
	var ent_30: TerrainEntityState = TerrainEntityState.new()
	ent_30.reset(&"ant_30", cfg, Vector2(960.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	ctrl_30.register_entity(ent_30)
	for _i: int in range(90):
		@warning_ignore("return_value_discarded")
		ctrl_30.step(1.0 / 30.0, ufo_pos, beam_30, false)
		assert_lte(ent_30.position.y, 820.0)

	# 144 FPS simulation (same total 3.0 seconds)
	var ctrl_144: AbductionLoopController = _create_controller()
	var beam_144: TractorBeamState = _make_active_beam(ufo_pos)
	var ent_144: TerrainEntityState = TerrainEntityState.new()
	ent_144.reset(&"ant_144", cfg, Vector2(960.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	ctrl_144.register_entity(ent_144)
	for _i: int in range(432):
		@warning_ignore("return_value_discarded")
		ctrl_144.step(1.0 / 144.0, ufo_pos, beam_144, false)
		assert_lte(ent_144.position.y, 820.0)

	# Spike simulation (0.25 s per frame clamped by MAX_FRAME_DELTA)
	var ctrl_spike: AbductionLoopController = _create_controller()
	var beam_spike: TractorBeamState = _make_active_beam(ufo_pos)
	var ent_spike: TerrainEntityState = TerrainEntityState.new()
	ent_spike.reset(&"ant_spike", cfg, Vector2(960.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	ctrl_spike.register_entity(ent_spike)
	for _i: int in range(40):
		@warning_ignore("return_value_discarded")
		ctrl_spike.step(0.25, ufo_pos, beam_spike, false)
		assert_lte(ent_spike.position.y, 820.0)

	assert_eq(ent_30.cycle_state, TerrainEntityState.CycleState.PROCESSED)
	assert_eq(ent_144.cycle_state, TerrainEntityState.CycleState.PROCESSED)
	assert_eq(ent_spike.cycle_state, TerrainEntityState.CycleState.PROCESSED)


func _make_heavy_boulder_config() -> EntitySpeciesConfig:
	return _make_organic_config(&"boulder_beast_heavy", 80.0, 3.0, 1.25)


func _run_suction_lift(level: int, frame_dt: float, steps: int) -> float:
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)
	beam.effective_vertical_reach = 1000000.0
	var base: IncursionAbductionParams = IncursionAbductionParams.new()
	var resolved: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(base, level, 0)
	resolved.centering_stiffness = 0.0
	var controller: AbductionLoopController = _create_controller()
	controller.set_params(resolved)
	var ent: TerrainEntityState = TerrainEntityState.new()
	ent.reset(
		&"light_lift",
		_make_organic_config(&"light_lift", 5.0, 1.0, 0.25),
		Vector2(960.0, 820.0),
		820.0,
		800.0,
		1100.0,
		1.0
	)
	controller.register_entity(ent)
	for _i: int in range(steps):
		@warning_ignore("return_value_discarded")
		controller.step(frame_dt, ufo_pos, beam, false)
	return ent.position.y


func test_us3_suction_upgrade_unlocks_boulder_beast_heavy() -> void:
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)
	var base: IncursionAbductionParams = IncursionAbductionParams.new()

	var anchored: AbductionLoopController = _create_controller()
	anchored.set_params(MothershipUpgradeEffects.resolve_params(base, 0, 0))
	var anchored_ent: TerrainEntityState = TerrainEntityState.new()
	anchored_ent.reset(
		&"heavy_0", _make_heavy_boulder_config(), Vector2(960.0, 820.0), 820.0, 800.0, 1100.0, 1.0
	)
	anchored.register_entity(anchored_ent)
	for _i: int in range(15):
		@warning_ignore("return_value_discarded")
		anchored.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_eq(anchored_ent.cycle_state, TerrainEntityState.CycleState.GROUND_PATROL)
	assert_almost_eq(anchored_ent.position.y, 820.0, 1e-4)
	assert_true(anchored_ent.is_overloaded)

	var lifted: AbductionLoopController = _create_controller()
	lifted.set_params(MothershipUpgradeEffects.resolve_params(base, 1, 0))
	var lifted_ent: TerrainEntityState = TerrainEntityState.new()
	lifted_ent.reset(
		&"heavy_1", _make_heavy_boulder_config(), Vector2(960.0, 820.0), 820.0, 800.0, 1100.0, 1.0
	)
	lifted.register_entity(lifted_ent)
	for _i: int in range(15):
		@warning_ignore("return_value_discarded")
		lifted.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_eq(lifted_ent.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_lt(lifted_ent.position.y, 820.0, "boulder_beast_heavy must lift at internal level 1")
	assert_false(lifted_ent.is_overloaded)


func test_us3_suction_lift_speed_scales_with_level_and_is_fps_independent() -> void:
	var base: IncursionAbductionParams = IncursionAbductionParams.new()
	var level_0: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(base, 0, 0)
	var level_1: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(base, 1, 0)

	assert_almost_eq(level_0.suction_power, 320.0, 1e-6)
	assert_almost_eq(level_1.suction_power, 320.0 * 1.25, 1e-6)

	var y_30: float = _run_suction_lift(1, 1.0 / 30.0, 15)
	var y_144: float = _run_suction_lift(1, 1.0 / 144.0, 72)
	var y_spike: float = _run_suction_lift(1, SimulationEngine.MAX_FRAME_DELTA, 2)

	assert_almost_eq(y_30, y_144, 0.5, "Lift must be frame-rate independent across 30/144 FPS")
	assert_almost_eq(y_30, y_spike, 0.5, "Lift must be stable under MAX_FRAME_DELTA spikes")

	var y_level_0: float = _run_suction_lift(0, 1.0 / 60.0, 30)
	var lift_ratio: float = (820.0 - y_30) / (820.0 - y_level_0)
	# 006b: level scaling is compound (FR-014). Upgrading suction raises both
	# suction_power (×1.25) and max_weight_capacity (×1.25), which shrinks the
	# weight_ratio penalty, so the effective lift-speed ratio exceeds the flat 1.25.
	var penalty_recovery: float = (
		SuctionPenalty.lift_speed_multiplier(0.25, level_1.max_weight_capacity)
		/ SuctionPenalty.lift_speed_multiplier(0.25, level_0.max_weight_capacity)
	)
	var expected_ratio: float = (level_1.suction_power / level_0.suction_power) * penalty_recovery
	assert_almost_eq(
		lift_ratio,
		expected_ratio,
		0.01,
		"Lift speed must scale by suction_power × weight-penalty recovery per level (FR-014)"
	)


func test_us3_suction_negative_levels_sanitize_to_base() -> void:
	var base: IncursionAbductionParams = IncursionAbductionParams.new()
	var sanitized: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(base, -3, 0)
	assert_almost_eq(sanitized.suction_power, 320.0, 1e-6)
	assert_almost_eq(sanitized.max_weight_capacity, 1.0, 1e-6)


func _make_abducting_entity(
	p_id: StringName, cfg: EntitySpeciesConfig, ufo_pos: Vector2
) -> TerrainEntityState:
	var entity: TerrainEntityState = TerrainEntityState.new()
	entity.reset(p_id, cfg, ufo_pos + Vector2(0.0, 10.0), 820.0, 96.0, 1824.0, 1.0)
	entity.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	return entity


func test_us4_metabolism_reward_uses_resolved_params_without_truncating_small_values() -> void:
	var base: IncursionAbductionParams = IncursionAbductionParams.new()
	var resolved: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(base, 0, 1)
	assert_almost_eq(
		resolved.metabolism_multiplier,
		2.0,
		1e-6,
		"Internal metabolism level 1 must resolve to a ×2 multiplier"
	)

	var controller: AbductionLoopController = _create_controller()
	controller.set_params(resolved)
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var cfg: EntitySpeciesConfig = _make_organic_config(&"micro_organic", 0.0, 1.0, 0.25)
	cfg.base_biomass = BigNumber.try_parse(1.0, -9)
	var entity: TerrainEntityState = _make_abducting_entity(&"micro_01", cfg, ufo_pos)
	controller.register_entity(entity)

	var events: AbductionFrameEvents = controller.step(0.016, ufo_pos, beam, false)
	assert_eq(events.captured_events.size(), 1)
	var reward: BigNumber = _as_big_number(
		events.captured_events[0].get("reward", BigNumber.zero())
	)
	assert_false(reward.is_zero(), "Positive metabolism reward must never truncate to 0")
	assert_true(
		reward.eq(BigNumber.from_non_negative(1.0)),
		"Sub-unit organic reward must round deterministically to min 1 Biomass"
	)


func test_us4_metabolism_combines_exactly_with_neutral_streak_and_chromosomes() -> void:
	var base: IncursionAbductionParams = IncursionAbductionParams.new()
	var resolved: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(base, 0, 2)
	var controller: AbductionLoopController = _create_controller()
	controller.set_params(resolved)
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	# Neutral streak/chromosome multipliers (1.0): 2.5 × 2.0 × 3.0 = 15.0
	var cfg: EntitySpeciesConfig = _make_organic_config(&"cow_metabolism", 2.5, 2.0, 1.0)
	var entity: TerrainEntityState = _make_abducting_entity(&"cow_metabolism_01", cfg, ufo_pos)
	controller.register_entity(entity)

	var events: AbductionFrameEvents = controller.step(0.016, ufo_pos, beam, false)
	assert_eq(events.captured_events.size(), 1)
	var reward: BigNumber = _as_big_number(
		events.captured_events[0].get("reward", BigNumber.zero())
	)
	assert_true(reward.eq(BigNumber.try_parse(1.5, 1)), "Reward must equal 2.5 × 2.0 × 3.0 = 15")
	assert_eq(str(events.captured_events[0].get("reward_display", "")), "15")
	assert_eq(controller.manual_streak, 1, "Neutral streak multiplier must not alter the reward")


func test_us4_inorganic_entities_yield_no_biomass_and_leave_scrap_untouched() -> void:
	var base: IncursionAbductionParams = IncursionAbductionParams.new()
	var controller: AbductionLoopController = _create_controller()
	controller.set_params(MothershipUpgradeEffects.resolve_params(base, 0, 2))
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var scrap_cfg: EntitySpeciesConfig = _make_inorganic_config(&"scrap_metabolism", 0.5)
	var entity: TerrainEntityState = _make_abducting_entity(
		&"scrap_metabolism_01", scrap_cfg, ufo_pos
	)
	controller.register_entity(entity)

	var events: AbductionFrameEvents = controller.step(0.016, ufo_pos, beam, false)
	assert_true(
		events.captured_events.is_empty(),
		"Inorganic entities must not generate a biomass reward event (FR-015)"
	)
	assert_ne(entity.cycle_state, TerrainEntityState.CycleState.PROCESSED)
	assert_true(entity.is_active, "Inorganic entities must remain untouched by metabolism")
	assert_eq(controller.manual_streak, 0, "Inorganic captures must not advance the streak")


func test_us3_has_active_abduction_flag_reflects_abducting_entities() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	assert_false(controller.has_active_abduction(), "No prey -> no active abduction")

	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_flag", 5.0, 1.0, 0.25)
	var ent: TerrainEntityState = TerrainEntityState.new()
	ent.reset(&"ant_flag_01", cfg, Vector2(960.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	controller.register_entity(ent)

	@warning_ignore("return_value_discarded")
	controller.step(1.0 / 60.0, ufo_pos, beam, false)
	assert_eq(ent.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_true(controller.has_active_abduction(), "Abducting prey must set the flag")


func test_us3_radial_force_center_lifts_faster_than_edge() -> void:
	var controller: AbductionLoopController = _create_controller()
	var params: IncursionAbductionParams = IncursionAbductionParams.new()
	params.centering_stiffness = 0.0
	controller.set_params(params)

	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)
	beam.effective_width = 180.0
	beam.effective_vertical_reach = 1000000.0

	var center_cfg: EntitySpeciesConfig = _make_organic_config(&"ant_center", 5.0, 1.0, 0.25)
	var center: TerrainEntityState = TerrainEntityState.new()
	center.reset(&"ant_center_01", center_cfg, Vector2(960.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	controller.register_entity(center)

	var edge_cfg: EntitySpeciesConfig = _make_organic_config(&"ant_edge", 5.0, 1.0, 0.25)
	var edge: TerrainEntityState = TerrainEntityState.new()
	edge.reset(&"ant_edge_01", edge_cfg, Vector2(960.0 + 89.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	controller.register_entity(edge)

	for _i: int in range(20):
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_eq(center.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_eq(edge.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_lt(
		center.position.y,
		edge.position.y,
		"Center-axis prey must lift faster than edge prey (radial force gradient)"
	)


func test_us3_retention_damps_lateral_velocity_when_ship_moves() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)
	beam.effective_vertical_reach = 1000000.0

	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_drag", 5.0, 1.0, 0.25)
	var ent: TerrainEntityState = TerrainEntityState.new()
	ent.reset(&"ant_drag_01", cfg, Vector2(960.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	ent.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.register_entity(ent)

	# Ship moves right each frame; prey must be dragged toward the axis without catapulting
	var max_lateral_speed: float = 0.0
	for _i: int in range(60):
		ufo_pos = Vector2(ufo_pos.x + 30.0, ufo_pos.y)
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)
		var perp: Vector2 = Vector2(-beam.beam_direction.y, beam.beam_direction.x)
		var lateral_speed: float = absf(ent.velocity.dot(perp))
		max_lateral_speed = maxf(max_lateral_speed, lateral_speed)

	assert_lte(
		max_lateral_speed,
		controller.params.suction_power * controller.params.lateral_speed_cap_factor + 1e-3,
		"Lateral/tangential prey speed must stay capped (no slingshot)"
	)
	assert_eq(ent.cycle_state, TerrainEntityState.CycleState.ABDUCTING)


func test_us3_beam_color_reflects_min_radial_efficiency_and_prey_stay_white() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)
	beam.top_width = 180.0
	beam.effective_width = 180.0
	beam.effective_vertical_reach = 1000000.0

	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_color", 5.0, 1.0, 0.25)
	var center: TerrainEntityState = TerrainEntityState.new()
	center.reset(&"ant_color_center", cfg, Vector2(960.0, 400.0), 820.0, 800.0, 1100.0, 1.0)
	center.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.register_entity(center)

	var edge: TerrainEntityState = TerrainEntityState.new()
	edge.reset(&"ant_color_edge", cfg, Vector2(960.0 + 89.0, 400.0), 820.0, 800.0, 1100.0, 1.0)
	edge.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.register_entity(edge)

	@warning_ignore("return_value_discarded")
	@warning_ignore("return_value_discarded")
	controller.step(1.0 / 60.0, ufo_pos, beam, false)

	# Beam color reflects the minimum radial efficiency across ABDUCTING prey (edge prey).
	assert_true(beam.has_active_prey)
	assert_lt(beam.active_radial_efficiency, 1.0)
	assert_gte(beam.active_radial_efficiency, 0.25)

	# Prey must never carry a tint state: TerrainEntityState has no abduction_tint field.
	_assert_entity_has_no_tint(center)
	_assert_entity_has_no_tint(edge)


func test_us3_overload_red_beam_without_active_prey_tint() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)
	beam.effective_vertical_reach = 1000000.0

	var heavy_cfg: EntitySpeciesConfig = _make_organic_config(&"heavy_color", 50.0, 2.5, 1.25)
	var heavy: TerrainEntityState = TerrainEntityState.new()
	heavy.reset(&"heavy_color_01", heavy_cfg, Vector2(960.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	controller.register_entity(heavy)

	@warning_ignore("return_value_discarded")
	@warning_ignore("return_value_discarded")
	controller.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_true(heavy.is_overloaded)
	assert_true(beam.is_overloaded)
	assert_false(beam.has_active_prey, "Overloaded prey stays on ground, so no active abduction")
	_assert_entity_has_no_tint(heavy)


func test_us3_landing_after_ejection_recenters_patrol_bounds_without_jump() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)
	beam.effective_vertical_reach = 1000000.0

	var cfg: EntitySpeciesConfig = _make_organic_config(&"ant_eject", 5.0, 1.0, 0.25)
	var ent: TerrainEntityState = TerrainEntityState.new()
	# Narrow patrol bounds (span 40) so a lateral ejection lands beyond the original range.
	ent.reset(&"ant_eject_01", cfg, Vector2(960.0, 500.0), 820.0, 940.0, 980.0, 1.0)
	ent.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	ent.velocity = Vector2(400.0, 0.0)
	controller.register_entity(ent)

	var orig_min: float = ent.patrol_min_x
	var orig_max: float = ent.patrol_max_x
	var orig_span: float = orig_max - orig_min

	# Beam off -> prey ejected laterally, falls and lands.
	@warning_ignore("return_value_discarded")
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, 820.0)
	for _i: int in range(400):
		@warning_ignore("return_value_discarded")
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)
		if ent.cycle_state == TerrainEntityState.CycleState.GROUND_PATROL:
			break

	assert_eq(ent.cycle_state, TerrainEntityState.CycleState.GROUND_PATROL)
	# Vertical axis synced exactly to the landing lane (no residual Y offset).
	assert_almost_eq(ent.position.y, ent.ground_y, 1e-4)
	# Horizontal axis resumed from the landing point without snapping back to the old bounds.
	assert_gt(ent.position.x, orig_max, "Ejected prey must land beyond its original patrol range")
	assert_gte(ent.position.x, ent.patrol_min_x)
	assert_lte(ent.position.x, ent.patrol_max_x)
	# Patrol bounds recentered around the landing point, preserving the original span.
	assert_almost_eq(ent.patrol_max_x - ent.patrol_min_x, orig_span, 1e-3)


func _make_us2_inorganic_config(
	id_val: StringName, weight_val: float, scrap_val: float = 10.0, capture_radius_val: float = 16.0
) -> EntitySpeciesConfig:
	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.species_id = id_val
	cfg.species_category = EntitySpeciesConfig.SpeciesCategory.INORGANIC_SCRAP
	cfg.kind = EntitySpeciesConfig.EntityKind.INORGANIC
	cfg.is_organic = false
	cfg.is_static_ground = true
	cfg.patrol_speed = 0.0
	# Overload is now keyed off weight_ratio (G2); effective_mass is inert for suction.
	cfg.weight_ratio = weight_val
	cfg.scrap_base = BigNumber.from_non_negative(scrap_val)
	cfg.base_biomass = BigNumber.zero()
	cfg.visual_size = Vector2(capture_radius_val * 2.0, capture_radius_val * 2.0)
	return cfg


func test_us2_inorganic_weight_boundary_1_0_lifts_vs_1_0001_anchored() -> void:
	var controller: AbductionLoopController = _create_controller()
	controller.params.max_weight_capacity = 1.0
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var light_cfg: EntitySpeciesConfig = _make_us2_inorganic_config(&"inorg_exact_1", 1.0)
	var light_ent: TerrainEntityState = TerrainEntityState.new()
	light_ent.reset(
		&"inorg_exact_1_01", light_cfg, Vector2(950.0, 820.0), 820.0, 800.0, 1100.0, 1.0
	)

	var heavy_cfg: EntitySpeciesConfig = _make_us2_inorganic_config(&"inorg_over_1", 1.0001)
	var heavy_ent: TerrainEntityState = TerrainEntityState.new()
	heavy_ent.reset(&"inorg_over_1_01", heavy_cfg, Vector2(970.0, 820.0), 820.0, 800.0, 1100.0, 1.0)

	controller.register_entity(light_ent)
	controller.register_entity(heavy_ent)

	for _i: int in range(20):
		@warning_ignore("return_value_discarded")
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_eq(light_ent.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_lt(light_ent.position.y, 820.0, "Weight 1.0 must lift when suction_power is 1.0")
	assert_false(light_ent.is_overloaded)

	assert_eq(heavy_ent.cycle_state, TerrainEntityState.CycleState.GROUND_PATROL)
	assert_almost_eq(heavy_ent.position.y, 820.0, 1e-4, "Weight 1.0001 must stay anchored")
	assert_true(heavy_ent.is_overloaded)


func test_us2_mixed_beam_light_inorganic_lifts_while_heavy_overloads() -> void:
	var controller: AbductionLoopController = _create_controller()
	controller.params.max_weight_capacity = 1.0
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var light_ent: TerrainEntityState = TerrainEntityState.new()
	light_ent.reset(
		&"mix_light",
		_make_us2_inorganic_config(&"mix_l", 0.5),
		Vector2(955.0, 820.0),
		820.0,
		800.0,
		1100.0,
		1.0
	)
	var heavy_ent: TerrainEntityState = TerrainEntityState.new()
	heavy_ent.reset(
		&"mix_heavy",
		_make_us2_inorganic_config(&"mix_h", 2.0),
		Vector2(965.0, 820.0),
		820.0,
		800.0,
		1100.0,
		1.0
	)

	controller.register_entity(light_ent)
	controller.register_entity(heavy_ent)

	for _i: int in range(15):
		@warning_ignore("return_value_discarded")
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_eq(light_ent.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_lt(light_ent.position.y, 820.0)
	assert_eq(heavy_ent.cycle_state, TerrainEntityState.CycleState.GROUND_PATROL)
	assert_true(heavy_ent.is_overloaded)


func test_us2_inorganic_heavy_inertia_sway_keeps_visual_scale_one() -> void:
	var controller: AbductionLoopController = _create_controller()
	controller.params.max_weight_capacity = 2.0
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var ent: TerrainEntityState = TerrainEntityState.new()
	ent.reset(
		&"sway_inorg",
		_make_us2_inorganic_config(&"sway_cfg", 1.0),
		Vector2(945.0, 820.0),
		820.0,
		800.0,
		1100.0,
		1.0
	)
	controller.register_entity(ent)

	for _i: int in range(30):
		@warning_ignore("return_value_discarded")
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_eq(ent.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_eq(ent.visual_scale, Vector2.ONE, "Inorganic objects must not have elastic stretch")


func test_us2_inorganic_early_release_falls_with_zero_mi_and_immediate_audio_cut() -> void:
	var controller: AbductionLoopController = _create_controller()
	controller.params.max_weight_capacity = 2.0
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var ent: TerrainEntityState = TerrainEntityState.new()
	ent.reset(
		&"drop_inorg",
		_make_us2_inorganic_config(&"drop_cfg", 1.0),
		Vector2(960.0, 820.0),
		820.0,
		800.0,
		1100.0,
		1.0
	)
	controller.register_entity(ent)

	for _i: int in range(30):
		@warning_ignore("return_value_discarded")
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)
	assert_lt(ent.position.y, 820.0)

	@warning_ignore("return_value_discarded")
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, 820.0)
	var release_events: AbductionFrameEvents = controller.step(1.0 / 60.0, ufo_pos, beam, false)
	assert_eq(ent.cycle_state, TerrainEntityState.CycleState.FREE_FALL)
	var stopped_drop_inorg: bool = false
	for entry: Dictionary in release_events.magnetic_tension_stopped:
		if entry.get("entity_id", &"") == &"drop_inorg":
			stopped_drop_inorg = true
			break
	assert_true(stopped_drop_inorg, "Early release must immediately cut magnetic tension audio")

	var landed: bool = false
	for _i: int in range(300):
		var ev: AbductionFrameEvents = controller.step(1.0 / 60.0, ufo_pos, beam, false)
		if ent.cycle_state == TerrainEntityState.CycleState.GROUND_PATROL:
			landed = true
			assert_eq(
				ev.captured_events.size(), 0, "Early release fall must grant 0 M.I. / 0 captures"
			)
			break
	assert_true(landed)
	assert_almost_eq(ent.position.y, 820.0, 1e-4)


func test_us2_inorganic_pause_freezes_motion_and_30_vs_144_fps_equivalence() -> void:
	var c30: AbductionLoopController = _create_controller()
	var c144: AbductionLoopController = _create_controller()
	c30.params.max_weight_capacity = 2.0
	c144.params.max_weight_capacity = 2.0

	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var b30: TractorBeamState = _make_active_beam(ufo_pos)
	var b144: TractorBeamState = _make_active_beam(ufo_pos)

	var e30: TerrainEntityState = TerrainEntityState.new()
	e30.reset(
		&"fps_inorg",
		_make_us2_inorganic_config(&"fps_cfg", 1.0),
		Vector2(960.0, 820.0),
		820.0,
		800.0,
		1100.0,
		1.0
	)
	var e144: TerrainEntityState = TerrainEntityState.new()
	e144.reset(
		&"fps_inorg",
		_make_us2_inorganic_config(&"fps_cfg", 1.0),
		Vector2(960.0, 820.0),
		820.0,
		800.0,
		1100.0,
		1.0
	)

	c30.register_entity(e30)
	c144.register_entity(e144)

	for _i: int in range(15):
		@warning_ignore("return_value_discarded")
		c30.step(1.0 / 30.0, ufo_pos, b30, false)
	for _i: int in range(72):
		@warning_ignore("return_value_discarded")
		c144.step(1.0 / 144.0, ufo_pos, b144, false)

	var lift_30: float = 820.0 - e30.position.y
	var lift_144: float = 820.0 - e144.position.y
	assert_gt(lift_30, 1.0)
	var rel_diff: float = absf(lift_30 - lift_144) / maxf(lift_144, 1e-4)
	assert_lt(rel_diff, 0.02, "30 FPS vs 144 FPS lift delta must be < 2%")

	var frozen_pos: Vector2 = e30.position
	@warning_ignore("return_value_discarded")
	c30.step(0.5, ufo_pos, b30, true)
	assert_eq(e30.position, frozen_pos, "Pause must freeze inorganic motion")


func test_us3_mass_scaled_damped_shake_triggers_on_capture_and_freezes_in_pause() -> void:
	var controller: AbductionLoopController = _create_controller()
	controller.params.active_inorganic_bonuses = 1.0
	controller.params.max_weight_capacity = 10.0
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	var light_cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	light_cfg.species_id = &"scrap_light"
	light_cfg.kind = EntitySpeciesConfig.EntityKind.INORGANIC
	light_cfg.is_organic = false
	light_cfg.effective_mass = BigNumber.from_non_negative(1.0)
	light_cfg.scrap_base = BigNumber.from_non_negative(10.0)
	light_cfg.size_multiplier = 1.0

	var heavy_cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	heavy_cfg.species_id = &"scrap_heavy"
	heavy_cfg.kind = EntitySpeciesConfig.EntityKind.INORGANIC
	heavy_cfg.is_organic = false
	heavy_cfg.effective_mass = BigNumber.from_non_negative(5.0)
	heavy_cfg.scrap_base = BigNumber.from_non_negative(50.0)
	heavy_cfg.size_multiplier = 2.0

	var light_ent: TerrainEntityState = TerrainEntityState.new()
	light_ent.reset(&"scrap_light_1", light_cfg, Vector2(960.0, 240.0), 820.0, 800.0, 1100.0, 1.0)
	light_ent.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.register_entity(light_ent)

	var ev_light: AbductionFrameEvents = controller.step(0.016, ufo_pos, beam, false)
	assert_eq(ev_light.captured_events.size(), 1)
	var light_is_inorganic: bool = ev_light.captured_events[0].get("is_inorganic", false)
	assert_true(light_is_inorganic)
	var shake_after_light: float = controller.get_shake_amplitude()
	assert_gt(shake_after_light, 0.0)

	# Pause must freeze shake decay
	@warning_ignore("return_value_discarded")
	@warning_ignore("return_value_discarded")
	controller.step(0.5, ufo_pos, beam, true)
	assert_almost_eq(
		controller.get_shake_amplitude(),
		shake_after_light,
		1e-6,
		"Pause must freeze damped shake amplitude"
	)

	# Unpause decays shake
	@warning_ignore("return_value_discarded")
	@warning_ignore("return_value_discarded")
	controller.step(0.5, ufo_pos, beam, false)
	assert_lt(controller.get_shake_amplitude(), shake_after_light)

	# Heavy inorganic produces larger shake than light
	var heavy_ent: TerrainEntityState = TerrainEntityState.new()
	heavy_ent.reset(&"scrap_heavy_1", heavy_cfg, Vector2(960.0, 240.0), 820.0, 800.0, 1100.0, 1.0)
	heavy_ent.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.register_entity(heavy_ent)
	for _i: int in range(10):
		var ev_heavy: AbductionFrameEvents = controller.step(0.016, ufo_pos, beam, false)
		if ev_heavy.captured_events.size() > 0:
			break
	assert_gt(controller.get_shake_amplitude(), shake_after_light)


## 006b — unified is_heavy (G2), lift_speed via SuctionPenalty (G3), individual penalty (FR-013)


func _run_weighted_lift(
	p_weight_ratio: float, steps: int, p_resistance_factor: float = 1.0
) -> float:
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)
	beam.effective_vertical_reach = 1000000.0
	var params: IncursionAbductionParams = IncursionAbductionParams.new()
	params.centering_stiffness = 0.0
	var controller: AbductionLoopController = _create_controller()
	controller.set_params(params)
	var cfg: EntitySpeciesConfig = _make_organic_config(&"weighted_lift", 5.0, 1.0, p_weight_ratio)
	cfg.resistance_factor = p_resistance_factor
	var ent: TerrainEntityState = TerrainEntityState.new()
	ent.reset(&"weighted_lift", cfg, Vector2(960.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	controller.register_entity(ent)
	for _i: int in range(steps):
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)
	return ent.position.y


func test_unified_is_heavy_inorganic_keys_off_weight_ratio_not_effective_mass() -> void:
	var controller: AbductionLoopController = _create_controller()
	controller.params.max_weight_capacity = 1.0
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)
	beam.effective_vertical_reach = 1000000.0

	# Huge effective_mass but light weight_ratio: unified rule keys off weight_ratio, so it lifts.
	var light_cfg: EntitySpeciesConfig = _make_us2_inorganic_config(&"scrap_light_ratio", 0.5)
	light_cfg.effective_mass = BigNumber.from_non_negative(999.0)
	var light_ent: TerrainEntityState = TerrainEntityState.new()
	light_ent.reset(
		&"scrap_light_ratio_01", light_cfg, Vector2(955.0, 820.0), 820.0, 800.0, 1100.0, 1.0
	)

	# Tiny effective_mass but weight_ratio > capacity: unified rule anchors it.
	var heavy_cfg: EntitySpeciesConfig = _make_us2_inorganic_config(&"scrap_heavy_ratio", 1.001)
	heavy_cfg.effective_mass = BigNumber.from_non_negative(0.001)
	var heavy_ent: TerrainEntityState = TerrainEntityState.new()
	heavy_ent.reset(
		&"scrap_heavy_ratio_01", heavy_cfg, Vector2(965.0, 820.0), 820.0, 800.0, 1100.0, 1.0
	)

	controller.register_entity(light_ent)
	controller.register_entity(heavy_ent)

	for _i: int in range(20):
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)

	assert_eq(
		light_ent.cycle_state,
		TerrainEntityState.CycleState.ABDUCTING,
		"weight_ratio 0.5 must lift despite huge effective_mass (G2)"
	)
	assert_false(light_ent.is_overloaded)
	assert_lt(light_ent.position.y, 820.0)

	assert_eq(
		heavy_ent.cycle_state,
		TerrainEntityState.CycleState.GROUND_PATROL,
		"weight_ratio 1.001 must anchor despite tiny effective_mass (G2)"
	)
	assert_true(heavy_ent.is_overloaded)
	assert_almost_eq(heavy_ent.position.y, 820.0, 1e-4)


func test_lift_speed_ignores_resistance_factor_uses_weight_penalty() -> void:
	var hi_res_y: float = _run_weighted_lift(0.10, 30, 10.0)
	var lo_res_y: float = _run_weighted_lift(0.10, 30, 1.0)
	assert_almost_eq(
		hi_res_y, lo_res_y, 0.5, "resistance_factor must no longer affect lift speed (G3)"
	)
	assert_lt(hi_res_y, 820.0, "light entity must lift regardless of resistance_factor")


func test_individual_weight_penalty_light_lifts_faster_than_heavy() -> void:
	var light_y: float = _run_weighted_lift(0.10, 40)
	var heavy_y: float = _run_weighted_lift(1.0, 40)
	assert_lt(
		light_y, heavy_y, "ratio 0.10 must out-lift ratio 1.0 under individual penalty (FR-013)"
	)
	assert_lt(light_y, 820.0, "light entity must lift near base speed")
	assert_lt(heavy_y, 820.0, "ratio 1.0 must still lift (guaranteed 10% floor)")


func test_ratio_one_floor_entity_releases_and_falls_on_beam_off() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)
	beam.effective_vertical_reach = 1000000.0

	var cfg: EntitySpeciesConfig = _make_organic_config(&"floor_fall", 5.0, 1.0, 1.0)
	var ent: TerrainEntityState = TerrainEntityState.new()
	ent.reset(&"floor_fall_01", cfg, Vector2(960.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	controller.register_entity(ent)

	for _i: int in range(40):
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)
	assert_lt(ent.position.y, 820.0, "ratio 1.0 must lift at the guaranteed floor")
	assert_eq(ent.cycle_state, TerrainEntityState.CycleState.ABDUCTING)

	@warning_ignore("return_value_discarded")
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, 820.0)
	@warning_ignore("return_value_discarded")
	controller.step(1.0 / 60.0, ufo_pos, beam, false)
	assert_eq(
		ent.cycle_state,
		TerrainEntityState.CycleState.FREE_FALL,
		"beam off must release a floor-lifted entity to free fall (FR-015)"
	)

	for _i: int in range(200):
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)
		if ent.cycle_state == TerrainEntityState.CycleState.GROUND_PATROL:
			break
	assert_eq(ent.cycle_state, TerrainEntityState.CycleState.GROUND_PATROL)
	assert_almost_eq(ent.position.y, 820.0, 1e-4)


func test_weight_penalized_lift_freezes_exactly_on_pause() -> void:
	var controller: AbductionLoopController = _create_controller()
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)
	beam.effective_vertical_reach = 1000000.0

	var cfg: EntitySpeciesConfig = _make_organic_config(&"pause_lift", 5.0, 1.0, 1.0)
	var ent: TerrainEntityState = TerrainEntityState.new()
	ent.reset(&"pause_lift_01", cfg, Vector2(960.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	controller.register_entity(ent)

	for _i: int in range(20):
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)
	assert_lt(ent.position.y, 820.0)

	var frozen_pos: Vector2 = ent.position
	var frozen_vel: Vector2 = ent.velocity
	@warning_ignore("return_value_discarded")
	controller.step(0.5, ufo_pos, beam, true)
	assert_eq(ent.position, frozen_pos, "pause must freeze weighted lift position")
	assert_eq(ent.velocity, frozen_vel, "pause must freeze weighted lift velocity")


func test_lift_ramp_and_vertical_cap_prevent_instant_abduction_at_scale_2_plus() -> void:
	var ufo_pos: Vector2 = Vector2(960.0, 100.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)
	beam.effective_vertical_reach = 1000000.0

	var params: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(
		IncursionAbductionParams.new(), 4, 0, 12.0, 1.25
	)
	params.centering_stiffness = 0.0
	var controller: AbductionLoopController = _create_controller()
	controller.set_params(params)

	var cfg: EntitySpeciesConfig = _make_organic_config(&"light_scale2", 5.0, 1.0, 0.25)
	var ent: TerrainEntityState = TerrainEntityState.new()
	ent.reset(&"light_scale2_01", cfg, Vector2(960.0, 820.0), 820.0, 800.0, 1100.0, 1.0)
	controller.register_entity(ent)

	# First 1/60s tick: ramp_mult is near floor (0.15 -> ~0.27), never instant 100%
	@warning_ignore("return_value_discarded")
	controller.step(1.0 / 60.0, ufo_pos, beam, false)
	var initial_speed: float = absf(ent.velocity.y)
	assert_gt(initial_speed, 0.0, "light entity must start lifting immediately")
	assert_lt(
		initial_speed,
		params.max_lift_speed * 0.5,
		"initial liftoff speed must be smoothed by the 0.12s ramp"
	)

	# After ramp completes (> 0.12s), vertical speed must never exceed max_lift_speed cap
	for _i: int in range(25):
		@warning_ignore("return_value_discarded")
		controller.step(1.0 / 60.0, ufo_pos, beam, false)
		assert_lte(
			absf(ent.velocity.y),
			params.max_lift_speed + 1.0,
			"vertical lift speed must stay capped at max_lift_speed"
		)


func test_us541_composite_biomass_multipliers_and_min_one_rounding() -> void:
	var controller: AbductionLoopController = _create_controller()
	var resolved: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(
		IncursionAbductionParams.new(), 0, 2, 1.0, 1.0, 1.5, 2.0
	)
	controller.set_params(resolved)

	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var beam: TractorBeamState = _make_active_beam(ufo_pos)

	# base_biomass=10, size=1.0, metabolism=3 (lv2+1), streak=1.5, chromo=2.0 -> 10*1*3*1.5*2 = 90
	var cfg: EntitySpeciesConfig = _make_organic_config(&"comp_prey", 10.0, 1.0, 0.25)
	var ent: TerrainEntityState = TerrainEntityState.new()
	ent.reset(&"comp_01", cfg, beam.hatch_world_origin, 820.0, 800.0, 1100.0, 1.0)
	ent.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.register_entity(ent)

	var ev: AbductionFrameEvents = controller.step(0.016, ufo_pos, beam, false)
	assert_eq(ev.captured_events.size(), 1)
	var reward: BigNumber = ev.captured_events[0]["reward"]
	assert_true(reward.eq(BigNumber.from_non_negative(90.0)), "10 * 3 * 1.5 * 2 = 90")

	# Sub-unit reward (0.2 * 0.5 * 1.0 * 1.0 * 1.0 = 0.1) must round deterministically to min 1
	var min_params: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(
		IncursionAbductionParams.new(), 0, 0, 1.0, 1.0, 1.0, 1.0
	)
	controller.set_params(min_params)
	var tiny_cfg: EntitySpeciesConfig = _make_organic_config(&"tiny_prey", 0.2, 0.5, 0.1)
	var tiny_ent: TerrainEntityState = TerrainEntityState.new()
	tiny_ent.reset(&"tiny_01", tiny_cfg, beam.hatch_world_origin, 820.0, 800.0, 1100.0, 1.0)
	tiny_ent.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	controller.register_entity(tiny_ent)

	var ev_tiny: AbductionFrameEvents = controller.step(0.016, ufo_pos, beam, false)
	assert_eq(ev_tiny.captured_events.size(), 1)
	var tiny_reward: BigNumber = ev_tiny.captured_events[0]["reward"]
	assert_true(
		tiny_reward.eq(BigNumber.from_non_negative(1.0)),
		"Valid organic capture must never truncate below 1 Biomass"
	)


func test_us512_z_lane_expansion_blocks_adjacent_lane_at_level_1_and_captures_at_level_3_to_5(
) -> void:
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var center_z: float = 760.0
	var adjacent_z: float = 840.0  # +80 px adjacent Z lane

	# Level 1 (1.00x -> effective_depth = 72 px, rz = 36 px < 80 px): adjacent lane NOT captured
	var ctrl_l1: AbductionLoopController = _create_controller()
	var beam_l1: TractorBeamState = TractorBeamState.new()
	beam_l1.apply_scale_factors(1.0, 1.0, 1.0, 1.0)
	@warning_ignore("return_value_discarded")
	beam_l1.step(0.016, false, false, ufo_pos, 0.0, center_z)
	@warning_ignore("return_value_discarded")
	beam_l1.step(0.1, true, false, ufo_pos, 0.0, center_z)

	var cfg: EntitySpeciesConfig = _make_organic_config(&"lane_ant", 5.0, 1.0, 0.15)
	var ent_center_l1: TerrainEntityState = TerrainEntityState.new()
	ent_center_l1.reset(&"c_l1", cfg, Vector2(960.0, center_z), center_z, 800.0, 1100.0, 1.0)
	var ent_adj_l1: TerrainEntityState = TerrainEntityState.new()
	ent_adj_l1.reset(&"a_l1", cfg, Vector2(960.0, adjacent_z), adjacent_z, 800.0, 1100.0, 1.0)
	ctrl_l1.register_entity(ent_center_l1)
	ctrl_l1.register_entity(ent_adj_l1)
	@warning_ignore("return_value_discarded")
	ctrl_l1.step(0.05, ufo_pos, beam_l1, false)

	assert_eq(ent_center_l1.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_eq(
		ent_adj_l1.cycle_state,
		TerrainEntityState.CycleState.GROUND_PATROL,
		"Level 1 beam must NOT capture entity on adjacent Z lane (+80 px)"
	)

	# Level 3 (2.25x -> effective_depth = 162 px, rz = 81 px >= 80 px): BOTH lanes captured!
	var ctrl_l3: AbductionLoopController = _create_controller()
	var beam_l3: TractorBeamState = TractorBeamState.new()
	beam_l3.apply_scale_factors(1.0, 1.0, 1.0, MothershipUpgradeEffects.beam_width_factor(2))
	@warning_ignore("return_value_discarded")
	beam_l3.step(0.016, false, false, ufo_pos, 0.0, center_z)
	@warning_ignore("return_value_discarded")
	beam_l3.step(0.1, true, false, ufo_pos, 0.0, center_z)

	var ent_center_l3: TerrainEntityState = TerrainEntityState.new()
	ent_center_l3.reset(&"c_l3", cfg, Vector2(960.0, center_z), center_z, 800.0, 1100.0, 1.0)
	var ent_adj_l3: TerrainEntityState = TerrainEntityState.new()
	ent_adj_l3.reset(&"a_l3", cfg, Vector2(960.0, adjacent_z), adjacent_z, 800.0, 1100.0, 1.0)
	ctrl_l3.register_entity(ent_center_l3)
	ctrl_l3.register_entity(ent_adj_l3)
	@warning_ignore("return_value_discarded")
	ctrl_l3.step(0.05, ufo_pos, beam_l3, false)

	assert_eq(ent_center_l3.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_eq(
		ent_adj_l3.cycle_state,
		TerrainEntityState.CycleState.ABDUCTING,
		"Level 3+ beam must capture adjacent Z lane (+80 px) simultaneously with center lane"
	)


func test_us512_simultaneous_cap_priority_tiebreak_retention_relay_color_and_clusters() -> void:
	var ufo_pos: Vector2 = Vector2(960.0, 200.0)
	var ground_z: float = 760.0

	# 1) Level 1 cap = 2: 5 prey inside ellipse -> only 2 closest abducted, 3 stay on ground.
	# Tie-break at identical distance prefers ascending entity_id ("prey_a" before "prey_b").
	var ctrl: AbductionLoopController = _create_controller()
	ctrl.params.max_simultaneous_targets = 2
	var beam: TractorBeamState = TractorBeamState.new()
	beam.apply_scale_factors(1.0, 1.0, 1.0, 2.25)
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_pos, 0.0, ground_z)
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ufo_pos, 0.0, ground_z)

	var light_cfg: EntitySpeciesConfig = _make_organic_config(&"cap_light", 5.0, 1.0, 0.10)
	var heavy_cfg: EntitySpeciesConfig = _make_organic_config(&"cap_heavy", 10.0, 1.0, 0.85)
	var hostile_cfg: EntitySpeciesConfig = _make_organic_config(&"cap_hostile", 5.0, 1.0, 0.10)
	hostile_cfg.is_hostile_threat = true

	var p_center: TerrainEntityState = TerrainEntityState.new()
	p_center.reset(
		&"prey_0_center", light_cfg, Vector2(960.0, ground_z), ground_z, 800.0, 1100.0, 1.0
	)
	var p_tie_b: TerrainEntityState = TerrainEntityState.new()
	p_tie_b.reset(&"prey_b", light_cfg, Vector2(980.0, ground_z), ground_z, 800.0, 1100.0, 1.0)
	var p_tie_a: TerrainEntityState = TerrainEntityState.new()
	p_tie_a.reset(&"prey_a", light_cfg, Vector2(940.0, ground_z), ground_z, 800.0, 1100.0, 1.0)
	var p_far_heavy: TerrainEntityState = TerrainEntityState.new()
	p_far_heavy.reset(
		&"prey_heavy_wait", heavy_cfg, Vector2(1010.0, ground_z), ground_z, 800.0, 1100.0, 1.0
	)
	var p_far_2: TerrainEntityState = TerrainEntityState.new()
	p_far_2.reset(&"prey_far", light_cfg, Vector2(1020.0, ground_z), ground_z, 800.0, 1100.0, 1.0)
	var hostile: TerrainEntityState = TerrainEntityState.new()
	hostile.reset(
		&"hostile_center", hostile_cfg, Vector2(960.0, ground_z), ground_z, 800.0, 1100.0, 1.0
	)

	for e: TerrainEntityState in [p_tie_b, p_far_heavy, p_center, p_far_2, p_tie_a, hostile]:
		ctrl.register_entity(e)

	@warning_ignore("return_value_discarded")
	ctrl.step(0.016, ufo_pos, beam, false)

	assert_eq(p_center.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_eq(
		p_tie_a.cycle_state,
		TerrainEntityState.CycleState.ABDUCTING,
		"Deterministic tie-break must pick prey_a before prey_b"
	)
	assert_eq(p_tie_b.cycle_state, TerrainEntityState.CycleState.GROUND_PATROL)
	assert_eq(p_far_heavy.cycle_state, TerrainEntityState.CycleState.GROUND_PATROL)
	assert_eq(p_far_2.cycle_state, TerrainEntityState.CycleState.GROUND_PATROL)
	assert_eq(
		hostile.cycle_state,
		TerrainEntityState.CycleState.GROUND_PATROL,
		"Active hostile must never take a slot"
	)
	# Heavy prey waiting outside cap must NOT affect heaviest_weight_efficiency
	assert_almost_eq(
		beam.heaviest_abducting_weight_ratio,
		0.10,
		1e-4,
		"Waiting heavy prey outside cap must not affect beam weight color"
	)

	# 2) Slot retention: adding a brand-new entity at exact center must NOT evict p_tie_a
	var p_new_center: TerrainEntityState = TerrainEntityState.new()
	p_new_center.reset(
		&"prey_00_new", light_cfg, Vector2(960.0, ground_z), ground_z, 800.0, 1100.0, 1.0
	)
	ctrl.register_entity(p_new_center)
	@warning_ignore("return_value_discarded")
	ctrl.step(0.016, ufo_pos, beam, false)
	assert_eq(p_tie_a.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_eq(
		p_new_center.cycle_state,
		TerrainEntityState.CycleState.GROUND_PATROL,
		"New closer prey must NOT evict an entity already ABDUCTING"
	)

	# 3) Immediate same-tick relay: when p_center reaches hatch, p_new_center takes its slot!
	p_center.position = beam.hatch_world_origin
	@warning_ignore("return_value_discarded")
	ctrl.step(0.016, ufo_pos, beam, false)
	assert_eq(p_center.cycle_state, TerrainEntityState.CycleState.PROCESSED)
	assert_eq(
		p_new_center.cycle_state,
		TerrainEntityState.CycleState.ABDUCTING,
		"Freed slot must relay immediately in the same tick to the highest-priority candidate"
	)

	# 4) Full cluster (8 prey inside ellipse): lifts min(8, beam_max_simultaneous_targets(lvl))
	for lvl: int in [0, 2, 4]:
		var expected_lifted: int = mini(
			8, MothershipUpgradeEffects.beam_max_simultaneous_targets(lvl)
		)
		var c_cluster: AbductionLoopController = _create_controller()
		c_cluster.params.max_simultaneous_targets = (
			MothershipUpgradeEffects.beam_max_simultaneous_targets(lvl)
		)
		var b_cluster: TractorBeamState = TractorBeamState.new()
		b_cluster.apply_scale_factors(1.0, 1.0, 1.0, 5.0625)
		@warning_ignore("return_value_discarded")
		b_cluster.step(0.016, false, false, ufo_pos, 0.0, ground_z)
		@warning_ignore("return_value_discarded")
		b_cluster.step(0.1, true, false, ufo_pos, 0.0, ground_z)
		for i: int in range(8):
			var ce: TerrainEntityState = TerrainEntityState.new()
			ce.reset(
				StringName("cl_%d" % i),
				light_cfg,
				Vector2(920.0 + float(i * 12), ground_z),
				ground_z,
				700.0,
				1200.0,
				1.0
			)
			c_cluster.register_entity(ce)
		@warning_ignore("return_value_discarded")
		c_cluster.step(0.016, ufo_pos, b_cluster, false)
		var lifted_count: int = 0
		for e: TerrainEntityState in c_cluster.entities:
			if e.cycle_state == TerrainEntityState.CycleState.ABDUCTING:
				lifted_count += 1
		assert_eq(
			lifted_count,
			expected_lifted,
			"Cluster of 8 at level %d must lift %d targets" % [lvl, expected_lifted]
		)


func test_lateral_x_displacement_drops_to_free_fall_and_prevents_infinite_rise() -> void:
	var ground_z: float = 800.0
	var ufo_start: Vector2 = Vector2(960.0, 200.0)
	var heavy_cfg: EntitySpeciesConfig = _make_organic_config(&"lat_heavy", 10.0, 1.0, 0.85)
	var light_cfg: EntitySpeciesConfig = _make_organic_config(&"lat_light", 5.0, 1.0, 0.10)

	# 1) Level 1 (tube 88 px): abduct heavy entity (cap = 1), then move UFO laterally outside X.
	var ctrl: AbductionLoopController = _create_controller()
	ctrl.params.max_simultaneous_targets = 1
	var beam: TractorBeamState = TractorBeamState.new()
	beam.apply_scale_factors(1.0, 1.0, 1.0, 1.0)
	@warning_ignore("return_value_discarded")
	beam.step(0.016, false, false, ufo_start, 0.0, ground_z)
	@warning_ignore("return_value_discarded")
	beam.step(0.1, true, false, ufo_start, 0.0, ground_z)

	var heavy_ent: TerrainEntityState = TerrainEntityState.new()
	heavy_ent.reset(&"h_lat", heavy_cfg, Vector2(960.0, ground_z), ground_z, 600.0, 1400.0, 1.0)
	var waiting_light: TerrainEntityState = TerrainEntityState.new()
	waiting_light.reset(
		&"l_wait", light_cfg, Vector2(1180.0, ground_z), ground_z, 600.0, 1400.0, 1.0
	)
	ctrl.register_entity(heavy_ent)
	ctrl.register_entity(waiting_light)

	for _i: int in range(10):
		@warning_ignore("return_value_discarded")
		ctrl.step(1.0 / 60.0, ufo_start, beam, false)
	assert_eq(heavy_ent.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_almost_eq(beam.heaviest_abducting_weight_ratio, 0.85, 1e-4)
	var height_at_release: float = heavy_ent.position.y
	assert_lt(height_at_release, ground_z)

	# Move UFO to x = 1180 (heavy_ent at x ~= 960 is now far outside X; waiting_light is centered!)
	var ufo_shifted: Vector2 = Vector2(1180.0, 200.0)
	@warning_ignore("return_value_discarded")
	beam.step(0.016, true, false, ufo_shifted, 0.0, ground_z)
	@warning_ignore("return_value_discarded")
	ctrl.step(1.0 / 60.0, ufo_shifted, beam, false)

	assert_eq(
		heavy_ent.cycle_state,
		TerrainEntityState.CycleState.FREE_FALL,
		"Entity left outside beam in X must immediately release to FREE_FALL"
	)
	assert_eq(
		waiting_light.cycle_state,
		TerrainEntityState.CycleState.ABDUCTING,
		"Freed slot must immediately relay to eligible candidate inside moved beam"
	)
	assert_almost_eq(
		beam.heaviest_abducting_weight_ratio,
		0.10,
		1e-4,
		"Beam weight color must update immediately after dropping heavy entity"
	)

	# Simulate 2 seconds: heavy_ent must fall to ground and NEVER rise above UFO hatch!
	for _s: int in range(120):
		@warning_ignore("return_value_discarded")
		ctrl.step(1.0 / 60.0, ufo_shifted, beam, false)
		assert_gte(
			heavy_ent.position.y,
			beam.hatch_world_origin.y,
			"Dropped entity must never rise above UFO hatch"
		)
	assert_almost_eq(heavy_ent.position.y, ground_z, 1e-3, "Dropped entity must land on ground")

	# 2) Level 5 cone mid-height exit: entity inside ground base (222.75 px) but outside
	# interpolated mid-height cone (~133.4 px) must drop immediately to FREE_FALL.
	var ctrl_l5: AbductionLoopController = _create_controller()
	ctrl_l5.params.max_simultaneous_targets = 9
	var beam_l5: TractorBeamState = TractorBeamState.new()
	beam_l5.apply_scale_factors(1.0, 1.0, 1.0, 5.0625)
	@warning_ignore("return_value_discarded")
	beam_l5.step(0.016, false, false, ufo_start, 0.0, ground_z)
	@warning_ignore("return_value_discarded")
	beam_l5.step(0.1, true, false, ufo_start, 0.0, ground_z)

	var mid_y: float = (beam_l5.hatch_world_origin.y + ground_z) * 0.5
	var cone_ent: TerrainEntityState = TerrainEntityState.new()
	cone_ent.reset(
		&"cone_mid", light_cfg, Vector2(960.0 + 180.0, mid_y), ground_z, 600.0, 1400.0, 1.0
	)
	cone_ent.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	ctrl_l5.register_entity(cone_ent)

	@warning_ignore("return_value_discarded")
	ctrl_l5.step(1.0 / 60.0, ufo_start, beam_l5, false)
	assert_eq(
		cone_ent.cycle_state,
		TerrainEntityState.CycleState.FREE_FALL,
		"Mid-height entity outside interpolated Level 5 cone wall must drop to FREE_FALL"
	)
