extends GutTest


func _make_cat_threat(id: StringName = &"cat_1", x_pos: float = 200.0) -> ThreatState:
	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.species_id = &"cat_garden"
	cfg.is_hostile_threat = true
	cfg.threat_kind = EntitySpeciesConfig.ThreatKind.LEAPER
	cfg.reclassify_at_scale = 2
	cfg.attack_damage_percent = 25.0
	cfg.patrol_speed = 60.0
	return ThreatState.from_species_config(id, cfg, Vector2(x_pos, 500.0), 500.0)


func test_pause_freezes_threats_and_projectiles_with_zero_drift() -> void:
	var ctrl: ThreatController = ThreatController.new()
	var cat: ThreatState = _make_cat_threat()
	cat.phase = ThreatState.Phase.TELEGRAPH
	cat.phase_timer = 0.6
	cat.velocity = Vector2(50.0, -120.0)
	ctrl.add_threat(cat)

	var proj: ProjectileState = ProjectileState.new()
	proj.projectile_id = &"pellet_1"
	proj.position = Vector2(200.0, 400.0)
	proj.velocity = Vector2(0.0, -300.0)
	proj.remaining_lifetime = 2.0
	ctrl.add_projectile(proj)

	var events: ThreatFrameEvents = ctrl.step(0.2, Vector2(200.0, 200.0), 24.0, 1, true)
	assert_true(events.is_empty())
	assert_eq(cat.position, Vector2(200.0, 500.0))
	assert_eq(cat.velocity, Vector2(50.0, -120.0))
	assert_almost_eq(cat.phase_timer, 0.6, 0.0001)
	assert_eq(proj.position, Vector2(200.0, 400.0))
	assert_almost_eq(proj.remaining_lifetime, 2.0, 0.0001)


func test_substepped_motion_matches_30fps_and_144fps() -> void:
	var ctrl_30: ThreatController = ThreatController.new()
	var ctrl_144: ThreatController = ThreatController.new()
	var cat_30: ThreatState = _make_cat_threat(&"cat_30", 100.0)
	var cat_144: ThreatState = _make_cat_threat(&"cat_144", 100.0)
	ctrl_30.add_threat(cat_30)
	ctrl_144.add_threat(cat_144)

	var proj_30: ProjectileState = ProjectileState.new()
	proj_30.position = Vector2(100.0, 500.0)
	proj_30.velocity = Vector2(20.0, -240.0)
	proj_30.remaining_lifetime = 2.0
	ctrl_30.add_projectile(proj_30)

	var proj_144: ProjectileState = ProjectileState.new()
	proj_144.position = Vector2(100.0, 500.0)
	proj_144.velocity = Vector2(20.0, -240.0)
	proj_144.remaining_lifetime = 2.0
	ctrl_144.add_projectile(proj_144)

	for _i: int in range(30):
		ctrl_30.step(1.0 / 30.0, Vector2(900.0, 100.0), 24.0, 1, false)
	for _i: int in range(144):
		ctrl_144.step(1.0 / 144.0, Vector2(900.0, 100.0), 24.0, 1, false)

	assert_almost_eq(cat_30.position.x, cat_144.position.x, 0.5)
	assert_almost_eq(proj_30.position.x, proj_144.position.x, 0.5)
	assert_almost_eq(proj_30.position.y, proj_144.position.y, 0.5)


func test_hostile_flag_and_scale_reclassification() -> void:
	var ctrl: ThreatController = ThreatController.new()
	var cat: ThreatState = _make_cat_threat()
	cat.phase = ThreatState.Phase.TELEGRAPH
	cat.phase_timer = 0.5
	ctrl.add_threat(cat)

	ctrl.step(0.05, Vector2(900.0, 100.0), 24.0, 1, false)
	assert_true(cat.is_hostile)
	assert_ne(cat.phase, ThreatState.Phase.PASSIVE_PREY)

	var events: ThreatFrameEvents = ctrl.step(0.05, Vector2(900.0, 100.0), 24.0, 2, false)
	assert_false(cat.is_hostile)
	assert_eq(cat.phase, ThreatState.Phase.PASSIVE_PREY)
	assert_almost_eq(cat.phase_timer, 0.0, 0.0001)
	assert_eq(events.reclassified_passive.size(), 1)
	assert_eq(events.reclassified_passive[0]["threat_id"], &"cat_1")

	var cat2: ThreatState = _make_cat_threat(&"cat_2", 300.0)
	ctrl.add_threat(cat2)
	var direct_reclassified: Array[ThreatState] = ctrl.reclassify_for_scale(2)
	assert_eq(direct_reclassified.size(), 1)
	assert_false(cat2.is_hostile)


