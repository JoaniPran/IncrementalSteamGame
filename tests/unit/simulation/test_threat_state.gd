extends GutTest


func test_threat_state_defaults_and_sanitize() -> void:
	var state: ThreatState = ThreatState.new()
	assert_eq(state.threat_kind, ThreatState.ThreatKind.LEAPER)
	assert_eq(state.phase, ThreatState.Phase.PATROL)
	assert_true(state.is_hostile)
	assert_eq(state.reclassify_at_scale, 2)
	assert_almost_eq(state.attack_damage_percent, 25.0, 0.001)

	state.threat_id = &""
	state.phase_timer = -5.0
	state.reclassify_at_scale = -1
	state.attack_damage_percent = 150.0
	state.sanitize()
	assert_eq(state.threat_id, ThreatState.DEFAULT_THREAT_ID)
	assert_almost_eq(state.phase_timer, 0.0, 0.001)
	assert_eq(state.reclassify_at_scale, 0)
	assert_almost_eq(state.attack_damage_percent, 100.0, 0.001)


func test_threat_state_passive_phase_clears_hostility() -> void:
	var state: ThreatState = ThreatState.new()
	state.phase = ThreatState.Phase.ATTACKING
	state.phase_timer = 1.5
	state.velocity = Vector2(120.0, -300.0)
	state.reclassify_to_passive()
	assert_eq(state.phase, ThreatState.Phase.PASSIVE_PREY)
	assert_false(state.is_hostile)
	assert_almost_eq(state.phase_timer, 0.0, 0.001)


func test_threat_state_from_species_config() -> void:
	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.species_id = &"farmer_shotgun"
	cfg.is_hostile_threat = true
	cfg.threat_kind = EntitySpeciesConfig.ThreatKind.RANGED_BURST
	cfg.reclassify_at_scale = 3
	cfg.attack_damage_percent = 15.0

	var state: ThreatState = ThreatState.from_species_config(
		&"farmer_1", cfg, Vector2(300.0, 500.0), 500.0
	)
	assert_eq(state.threat_id, &"farmer_1")
	assert_eq(state.species_config, cfg)
	assert_eq(state.threat_kind, ThreatState.ThreatKind.RANGED_BURST)
	assert_eq(state.phase, ThreatState.Phase.PATROL)
	assert_true(state.is_hostile)
	assert_eq(state.reclassify_at_scale, 3)
	assert_almost_eq(state.attack_damage_percent, 15.0, 0.001)
	assert_eq(state.position, Vector2(300.0, 500.0))
	assert_almost_eq(state.ground_y, 500.0, 0.001)
