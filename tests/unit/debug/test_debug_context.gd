extends GutTest

const ACTION_NONE: int = 0
const ACTION_INJECT_BIOMASS: int = 1
const ACTION_INJECT_SCRAP: int = 2
const ACTION_INJECT_CHROMOSOMES: int = 3
const ACTION_REFILL_ANTIMATTER: int = 4
const ACTION_ADVANCE_SCALE: int = 5


func _make_context(
	screen: int,
	is_paused: bool,
	modal_open: bool,
	panel_visible: bool,
	has_active_incursion: bool
) -> DebugContext:
	var ctx: DebugContext = DebugContext.new()
	ctx.screen = screen as DebugContext.ScreenState
	ctx.is_paused = is_paused
	ctx.modal_open = modal_open
	ctx.panel_visible = panel_visible
	ctx.has_active_incursion = has_active_incursion
	return ctx


func test_resolve_effective_state_prioritizes_modal_then_paused_then_screen() -> void:
	var modal_and_paused: DebugContext = _make_context(
		DebugContext.ScreenState.INCURSION, true, true, true, true
	)
	assert_eq(
		modal_and_paused.resolve_effective_state(),
		DebugContext.ScreenState.MODAL_OPEN,
		"MODAL_OPEN must take precedence over PAUSED and base screen"
	)

	var paused_incursion: DebugContext = _make_context(
		DebugContext.ScreenState.INCURSION, true, false, true, true
	)
	assert_eq(
		paused_incursion.resolve_effective_state(),
		DebugContext.ScreenState.PAUSED,
		"PAUSED must take precedence over base screen when no modal is open"
	)

	var mothership: DebugContext = _make_context(
		DebugContext.ScreenState.MOTHERSHIP, false, false, false, false
	)
	assert_eq(
		mothership.resolve_effective_state(),
		DebugContext.ScreenState.MOTHERSHIP,
		"Base screen must be returned when not paused and no modal is open"
	)


func test_can_toggle_panel_depends_solely_on_debug_tools_enabled() -> void:
	var blocked_ctx: DebugContext = _make_context(
		DebugContext.ScreenState.MAIN_MENU, true, true, false, false
	)
	assert_false(
		blocked_ctx.can_toggle_panel(false),
		"can_toggle_panel must be false when ENABLE_DEBUG_TOOLS is false"
	)
	assert_true(
		blocked_ctx.can_toggle_panel(true),
		"can_toggle_panel must be true when ENABLE_DEBUG_TOOLS is true even on MAIN_MENU/PAUSED/MODAL"
	)


func test_can_execute_action_blocks_when_disabled_or_panel_hidden() -> void:
	var visible_ctx: DebugContext = _make_context(
		DebugContext.ScreenState.INCURSION, false, false, true, true
	)
	assert_false(
		visible_ctx.can_execute_action(false, ACTION_INJECT_BIOMASS),
		"Actions must be blocked when ENABLE_DEBUG_TOOLS is false"
	)

	var hidden_ctx: DebugContext = _make_context(
		DebugContext.ScreenState.INCURSION, false, false, false, true
	)
	for action: int in [
		ACTION_INJECT_BIOMASS,
		ACTION_INJECT_SCRAP,
		ACTION_INJECT_CHROMOSOMES,
		ACTION_REFILL_ANTIMATTER,
		ACTION_ADVANCE_SCALE,
	]:
		assert_false(
			hidden_ctx.can_execute_action(true, action),
			"Action %d must be blocked when debug panel is hidden" % action
		)


func test_can_execute_action_blocking_matrix_for_main_menu_paused_and_modal() -> void:
	var main_menu_ctx: DebugContext = _make_context(
		DebugContext.ScreenState.MAIN_MENU, false, false, true, false
	)
	var paused_ctx: DebugContext = _make_context(
		DebugContext.ScreenState.INCURSION, true, false, true, true
	)
	var modal_ctx: DebugContext = _make_context(
		DebugContext.ScreenState.MOTHERSHIP, false, true, true, false
	)

	for action: int in [
		ACTION_INJECT_BIOMASS,
		ACTION_INJECT_SCRAP,
		ACTION_INJECT_CHROMOSOMES,
		ACTION_REFILL_ANTIMATTER,
		ACTION_ADVANCE_SCALE,
	]:
		assert_false(
			main_menu_ctx.can_execute_action(true, action),
			"Action %d must be blocked in MAIN_MENU" % action
		)
		assert_false(
			paused_ctx.can_execute_action(true, action),
			"Action %d must be blocked while PAUSED" % action
		)
		assert_false(
			modal_ctx.can_execute_action(true, action),
			"Action %d must be blocked while MODAL_OPEN" % action
		)


func test_can_execute_action_allows_f2_f3_f4_f6_in_mothership_and_gates_f5() -> void:
	var mothership_ctx: DebugContext = _make_context(
		DebugContext.ScreenState.MOTHERSHIP, false, false, true, false
	)
	assert_true(mothership_ctx.can_execute_action(true, ACTION_INJECT_BIOMASS))
	assert_true(mothership_ctx.can_execute_action(true, ACTION_INJECT_SCRAP))
	assert_true(mothership_ctx.can_execute_action(true, ACTION_INJECT_CHROMOSOMES))
	assert_true(mothership_ctx.can_execute_action(true, ACTION_ADVANCE_SCALE))
	assert_false(
		mothership_ctx.can_execute_action(true, ACTION_REFILL_ANTIMATTER),
		"F5 (REFILL_ANTIMATTER) must be blocked in MOTHERSHIP"
	)

	var inactive_incursion_ctx: DebugContext = _make_context(
		DebugContext.ScreenState.INCURSION, false, false, true, false
	)
	assert_false(
		inactive_incursion_ctx.can_execute_action(true, ACTION_REFILL_ANTIMATTER),
		"F5 (REFILL_ANTIMATTER) must be blocked when has_active_incursion is false"
	)

	var active_incursion_ctx: DebugContext = _make_context(
		DebugContext.ScreenState.INCURSION, false, false, true, true
	)
	assert_true(
		active_incursion_ctx.can_execute_action(true, ACTION_REFILL_ANTIMATTER),
		"F5 (REFILL_ANTIMATTER) must be allowed during active INCURSION"
	)
	assert_false(
		active_incursion_ctx.can_execute_action(true, ACTION_NONE),
		"ACTION_NONE must never be executable"
	)


func test_debug_action_result_defaults() -> void:
	var result: DebugActionResult = DebugActionResult.new()
	assert_false(result.executed)
	assert_eq(result.action, ACTION_NONE)
	assert_null(result.next_state)
	assert_eq(result.confirmation_text, "")
	assert_eq(result.blocked_reason, "")
