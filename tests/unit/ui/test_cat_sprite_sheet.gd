extends GutTest


func test_grid_constants_and_attack_fallback() -> void:
	assert_eq(CatSpriteSheet.ROWS, 3)
	assert_eq(CatSpriteSheet.COLS, 10)
	assert_eq(CatSpriteSheet.FRAME_COUNT, 30)
	assert_eq(CatSpriteSheet.ATTACK_ROW_FALLBACK, CatSpriteSheet.Row.JUMP)


func test_row_for_ground_entity_maps_cycle_states() -> void:
	assert_eq(
		CatSpriteSheet.row_for_ground_entity(TerrainEntityState.CycleState.GROUND_PATROL),
		CatSpriteSheet.Row.WALK
	)
	assert_eq(
		CatSpriteSheet.row_for_ground_entity(TerrainEntityState.CycleState.ABDUCTING),
		CatSpriteSheet.Row.FALL
	)
	assert_eq(
		CatSpriteSheet.row_for_ground_entity(TerrainEntityState.CycleState.FREE_FALL),
		CatSpriteSheet.Row.FALL
	)
	assert_eq(
		CatSpriteSheet.row_for_ground_entity(TerrainEntityState.CycleState.PROCESSED),
		CatSpriteSheet.Row.WALK
	)


func test_row_for_threat_maps_phases() -> void:
	assert_eq(CatSpriteSheet.row_for_threat(ThreatState.Phase.PATROL), CatSpriteSheet.Row.WALK)
	assert_eq(
		CatSpriteSheet.row_for_threat(ThreatState.Phase.TELEGRAPH),
		CatSpriteSheet.Row.WALK,
		"Cat telegraph must keep walking with no visual charge pose"
	)
	assert_eq(CatSpriteSheet.row_for_threat(ThreatState.Phase.ATTACKING), CatSpriteSheet.Row.JUMP)
	assert_eq(CatSpriteSheet.row_for_threat(ThreatState.Phase.COOLDOWN), CatSpriteSheet.Row.WALK)
	assert_eq(
		CatSpriteSheet.row_for_threat(ThreatState.Phase.PASSIVE_PREY), CatSpriteSheet.Row.WALK
	)


func test_frame_index_wraps_and_clamps() -> void:
	assert_eq(CatSpriteSheet.frame_index(0, 0), 0)
	assert_eq(CatSpriteSheet.frame_index(1, 5), 15)
	assert_eq(CatSpriteSheet.frame_index(2, 9), 29)
	assert_eq(CatSpriteSheet.frame_index(-1, 0), 0)
	assert_eq(CatSpriteSheet.frame_index(3, 0), 20)
	assert_eq(CatSpriteSheet.frame_index(0, 99), 9)


func test_frame_rect_derives_from_texture_size() -> void:
	var tex_size: Vector2 = Vector2(1344.0, 756.0)
	var walk_rect: Rect2 = CatSpriteSheet.frame_rect(tex_size, 0, 0)
	assert_almost_eq(walk_rect.position.x, 0.0, 1e-4)
	assert_almost_eq(walk_rect.position.y, 0.0, 1e-4)
	assert_almost_eq(walk_rect.size.x, 134.4, 1e-4)
	assert_almost_eq(walk_rect.size.y, 252.0, 1e-4)

	var jump_rect: Rect2 = CatSpriteSheet.frame_rect(tex_size, 1, 0)
	assert_almost_eq(jump_rect.position.y, 252.0, 1e-4)

	var fall_rect: Rect2 = CatSpriteSheet.frame_rect(tex_size, 2, 9)
	assert_almost_eq(fall_rect.position.x, 9.0 * 134.4, 1e-4)
	assert_almost_eq(fall_rect.position.y, 504.0, 1e-4)


func test_sprite_offset_puts_foot_pivot_on_holder_origin() -> void:
	var tex_size: Vector2 = Vector2(1344.0, 756.0)
	var frame: Rect2 = CatSpriteSheet.frame_rect(tex_size, 0, 0)
	var offset: Vector2 = CatSpriteSheet.sprite_offset(tex_size)
	var pivot: Vector2 = CatSpriteSheet.frame_pivot(tex_size)
	assert_almost_eq(offset.x, -frame.size.x * 0.5, 1e-4)
	assert_almost_eq(offset.y, -frame.size.y * CatSpriteSheet.FOOT_BASELINE_FRACTION, 1e-4)
	assert_almost_eq(offset.x + pivot.x, 0.0, 1e-4)
	assert_almost_eq(offset.y + pivot.y, 0.0, 1e-4)


