extends GutTest


func _bn_to_float(bn: BigNumber) -> float:
	if bn == null or bn.is_zero():
		return 0.0
	return bn.mantissa() * pow(10.0, float(bn.exponent()))


func _make_context(
	screen: DebugContext.ScreenState = DebugContext.ScreenState.MOTHERSHIP,
	panel_visible: bool = true,
	is_paused: bool = false,
	modal_open: bool = false,
	has_active_incursion: bool = false
) -> DebugContext:
	var ctx: DebugContext = DebugContext.new()
	ctx.screen = screen
	ctx.panel_visible = panel_visible
	ctx.is_paused = is_paused
	ctx.modal_open = modal_open
	ctx.has_active_incursion = has_active_incursion
	return ctx


func _make_active_incursion(max_sec: float = 60.0, remaining_sec: float = 20.0) -> IncursionSession:
	var incursion: IncursionSession = IncursionSession.new()
	incursion.antimatter = AntimatterReserve.new(BigNumber.from_non_negative(max_sec))
	incursion.antimatter.remaining_seconds = BigNumber.from_non_negative(remaining_sec)
	incursion.is_finished = false
	return incursion


func test_inject_biomass_adds_1000_without_mutating_input_state() -> void:
	var state: GameState = GameState.new()
	state.biomass = BigNumber.from_non_negative(250.0)
	var ctx: DebugContext = _make_context(DebugContext.ScreenState.MOTHERSHIP, true)

	var result: DebugActionResult = DebugHarnessController.execute(
		true, ctx, DebugHarnessController.Action.INJECT_BIOMASS, state, null
	)

	assert_true(result.executed)
	assert_eq(result.action, DebugHarnessController.Action.INJECT_BIOMASS)
	assert_not_null(result.next_state)
	assert_ne(result.confirmation_text, "")
	assert_eq(result.blocked_reason, "")
	assert_almost_eq(_bn_to_float(result.next_state.biomass), 1250.0, 0.001)
	assert_almost_eq(
		_bn_to_float(state.biomass), 250.0, 0.001, "Input GameState must remain immutable"
	)
	assert_false(is_nan(_bn_to_float(result.next_state.biomass)))
	assert_false(is_inf(_bn_to_float(result.next_state.biomass)))


func test_inject_scrap_adds_1000_and_preserves_irreversible_scrap_floor() -> void:
	var state: GameState = GameState.new()
	state.scrap = BigNumber.from_non_negative(300.0)
	state.irreversible_scrap_floor = BigNumber.from_non_negative(150.0)
	var ctx: DebugContext = _make_context(DebugContext.ScreenState.MOTHERSHIP, true)

	var result: DebugActionResult = DebugHarnessController.execute(
		true, ctx, DebugHarnessController.Action.INJECT_SCRAP, state, null
	)

	assert_true(result.executed)
	assert_eq(result.action, DebugHarnessController.Action.INJECT_SCRAP)
	assert_not_null(result.next_state)
	assert_almost_eq(_bn_to_float(result.next_state.scrap), 1300.0, 0.001)
	assert_almost_eq(
		_bn_to_float(result.next_state.irreversible_scrap_floor),
		150.0,
		0.001,
		"F3 must never modify irreversible_scrap_floor"
	)
	assert_almost_eq(_bn_to_float(state.scrap), 300.0, 0.001)


func test_inject_chromosomes_adds_10_with_finite_non_negative_bignumber() -> void:
	var state: GameState = GameState.new()
	state.mutant_chromosomes = BigNumber.from_non_negative(5.0)
	var ctx: DebugContext = _make_context(
		DebugContext.ScreenState.INCURSION, true, false, false, true
	)

	var result: DebugActionResult = DebugHarnessController.execute(
		true, ctx, DebugHarnessController.Action.INJECT_CHROMOSOMES, state, null
	)

	assert_true(result.executed)
	assert_eq(result.action, DebugHarnessController.Action.INJECT_CHROMOSOMES)
	assert_not_null(result.next_state)
	assert_almost_eq(_bn_to_float(result.next_state.mutant_chromosomes), 15.0, 0.001)
	assert_gte(_bn_to_float(result.next_state.mutant_chromosomes), 0.0)
	assert_false(is_nan(_bn_to_float(result.next_state.mutant_chromosomes)))
	assert_false(is_inf(_bn_to_float(result.next_state.mutant_chromosomes)))


