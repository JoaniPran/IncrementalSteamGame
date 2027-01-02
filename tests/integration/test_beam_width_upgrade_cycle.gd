extends GutTest

const GameSessionScript = preload("res://src/services/game_session.gd")
const IncursionZone1Scene: PackedScene = preload("res://src/ui/incursion/IncursionZone1.tscn")
const MothershipScene: PackedScene = preload("res://src/ui/mothership/Mothership.tscn")

var _harness: CycleHarness = null
var _session: GameSessionScript = null


func before_each() -> void:
	_harness = CycleHarness.new()
	_session = _harness.attach(self)


func after_each() -> void:
	_harness.cleanup()
	_harness = null
	_session = null


func _make_entity(
	ent_id: StringName,
	x_pos: float,
	weight_ratio: float,
	kind: EntitySpeciesConfig.EntityKind,
	is_hostile: bool = false
) -> TerrainEntityState:
	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.species_id = ent_id
	cfg.kind = kind
	cfg.is_organic = kind == EntitySpeciesConfig.EntityKind.ORGANIC
	cfg.is_hostile_threat = is_hostile
	cfg.weight_ratio = weight_ratio
	cfg.base_biomass = BigNumber.from_non_negative(5.0)
	cfg.scrap_base = BigNumber.from_non_negative(10.0)
	cfg.visual_size = Vector2(20.0, 20.0)
	var ent: TerrainEntityState = TerrainEntityState.new()
	ent.reset(ent_id, cfg, Vector2(x_pos, 820.0), 820.0, x_pos - 50.0, x_pos + 50.0, 1.0)
	return ent


func _fund_scrap_via_liquidation(amount: float) -> void:
	var scrap_val: BigNumber = BigNumber.from_non_negative(amount)
	assert_true(_session.complete_incursion(BigNumber.zero(), scrap_val, scrap_val, false))


static func _polygon_bottom_span_x(verts: PackedVector2Array) -> float:
	if verts.size() < 4:
		return 0.0
	var min_x: float = INF
	var max_x: float = -INF
	for i: int in range(2, verts.size()):
		min_x = minf(min_x, verts[i].x)
		max_x = maxf(max_x, verts[i].x)
	return maxf(0.0, max_x - min_x)


func test_us512_purchase_atomic_save_prestige_and_scale_propagation() -> void:
	assert_true(_session.start_new_game(false))
	# Level 1 starts as vertical tube (88 px)
	assert_almost_eq(_session.get_effective_beam_width(), 88.0, 1e-4)

	_fund_scrap_via_liquidation(2500.0)
	var base_scale_top: float = (
		TractorBeamState.DEFAULT_TOP_WIDTH * _session.get_active_scale_factors().ufo_visual_scale
	)

	# Buy all 4 upgrades (Levels 2, 3, 4, 5)
	for expected_lvl: int in range(1, 5):
		assert_true(_session.purchase_upgrade(&"beam_width"))
		assert_eq(_session.get_game_state().get_upgrade_level(&"beam_width"), expected_lvl)
		assert_true(
			_session.get_game_state().irreversible_scrap_floor.eq(
				BigNumber.from_non_negative(2500.0)
			),
			"Irreversible scrap floor must be preserved across purchases"
		)

	# 5th purchase rejected at MAX (Level 5)
	assert_false(_session.purchase_upgrade(&"beam_width"))
	assert_eq(_session.get_game_state().get_upgrade_level(&"beam_width"), 4)
	assert_almost_eq(_session.get_effective_beam_width(), base_scale_top * 5.0625, 1e-3)

	# Start incursion at Level 5 -> beam_state matches 1:1
	assert_true(_session.start_incursion())
	var incursion: IncursionSession = _session.get_active_incursion()
	assert_almost_eq(incursion.beam_state.top_width, base_scale_top, 1e-3)
	assert_almost_eq(incursion.beam_state.effective_width, base_scale_top * 5.0625, 1e-3)

	# Prestige resets beam_width back to Level 1 vertical tube (Scale 1 = 88 px)
	assert_true(_session.perform_prestige(BigNumber.from_non_negative(3.0)))
	assert_eq(_session.get_game_state().get_upgrade_level(&"beam_width"), 0)
	assert_almost_eq(_session.get_effective_beam_width(), 88.0, 1e-4)