func test_clear_all_removes_threats_and_projectiles() -> void:
	var ctrl: ThreatController = ThreatController.new()
	ctrl.add_threat(_make_cat_threat())
	ctrl.add_projectile(ProjectileState.new())
	assert_eq(ctrl.threats.size(), 1)
	assert_eq(ctrl.projectiles.size(), 1)

	ctrl.clear_all()
	assert_eq(ctrl.threats.size(), 0)
	assert_eq(ctrl.projectiles.size(), 0)


func test_cat_patrol_telegraph_leap_cooldown_cycle() -> void:
	var ctrl: ThreatController = ThreatController.new()
	var cat: ThreatState = _make_cat_threat(&"cat_cycle", 200.0)
	ctrl.add_threat(cat)

	var saw_telegraph: bool = false
	var saw_attacking: bool = false
	var saw_cooldown: bool = false
	var ufo_pos: Vector2 = Vector2(200.0, 320.0)

	for _i: int in range(180):
		var events: ThreatFrameEvents = ctrl.step(1.0 / 60.0, ufo_pos, 20.0, 1, false)
		if cat.phase == ThreatState.Phase.TELEGRAPH or not events.telegraph_started.is_empty():
			saw_telegraph = true
		if cat.phase == ThreatState.Phase.ATTACKING:
			saw_attacking = true
		if saw_attacking and cat.phase == ThreatState.Phase.COOLDOWN:
			saw_cooldown = true
			break

	assert_true(saw_telegraph, "Cat must enter TELEGRAPH before leaping")
	assert_true(saw_attacking, "Cat must enter ATTACKING parabolic leap")
	assert_true(saw_cooldown, "Cat must enter COOLDOWN after landing")


func test_hostile_cat_is_immune_to_abduction_at_scale_1() -> void:
	var ctrl: AbductionLoopController = AbductionLoopController.new()
	var beam: TractorBeamState = TractorBeamState.new()
	beam.phase = TractorBeamState.BeamPhase.ACTIVE
	beam.phase_progress = 1.0
	beam.hatch_world_origin = Vector2(200.0, 100.0)
	beam.ground_contact_point = Vector2(200.0, 500.0)
	beam.beam_axis_ground_intersect = Vector2(200.0, 500.0)

	var cat_cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cat_cfg.species_id = &"cat_garden"
	cat_cfg.is_organic = true
	cat_cfg.is_hostile_threat = true
	cat_cfg.threat_kind = EntitySpeciesConfig.ThreatKind.LEAPER
	cat_cfg.reclassify_at_scale = 2
	cat_cfg.weight_ratio = 0.5

	var cat_entity: TerrainEntityState = TerrainEntityState.new()
	cat_entity.reset(&"cat_hostile_1", cat_cfg, Vector2(200.0, 500.0), 500.0)
	ctrl.register_entity(cat_entity)

	for _i: int in range(30):
		ctrl.step(1.0 / 60.0, beam.hatch_world_origin, beam, false)

	assert_eq(
		cat_entity.cycle_state,
		TerrainEntityState.CycleState.GROUND_PATROL,
		"Hostile Cat must be immune to tractor beam abduction at Scale 1"
	)
	assert_almost_eq(cat_entity.position.y, 500.0, 0.01)


func test_mid_incursion_scale2_interrupts_mid_leap_cat_harmlessly() -> void:
	var ctrl: ThreatController = ThreatController.new()
	var cat: ThreatState = _make_cat_threat(&"cat_midleap", 200.0)
	cat.phase = ThreatState.Phase.ATTACKING
	cat.position = Vector2(200.0, 360.0)
	cat.velocity = Vector2(0.0, -180.0)
	ctrl.add_threat(cat)

	var events: ThreatFrameEvents = ctrl.step(1.0 / 60.0, Vector2(200.0, 355.0), 30.0, 2, false)
	assert_false(cat.is_hostile)
	assert_eq(cat.phase, ThreatState.Phase.PASSIVE_PREY)
	assert_eq(events.reclassified_passive.size(), 1)
	assert_true(events.ufo_hits.is_empty(), "Reclassified mid-leap Cat must deal zero damage")

	for _i: int in range(120):
		var fall_events: ThreatFrameEvents = ctrl.step(
			1.0 / 60.0, Vector2(200.0, 355.0), 30.0, 2, false
		)
		assert_true(fall_events.ufo_hits.is_empty())

	assert_almost_eq(cat.position.y, cat.ground_y, 0.01)


func _make_farmer_threat(id: StringName = &"farmer_1", x_pos: float = 200.0) -> ThreatState:
	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.species_id = &"farmer_shotgun"
	cfg.is_hostile_threat = true
	cfg.threat_kind = EntitySpeciesConfig.ThreatKind.RANGED_BURST
	cfg.reclassify_at_scale = 3
	cfg.attack_damage_percent = 15.0
	cfg.patrol_speed = 48.0
	return ThreatState.from_species_config(id, cfg, Vector2(x_pos, 500.0), 500.0)