func test_refill_antimatter_restores_remaining_to_max_within_bounds() -> void:
	var state: GameState = GameState.new()
	var incursion: IncursionSession = _make_active_incursion(60.0, 12.5)
	var ctx: DebugContext = _make_context(
		DebugContext.ScreenState.INCURSION, true, false, false, true
	)

	var result: DebugActionResult = DebugHarnessController.execute(
		true, ctx, DebugHarnessController.Action.REFILL_ANTIMATTER, state, incursion
	)

	assert_true(result.executed)
	assert_eq(result.action, DebugHarnessController.Action.REFILL_ANTIMATTER)
	assert_ne(result.confirmation_text, "")
	assert_almost_eq(_bn_to_float(incursion.antimatter.remaining_seconds), 60.0, 0.001)
	assert_gte(_bn_to_float(incursion.antimatter.remaining_seconds), 0.0)
	assert_lte(
		_bn_to_float(incursion.antimatter.remaining_seconds),
		_bn_to_float(incursion.antimatter.max_seconds)
	)


func test_advance_scale_increments_and_caps_at_max_scale_level() -> void:
	var state: GameState = GameState.new()
	state.scale_level = 1
	var ctx: DebugContext = _make_context(DebugContext.ScreenState.MOTHERSHIP, true)

	var step_result: DebugActionResult = DebugHarnessController.execute(
		true, ctx, DebugHarnessController.Action.ADVANCE_SCALE, state, null
	)
	assert_true(step_result.executed)
	assert_not_null(step_result.next_state)
	assert_eq(step_result.next_state.scale_level, 2)

	var max_state: GameState = GameState.new()
	max_state.scale_level = GameState.MAX_SCALE_LEVEL
	var capped_result: DebugActionResult = DebugHarnessController.execute(
		true, ctx, DebugHarnessController.Action.ADVANCE_SCALE, max_state, null
	)
	assert_true(capped_result.executed)
	assert_not_null(capped_result.next_state)
	assert_eq(
		capped_result.next_state.scale_level,
		GameState.MAX_SCALE_LEVEL,
		"ADVANCE_SCALE must never exceed GameState.MAX_SCALE_LEVEL"
	)


func test_context_blocking_matrix_rejects_all_disallowed_states() -> void:
	var state: GameState = GameState.new()
	var incursion: IncursionSession = _make_active_incursion(60.0, 10.0)

	var disabled_res: DebugActionResult = DebugHarnessController.execute(
		false,
		_make_context(DebugContext.ScreenState.MOTHERSHIP, true),
		DebugHarnessController.Action.INJECT_BIOMASS,
		state,
		null
	)
	assert_false(disabled_res.executed)
	assert_null(disabled_res.next_state)
	assert_ne(disabled_res.blocked_reason, "")

	var hidden_res: DebugActionResult = DebugHarnessController.execute(
		true,
		_make_context(DebugContext.ScreenState.MOTHERSHIP, false),
		DebugHarnessController.Action.INJECT_BIOMASS,
		state,
		null
	)
	assert_false(hidden_res.executed)
	assert_null(hidden_res.next_state)

	var menu_res: DebugActionResult = DebugHarnessController.execute(
		true,
		_make_context(DebugContext.ScreenState.MAIN_MENU, true),
		DebugHarnessController.Action.INJECT_BIOMASS,
		state,
		null
	)
	assert_false(menu_res.executed)
	assert_null(menu_res.next_state)

	var paused_res: DebugActionResult = DebugHarnessController.execute(
		true,
		_make_context(DebugContext.ScreenState.INCURSION, true, true, false, true),
		DebugHarnessController.Action.INJECT_BIOMASS,
		state,
		incursion
	)
	assert_false(paused_res.executed)
	assert_null(paused_res.next_state)

	var modal_res: DebugActionResult = DebugHarnessController.execute(
		true,
		_make_context(DebugContext.ScreenState.MOTHERSHIP, true, false, true, false),
		DebugHarnessController.Action.INJECT_BIOMASS,
		state,
		null
	)
	assert_false(modal_res.executed)
	assert_null(modal_res.next_state)

	var none_res: DebugActionResult = DebugHarnessController.execute(
		true,
		_make_context(DebugContext.ScreenState.MOTHERSHIP, true),
		DebugHarnessController.Action.NONE,
		state,
		null
	)
	assert_false(none_res.executed)
	assert_null(none_res.next_state)

	var f5_mothership: DebugActionResult = DebugHarnessController.execute(
		true,
		_make_context(DebugContext.ScreenState.MOTHERSHIP, true, false, false, false),
		DebugHarnessController.Action.REFILL_ANTIMATTER,
		state,
		null
	)
	assert_false(f5_mothership.executed)

	incursion.is_finished = true
	var f5_finished: DebugActionResult = DebugHarnessController.execute(
		true,
		_make_context(DebugContext.ScreenState.INCURSION, true, false, false, true),
		DebugHarnessController.Action.REFILL_ANTIMATTER,
		state,
		incursion
	)
	assert_false(f5_finished.executed)
	assert_almost_eq(_bn_to_float(incursion.antimatter.remaining_seconds), 10.0, 0.001)