func test_us512_parity_multi_capture_individual_weight_color_and_pause_vs_end() -> void:
	assert_true(_session.start_new_game(false))
	_fund_scrap_via_liquidation(2500.0)
	for _i: int in range(4):
		assert_true(_session.purchase_upgrade(&"beam_width"))
	assert_true(_session.start_incursion())

	var incursion: IncursionSession = _session.get_active_incursion()
	var beam: TractorBeamState = incursion.beam_state
	var ufo_pos: Vector2 = incursion.flight_state.position

	# Activate beam
	@warning_ignore("return_value_discarded")
	incursion.step_frame(0.016, ufo_pos, Vector2.ZERO, false)
	@warning_ignore("return_value_discarded")
	incursion.step_frame(0.1, ufo_pos, Vector2.ZERO, true)
	assert_true(incursion.tractor_beam_active)

	# Visual trapezoid bottom edge == BeamGroundRing horizontal span == beam.effective_width (1:1)
	var verts: PackedVector2Array = beam.get_beam_trapezoid_vertices()
	assert_eq(verts.size(), 4)
	var bottom_span: float = (verts[2] - verts[3]).length()
	assert_almost_eq(bottom_span, beam.effective_width, 1e-3)
	var zone_node: Node2D = IncursionZone1Scene.instantiate() as Node2D
	var ring: Polygon2D = zone_node.get_node("%BeamGroundRing") as Polygon2D
	var min_x: float = INF
	var max_x: float = -INF
	for p: Vector2 in ring.polygon:
		min_x = minf(min_x, p.x)
		max_x = maxf(max_x, p.x)
	assert_almost_eq(
		(max_x - min_x) * beam.effective_width,
		beam.effective_width,
		1e-3,
		"BeamGroundRing unscaled span must be 1.0 for exact 1:1 visual/functional parity"
	)
	zone_node.free()

	# Register light organic, heavy organic, scrap, passive prey, and hostile threat within cone
	var light_org: TerrainEntityState = _make_entity(
		&"ant_light", ufo_pos.x - 60.0, 0.05, EntitySpeciesConfig.EntityKind.ORGANIC
	)
	var heavy_org: TerrainEntityState = _make_entity(
		&"beetle_heavy", ufo_pos.x + 60.0, 0.85, EntitySpeciesConfig.EntityKind.ORGANIC
	)
	var scrap_ent: TerrainEntityState = _make_entity(
		&"scrap_bolt", ufo_pos.x - 20.0, 0.30, EntitySpeciesConfig.EntityKind.INORGANIC
	)
	var hostile_ent: TerrainEntityState = _make_entity(
		&"cat_hostile", ufo_pos.x + 10.0, 0.50, EntitySpeciesConfig.EntityKind.ORGANIC, true
	)
	for ent: TerrainEntityState in [light_org, heavy_org, scrap_ent, hostile_ent]:
		incursion.abduction_controller.register_entity(ent)

	for _step: int in range(15):
		@warning_ignore("return_value_discarded")
		incursion.step_frame(1.0 / 60.0, ufo_pos, Vector2.ZERO, true)

	assert_eq(light_org.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_eq(heavy_org.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_eq(scrap_ent.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_eq(
		hostile_ent.cycle_state,
		TerrainEntityState.CycleState.GROUND_PATROL,
		"Active hostile threats must never be abducted"
	)
	assert_lt(
		light_org.position.y,
		heavy_org.position.y,
		"Heavy entity must not slow down light entity (independent per-entity lift penalty)"
	)
	assert_almost_eq(
		beam.heaviest_abducting_weight_ratio,
		0.85,
		1e-4,
		"Beam color state must track heaviest trapped entity"
	)
	var expected_heavy_eff: float = maxf(
		SuctionPenalty.lift_speed_multiplier(
			0.85, incursion.abduction_controller.params.max_weight_capacity
		),
		TractorBeamState.RADIAL_EDGE_FLOOR
	)
	assert_almost_eq(beam.heaviest_weight_efficiency, expected_heavy_eff, 1e-4)

	# Pause: cone and ABDUCTING entities stay frozen in place without cancelling captures
	var light_y_before_pause: float = light_org.position.y
	@warning_ignore("return_value_discarded")
	incursion.set_paused(true)
	@warning_ignore("return_value_discarded")
	incursion.step_frame(0.1, ufo_pos, Vector2.ZERO, false)
	assert_true(incursion.tractor_beam_active, "Pause must keep beam frozen active")
	assert_eq(light_org.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_almost_eq(light_org.position.y, light_y_before_pause, 1e-6)

	# Resume -> finish (Orbital Withdrawal) immediately deactivates beam
	@warning_ignore("return_value_discarded")
	incursion.set_paused(false)
	incursion.finish(IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA)
	assert_false(incursion.tractor_beam_active, "Retreat must deactivate beam immediately")
	assert_eq(beam.phase, TractorBeamState.BeamPhase.OFF)


func test_us512_real_scene_incursion_zone_1_widens_visual_cone_ring_and_capture() -> void:
	var tmp_dir: String = "user://gut_us512_real_scene_%d" % Time.get_ticks_usec()
	var settings_path: String = tmp_dir.path_join("settings.cfg")
	GameSession.configure_dependencies(
		SettingsStore.new(settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)

	var zone: Node2D = IncursionZone1Scene.instantiate() as Node2D
	add_child(zone)
	zone.set_process(false)
	var beam_poly: Polygon2D = zone.get_node("%TractorBeam") as Polygon2D
	var ring_poly: Polygon2D = zone.get_node("%BeamGroundRing") as Polygon2D
	var beam_mat: ShaderMaterial = beam_poly.material as ShaderMaterial
	var ring_mat: ShaderMaterial = ring_poly.material as ShaderMaterial
	assert_gte(ring_poly.polygon.size(), 32, "Ground ring ellipse must be smooth (>= 32 verts)")
	assert_not_null(beam_mat, "TractorBeam must use volumetric ShaderMaterial")
	assert_not_null(ring_mat, "BeamGroundRing must use projected light ShaderMaterial")

	# Level 1 (Scale 1): vertical tube 88 px == top_width == bottom_width == ring.scale.x
	assert_true(GameSession.start_new_game(true))
	var inc_l1: IncursionSession = GameSession.get_active_incursion()
	@warning_ignore("return_value_discarded")
	inc_l1.step_frame(0.016, inc_l1.flight_state.position, Vector2.ZERO, false)
	@warning_ignore("return_value_discarded")
	inc_l1.step_frame(0.1, inc_l1.flight_state.position, Vector2.ZERO, true)
	zone.call("_sync_from_session", 0.016)
	var verts_l1: PackedVector2Array = beam_poly.polygon
	assert_gt(verts_l1.size(), 4, "Beam polygon must have curved front arc bottom")
	var top_l1: float = (verts_l1[1] - verts_l1[0]).length()
	var bot_l1: float = _polygon_bottom_span_x(verts_l1)
	assert_almost_eq(top_l1, 88.0, 1e-3, "Level 1 visual top width must be 88 px")
	assert_almost_eq(bot_l1, 88.0, 1e-3, "Level 1 visual bottom width must equal top (tube)")
	assert_almost_eq(ring_poly.scale.x, 88.0, 1e-3, "Level 1 BeamGroundRing X must match 88 px")
	assert_almost_eq(ring_poly.scale.y, 72.0, 1e-3, "Level 1 BeamGroundRing Y must match 72 px")
	var raw_anim_before: Variant = beam_mat.get_shader_parameter(&"beam_anim_time")
	@warning_ignore("return_value_discarded")
	inc_l1.set_paused(true)
	zone.call("_sync_from_session", 0.25)
	var raw_anim_after: Variant = beam_mat.get_shader_parameter(&"beam_anim_time")
	assert_true(raw_anim_before is float and raw_anim_after is float)
	if raw_anim_before is float and raw_anim_after is float:
		var anim_before_f: float = raw_anim_before
		var anim_after_f: float = raw_anim_after
		assert_almost_eq(
			anim_after_f, anim_before_f, 1e-6, "Shader beam_anim_time must freeze during Pause"
		)
	@warning_ignore("return_value_discarded")
	inc_l1.set_paused(false)

	# Level 2 (Scale 1, 1 purchase -> 1.50x = 132 px): top stays 88 px, bottom & ring = 132 px
	var scrap_200: BigNumber = BigNumber.from_non_negative(200.0)
	assert_true(GameSession.complete_incursion(BigNumber.zero(), scrap_200, scrap_200, false))
	assert_true(GameSession.purchase_upgrade(&"beam_width"))
	assert_true(GameSession.start_incursion())
	var inc_l2: IncursionSession = GameSession.get_active_incursion()
	@warning_ignore("return_value_discarded")
	inc_l2.step_frame(0.016, inc_l2.flight_state.position, Vector2.ZERO, false)
	@warning_ignore("return_value_discarded")
	inc_l2.step_frame(0.1, inc_l2.flight_state.position, Vector2.ZERO, true)
	zone.call("_sync_from_session", 0.016)
	var verts_l2: PackedVector2Array = beam_poly.polygon
	var top_l2: float = (verts_l2[1] - verts_l2[0]).length()
	var bot_l2: float = _polygon_bottom_span_x(verts_l2)
	assert_almost_eq(top_l2, 88.0, 1e-3, "Level 2 visual top width must stay anchored at 88 px")
	assert_almost_eq(bot_l2, 132.0, 1e-3, "Level 2 visual bottom width must grow to 1.50x (132 px)")
	assert_almost_eq(ring_poly.scale.x, 132.0, 1e-3, "Level 2 BeamGroundRing X must match 132 px")
	assert_almost_eq(ring_poly.scale.y, 108.0, 1e-3, "Level 2 BeamGroundRing Y must match 108 px")
	assert_almost_eq(inc_l2.beam_state.effective_width, 132.0, 1e-3)
	assert_almost_eq(inc_l2.beam_state.effective_depth, 108.0, 1e-3)

	# Level 5 (4 purchases -> 5.0625x): top stays anchored to hatch, bottom & ring grow by 5.0625x
	var scrap_2500: BigNumber = BigNumber.from_non_negative(2500.0)
	assert_true(GameSession.complete_incursion(BigNumber.zero(), scrap_2500, scrap_2500, false))
	for _i: int in range(3):
		assert_true(GameSession.purchase_upgrade(&"beam_width"))
	assert_true(GameSession.start_incursion())
	var inc_l5: IncursionSession = GameSession.get_active_incursion()
	var expected_top_l5: float = (
		TractorBeamState.DEFAULT_TOP_WIDTH * GameSession.get_active_scale_factors().ufo_visual_scale
	)
	var expected_bot_l5: float = expected_top_l5 * 5.0625
	var expected_depth_l5: float = minf(
		(
			TractorBeamState.DEFAULT_TOP_DEPTH
			* GameSession.get_active_scale_factors().ufo_visual_scale
			* 5.0625
		),
		400.0
	)
	@warning_ignore("return_value_discarded")
	inc_l5.step_frame(0.016, inc_l5.flight_state.position, Vector2.ZERO, false)
	@warning_ignore("return_value_discarded")
	inc_l5.step_frame(0.1, inc_l5.flight_state.position, Vector2.ZERO, true)
	zone.call("_sync_from_session", 0.016)
	var verts_l5: PackedVector2Array = beam_poly.polygon
	var top_l5: float = (verts_l5[1] - verts_l5[0]).length()
	var bot_l5: float = _polygon_bottom_span_x(verts_l5)
	assert_almost_eq(top_l5, expected_top_l5, 1e-3)
	assert_almost_eq(bot_l5, expected_bot_l5, 1e-2)
	assert_almost_eq(ring_poly.scale.x, expected_bot_l5, 1e-2)
	assert_almost_eq(ring_poly.scale.y, expected_depth_l5, 1e-2)
	assert_almost_eq(inc_l5.beam_state.effective_width, expected_bot_l5, 1e-2)
	assert_almost_eq(inc_l5.beam_state.effective_depth, expected_depth_l5, 1e-2)
	var raw_fade_l5: Variant = beam_mat.get_shader_parameter(&"cone_edge_fade_end_t")
	assert_true(raw_fade_l5 is float)
	if raw_fade_l5 is float:
		var fade_l5: float = raw_fade_l5
		assert_gte(fade_l5, 0.55, "Level 5 cone lateral edge must fade to 0 well above ground")

	# Retreat / beam off must hide beam & ground ring and zero shader intensity immediately
	inc_l5.finish(IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA)
	zone.call("_sync_from_session", 0.016)
	assert_false(beam_poly.visible)
	assert_false(ring_poly.visible)
	var raw_int: Variant = beam_mat.get_shader_parameter(&"intensity")
	if raw_int is float:
		var int_val: float = raw_int
		assert_almost_eq(int_val, 0.0, 1e-6)

	var cap_l1: int = MothershipUpgradeEffects.beam_max_simultaneous_targets(0)
	var cap_l2: int = MothershipUpgradeEffects.beam_max_simultaneous_targets(1)
	var cap_l5: int = MothershipUpgradeEffects.beam_max_simultaneous_targets(4)
	assert_eq(inc_l1.abduction_controller.params.max_simultaneous_targets, cap_l1)
	assert_eq(inc_l2.abduction_controller.params.max_simultaneous_targets, cap_l2)
	assert_eq(inc_l5.abduction_controller.params.max_simultaneous_targets, cap_l5)

	# Verify Mothership upgrade card displays simultaneous target cap progression and MAX
	var mothership: Control = MothershipScene.instantiate() as Control
	add_child(mothership)
	var state_l1: GameState = GameState.create_new_game(0)
	mothership.call("_rebuild_upgrade_cards", state_l1)
	var expected_l1_text: String = "Presas simultáneas: %d → %d" % [cap_l1, cap_l2]
	var found_l1_cap: bool = false
	for card: Node in mothership.get_node("%UpgradesContainer").get_children():
		for child: Node in card.find_children("*", "Label", true, false):
			var lbl: Label = child as Label
			if lbl != null and lbl.text.contains(expected_l1_text):
				found_l1_cap = true
	assert_true(found_l1_cap, "Mothership Level 1 card must display '%s'" % expected_l1_text)

	state_l1.upgrade_levels[&"beam_width"] = 4
	mothership.call("_rebuild_upgrade_cards", state_l1)
	var expected_max_text: String = "Presas simultáneas: %d (MAX)" % cap_l5
	var found_max_cap: bool = false
	for card: Node in mothership.get_node("%UpgradesContainer").get_children():
		for child: Node in card.find_children("*", "Label", true, false):
			var lbl: Label = child as Label
			if lbl != null and lbl.text.contains(expected_max_text):
				found_max_cap = true
	assert_true(found_max_cap, "Mothership MAX card must display '%s'" % expected_max_text)

	remove_child(mothership)
	mothership.free()
	remove_child(zone)
	zone.free()


func test_real_scene_lateral_x_displacement_drops_abducting_entity_and_prevents_infinite_rise(
) -> void:
	var tmp_dir: String = "user://gut_us512_lat_drop_%d" % Time.get_ticks_usec()
	var settings_path: String = tmp_dir.path_join("settings.cfg")
	GameSession.configure_dependencies(
		SettingsStore.new(settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	assert_true(GameSession.start_new_game(true))
	var inc: IncursionSession = GameSession.get_active_incursion()
	var zone: Node2D = IncursionZone1Scene.instantiate() as Node2D
	add_child(zone)
	zone.set_process(false)

	# Sync once so belt-scroller hover altitude & ground_contact_point.y are settled
	@warning_ignore("return_value_discarded")
	inc.step_frame(0.016, inc.flight_state.position, Vector2.ZERO, false)
	zone.call("_sync_from_session", 0.016)
	var ufo_start: Vector2 = inc.flight_state.position
	var ground_z: float = inc.beam_state.ground_contact_point.y
	var prey: TerrainEntityState = _make_entity(
		&"lat_drop_prey", ufo_start.x, 0.25, EntitySpeciesConfig.EntityKind.ORGANIC
	)
	prey.ground_y = ground_z
	prey.position = Vector2(ufo_start.x, ground_z)
	inc.abduction_controller.register_entity(prey)

	# Activate beam and lift prey partway
	for _i: int in range(12):
		@warning_ignore("return_value_discarded")
		inc.step_frame(1.0 / 60.0, ufo_start, Vector2.ZERO, true)
		zone.call("_sync_from_session", 1.0 / 60.0)

	assert_eq(prey.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_lt(prey.position.y, ground_z)

	# Move UFO far to the right in X while keeping beam held
	var ufo_right: Vector2 = Vector2(ufo_start.x + 350.0, ufo_start.y)
	inc.flight_state.position = ufo_right
	for _f: int in range(90):
		@warning_ignore("return_value_discarded")
		inc.step_frame(1.0 / 60.0, ufo_right, Vector2.ZERO, true)
		zone.call("_sync_from_session", 1.0 / 60.0)
		assert_gte(
			prey.position.y,
			inc.beam_state.hatch_world_origin.y,
			"Entity must never rise above UFO hatch after lateral X displacement"
		)

	assert_ne(prey.cycle_state, TerrainEntityState.CycleState.ABDUCTING)
	assert_almost_eq(prey.position.y, ground_z, 1e-2, "Dropped entity must return to ground")

	remove_child(zone)
	zone.free()