func test_incursion_session_threat_events_and_scale_reclassification_hook() -> void:
	var session: IncursionSession = IncursionSession.create_zone_1()
	var cat: ThreatState = _make_cat_threat(&"cat_session", 200.0)
	session.threat_controller.add_threat(cat)
	var events: ThreatFrameEvents = session.get_last_threat_events()
	assert_not_null(events)
	var reclassified: Array[ThreatState] = session.on_scale_level_changed(2)
	assert_eq(reclassified.size(), 1)
	assert_false(cat.is_hostile)


func test_farmer_patrol_telegraph_firing_cooldown_and_upward_pellet_burst() -> void:
	var ctrl: ThreatController = ThreatController.new()
	var farmer: ThreatState = _make_farmer_threat(&"farmer_cycle", 200.0)
	ctrl.add_threat(farmer)

	var saw_telegraph: bool = false
	var saw_burst: bool = false
	var saw_cooldown: bool = false
	var ufo_pos: Vector2 = Vector2(200.0, 260.0)

	for _i: int in range(180):
		var events: ThreatFrameEvents = ctrl.step(1.0 / 60.0, ufo_pos, 20.0, 2, false)
		if farmer.phase == ThreatState.Phase.TELEGRAPH or not events.telegraph_started.is_empty():
			saw_telegraph = true
		if not events.projectiles_spawned.is_empty() or ctrl.projectiles.size() >= 3:
			saw_burst = true
			for proj: ProjectileState in ctrl.projectiles:
				assert_lt(proj.velocity.y, 0.0, "Shotgun pellets must travel upward")
				assert_almost_eq(proj.damage_percent, 15.0, 0.001)
		if saw_burst and farmer.phase == ThreatState.Phase.COOLDOWN:
			saw_cooldown = true
			break

	assert_true(saw_telegraph, "Farmer must enter AIM_TELEGRAPH before firing")
	assert_true(saw_burst, "Farmer must fire an upward multi-pellet burst")
	assert_true(saw_cooldown, "Farmer must enter RELOAD_COOLDOWN after firing")


func test_hostile_farmer_is_immune_to_abduction_below_scale_3() -> void:
	var ctrl: AbductionLoopController = AbductionLoopController.new()
	var beam: TractorBeamState = TractorBeamState.new()
	beam.phase = TractorBeamState.BeamPhase.ACTIVE
	beam.phase_progress = 1.0
	beam.hatch_world_origin = Vector2(200.0, 100.0)
	beam.ground_contact_point = Vector2(200.0, 500.0)
	beam.beam_axis_ground_intersect = Vector2(200.0, 500.0)

	var farmer_cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	farmer_cfg.species_id = &"farmer_shotgun"
	farmer_cfg.is_organic = true
	farmer_cfg.is_hostile_threat = true
	farmer_cfg.threat_kind = EntitySpeciesConfig.ThreatKind.RANGED_BURST
	farmer_cfg.reclassify_at_scale = 3
	farmer_cfg.weight_ratio = 0.8

	var farmer_entity: TerrainEntityState = TerrainEntityState.new()
	farmer_entity.reset(&"farmer_hostile_1", farmer_cfg, Vector2(200.0, 500.0), 500.0)
	ctrl.register_entity(farmer_entity)

	for _i: int in range(30):
		ctrl.step(1.0 / 60.0, beam.hatch_world_origin, beam, false)

	assert_eq(
		farmer_entity.cycle_state,
		TerrainEntityState.CycleState.GROUND_PATROL,
		"Hostile Farmer must be immune to tractor beam abduction below Scale 3"
	)
	assert_almost_eq(farmer_entity.position.y, 500.0, 0.01)


func test_farmer_reclassifies_to_passive_prey_at_scale_3() -> void:
	var ctrl: ThreatController = ThreatController.new()
	var farmer: ThreatState = _make_farmer_threat(&"farmer_reclass", 200.0)
	farmer.phase = ThreatState.Phase.TELEGRAPH
	farmer.phase_timer = 0.5
	ctrl.add_threat(farmer)

	ctrl.step(0.05, Vector2(900.0, 100.0), 24.0, 2, false)
	assert_true(farmer.is_hostile)
	assert_ne(farmer.phase, ThreatState.Phase.PASSIVE_PREY)

	var events: ThreatFrameEvents = ctrl.step(0.05, Vector2(900.0, 100.0), 24.0, 3, false)
	assert_false(farmer.is_hostile)
	assert_eq(farmer.phase, ThreatState.Phase.PASSIVE_PREY)
	assert_almost_eq(farmer.phase_timer, 0.0, 0.0001)
	assert_eq(events.reclassified_passive.size(), 1)
	assert_eq(events.reclassified_passive[0]["threat_id"], &"farmer_reclass")