func test_anchor_stays_at_origin_across_rows_scale_flip_and_pulse() -> void:
	var tex_size: Vector2 = Vector2(1344.0, 756.0)
	var offset: Vector2 = CatSpriteSheet.sprite_offset(tex_size)
	var pivot: Vector2 = CatSpriteSheet.frame_pivot(tex_size)
	var anchor_in_local_space: Vector2 = offset + pivot
	var cfg: SpriteScaleConfig2D = SpriteScaleConfig2D.new(Vector2(0.51, 0.51), 10.0)
	var base_size: Vector2 = CatSpriteSheet.frame_rect(tex_size, 0, 0).size
	for row: int in range(CatSpriteSheet.ROWS):
		var row_size: Vector2 = CatSpriteSheet.frame_rect(tex_size, row, 0).size
		assert_almost_eq(row_size.x, base_size.x, 1e-4)
		assert_almost_eq(row_size.y, base_size.y, 1e-4)
		for facing: float in [-1.0, 1.0]:
			cfg.set_flip_from_facing(facing)
			for pulse: float in [1.0, 1.08]:
				cfg.set_pulse_warming_scale(pulse)
				for tier: int in [1, 2, 4]:
					var composed: Vector2 = cfg.compose_scale(tier)
					var anchored: Vector2 = Vector2(
						anchor_in_local_space.x * composed.x,
						anchor_in_local_space.y * composed.y
					)
					assert_almost_eq(anchored.x, 0.0, 1e-6)
					assert_almost_eq(anchored.y, 0.0, 1e-6)


func test_cat_jump_has_no_red_tint_or_charge_pose_while_preserving_other_tints() -> void:
	var leaper: int = EntitySpeciesConfig.ThreatKind.LEAPER
	var farmer: int = EntitySpeciesConfig.ThreatKind.RANGED_BURST
	assert_eq(CatSpriteSheet.threat_modulate(leaper, ThreatState.Phase.TELEGRAPH), Color.WHITE)
	assert_eq(CatSpriteSheet.threat_modulate(leaper, ThreatState.Phase.ATTACKING), Color.WHITE)
	assert_eq(CatSpriteSheet.threat_modulate(leaper, ThreatState.Phase.PATROL), Color.WHITE)
	assert_eq(CatSpriteSheet.threat_scale(leaper, ThreatState.Phase.TELEGRAPH), Vector2.ONE)
	assert_eq(CatSpriteSheet.threat_scale(leaper, ThreatState.Phase.ATTACKING), Vector2.ONE)

	assert_eq(
		CatSpriteSheet.threat_modulate(leaper, ThreatState.Phase.PASSIVE_PREY),
		CatSpriteSheet.PASSIVE_PREY_MODULATE,
		"Passive prey tint must be preserved"
	)
	assert_eq(
		CatSpriteSheet.threat_modulate(farmer, ThreatState.Phase.TELEGRAPH),
		CatSpriteSheet.FARMER_TELEGRAPH_MODULATE
	)
	assert_eq(
		CatSpriteSheet.threat_modulate(farmer, ThreatState.Phase.ATTACKING),
		CatSpriteSheet.FARMER_ATTACK_MODULATE
	)
	assert_eq(
		CatSpriteSheet.threat_scale(farmer, ThreatState.Phase.TELEGRAPH), Vector2(1.25, 0.72)
	)
	assert_eq(
		CatSpriteSheet.threat_scale(farmer, ThreatState.Phase.ATTACKING), Vector2(0.86, 1.22)
	)


func test_cat_jump_audio_cue_is_preserved() -> void:
	assert_true(CatSpriteSheet.is_cat_jump_audio_kind(EntitySpeciesConfig.ThreatKind.LEAPER))
	assert_false(CatSpriteSheet.is_cat_jump_audio_kind(EntitySpeciesConfig.ThreatKind.RANGED_BURST))
	assert_almost_eq(CatSpriteSheet.CAT_JUMP_AUDIO_PITCH, 1.15, 1e-6)


func test_landing_transition_blends_smoothly_from_jump_or_fall_to_walk() -> void:
	assert_true(
		CatSpriteSheet.is_landing_transition(
			CatSpriteSheet.Row.JUMP, CatSpriteSheet.Row.WALK
		)
	)
	assert_true(
		CatSpriteSheet.is_landing_transition(
			CatSpriteSheet.Row.FALL, CatSpriteSheet.Row.WALK
		)
	)
	assert_false(
		CatSpriteSheet.is_landing_transition(
			CatSpriteSheet.Row.WALK, CatSpriteSheet.Row.WALK
		)
	)
	assert_false(
		CatSpriteSheet.is_landing_transition(
			CatSpriteSheet.Row.WALK, CatSpriteSheet.Row.JUMP
		)
	)
	var start_weight: float = CatSpriteSheet.landing_blend_weight(0.0)
	var quarter_weight: float = CatSpriteSheet.landing_blend_weight(
		CatSpriteSheet.LANDING_BLEND_SEC * 0.25
	)
	var half_weight: float = CatSpriteSheet.landing_blend_weight(
		CatSpriteSheet.LANDING_BLEND_SEC * 0.5
	)
	var end_weight: float = CatSpriteSheet.landing_blend_weight(CatSpriteSheet.LANDING_BLEND_SEC)
	assert_almost_eq(start_weight, 1.0, 1e-6)
	assert_almost_eq(end_weight, 0.0, 1e-6)
	assert_lt(half_weight, quarter_weight, "Landing blend must decay gradually")
	assert_lt(quarter_weight, start_weight)
	assert_gt(quarter_weight, 0.0, "Landing must not switch instantly")
