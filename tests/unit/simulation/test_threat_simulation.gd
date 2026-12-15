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
