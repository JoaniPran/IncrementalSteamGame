extends GutTest


func test_out_of_incursion_snapshot_uses_defaults_and_canonical_bignumber_formatting() -> void:
	var state: GameState = GameState.create_new_game(1000)
	state.biomass = BigNumber.from_non_negative(1250.0)
	state.scrap = BigNumber.from_non_negative(5400.0)
	state.mutant_chromosomes = BigNumber.from_non_negative(42.0)
	state.irreversible_scrap_floor = BigNumber.from_non_negative(300.0)
	state.scale_level = 3

	var snapshot: DebugTelemetrySnapshot = DebugTelemetrySnapshot.from_session_state(
		60.0, state, null
	)

	assert_almost_eq(snapshot.fps, 60.0, 0.001)
	assert_false(snapshot.has_active_incursion)
	assert_eq(snapshot.active_entities_count, 0)
	assert_eq(snapshot.scale_level, 3)
	assert_almost_eq(snapshot.framing_scale, 1.0, 0.001)
	assert_almost_eq(snapshot.antimatter_remaining_seconds, 0.0, 0.001)
	assert_almost_eq(snapshot.antimatter_max_seconds, 0.0, 0.001)
	assert_eq(snapshot.biomass_display, state.biomass.format_display())
	assert_eq(snapshot.scrap_display, state.scrap.format_display())
	assert_eq(snapshot.chromosomes_display, state.mutant_chromosomes.format_display())
	assert_eq(
		snapshot.irreversible_scrap_floor_display, state.irreversible_scrap_floor.format_display()
	)
	assert_eq(snapshot.ufo_position, Vector2.ZERO)
	assert_eq(snapshot.ufo_velocity, Vector2.ZERO)
	assert_false(snapshot.tractor_beam_active)


func test_in_incursion_snapshot_captures_live_kinematics_antimatter_and_entities() -> void:
	var state: GameState = GameState.create_new_game(2000)
	state.biomass = BigNumber.try_parse(2.5, 6)
	state.scrap = BigNumber.try_parse(1.75, 4)
	state.mutant_chromosomes = BigNumber.from_non_negative(15.0)
	state.irreversible_scrap_floor = BigNumber.from_non_negative(500.0)
	state.scale_level = 2

	var incursion: IncursionSession = IncursionSession.new(IncursionSession.ZONE_1_ID, 1.35, 45.0)
	var drained: bool = incursion.antimatter.apply_drain(12.5)
	assert_false(drained)
	incursion.flight_state.position = Vector2(140.0, -85.0)
	incursion.flight_state.velocity = Vector2(22.5, -11.0)
	incursion.tractor_beam_active = true

	var expected_entities: int = (
		incursion.abduction_controller.entities.size()
		if incursion.abduction_controller != null
		else 0
	)

	var snapshot: DebugTelemetrySnapshot = DebugTelemetrySnapshot.from_session_state(
		59.5, state, incursion
	)

	assert_almost_eq(snapshot.fps, 59.5, 0.001)
	assert_true(snapshot.has_active_incursion)
	assert_eq(snapshot.active_entities_count, expected_entities)
	assert_eq(snapshot.scale_level, 2)
	assert_almost_eq(snapshot.framing_scale, 1.35, 0.001)
	assert_almost_eq(snapshot.antimatter_remaining_seconds, 32.5, 0.01)
	assert_almost_eq(snapshot.antimatter_max_seconds, 45.0, 0.01)
	assert_eq(snapshot.biomass_display, state.biomass.format_display())
	assert_eq(snapshot.scrap_display, state.scrap.format_display())
	assert_eq(snapshot.chromosomes_display, state.mutant_chromosomes.format_display())
	assert_eq(
		snapshot.irreversible_scrap_floor_display, state.irreversible_scrap_floor.format_display()
	)
	assert_eq(snapshot.ufo_position, Vector2(140.0, -85.0))
	assert_eq(snapshot.ufo_velocity, Vector2(22.5, -11.0))
	assert_true(snapshot.tractor_beam_active)


func test_finished_incursion_is_reported_as_inactive_with_zeroed_incursion_fields() -> void:
	var state: GameState = GameState.create_new_game(3000)
	var incursion: IncursionSession = IncursionSession.new(IncursionSession.ZONE_1_ID, 1.5, 30.0)
	incursion.flight_state.position = Vector2(50.0, 50.0)
	incursion.flight_state.velocity = Vector2(10.0, 10.0)
	incursion.tractor_beam_active = true
	incursion.is_finished = true

	var snapshot: DebugTelemetrySnapshot = DebugTelemetrySnapshot.from_session_state(
		60.0, state, incursion
	)

	assert_false(snapshot.has_active_incursion)
	assert_eq(snapshot.active_entities_count, 0)
	assert_almost_eq(snapshot.framing_scale, 1.0, 0.001)
	assert_almost_eq(snapshot.antimatter_remaining_seconds, 0.0, 0.001)
	assert_almost_eq(snapshot.antimatter_max_seconds, 0.0, 0.001)
	assert_eq(snapshot.ufo_position, Vector2.ZERO)
	assert_eq(snapshot.ufo_velocity, Vector2.ZERO)
	assert_false(snapshot.tractor_beam_active)


func test_negative_nan_and_inf_fps_are_sanitized_to_zero() -> void:
	var state: GameState = GameState.create_new_game(4000)

	var neg_snapshot: DebugTelemetrySnapshot = DebugTelemetrySnapshot.from_session_state(
		-15.0, state, null
	)
	assert_almost_eq(neg_snapshot.fps, 0.0, 0.001)

	var nan_snapshot: DebugTelemetrySnapshot = DebugTelemetrySnapshot.from_session_state(
		NAN, state, null
	)
	assert_almost_eq(nan_snapshot.fps, 0.0, 0.001)

	var inf_snapshot: DebugTelemetrySnapshot = DebugTelemetrySnapshot.from_session_state(
		INF, state, null
	)
	assert_almost_eq(inf_snapshot.fps, 0.0, 0.001)


func test_null_game_state_falls_back_to_safe_zero_displays() -> void:
	var snapshot: DebugTelemetrySnapshot = DebugTelemetrySnapshot.from_session_state(
		60.0, null, null
	)

	assert_eq(snapshot.scale_level, GameState.MIN_SCALE_LEVEL)
	assert_eq(snapshot.biomass_display, BigNumber.zero().format_display())
	assert_eq(snapshot.scrap_display, BigNumber.zero().format_display())
	assert_eq(snapshot.chromosomes_display, BigNumber.zero().format_display())
	assert_eq(snapshot.irreversible_scrap_floor_display, BigNumber.zero().format_display())
