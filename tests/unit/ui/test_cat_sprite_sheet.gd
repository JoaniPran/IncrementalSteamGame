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
	assert_eq(
		CatSpriteSheet.row_for_ground_entity(TerrainEntityState.CycleState.PURGED),
		CatSpriteSheet.Row.WALK
	)


func test_row_for_threat_maps_phases() -> void:
	assert_eq(CatSpriteSheet.row_for_threat(ThreatState.Phase.PATROL), CatSpriteSheet.Row.WALK)
	assert_eq(
		CatSpriteSheet.row_for_threat(ThreatState.Phase.TELEGRAPH),
		CatSpriteSheet.ATTACK_ROW_FALLBACK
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
