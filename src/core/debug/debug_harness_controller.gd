class_name DebugHarnessController
extends RefCounted

enum Action {
	NONE = 0,
	INJECT_BIOMASS = 1,
	INJECT_SCRAP = 2,
	INJECT_CHROMOSOMES = 3,
	REFILL_ANTIMATTER = 4,
	ADVANCE_SCALE = 5,
}

const BIOMASS_INJECTION_AMOUNT: float = 1000.0
const SCRAP_INJECTION_AMOUNT: float = 1000.0
const CHROMOSOMES_INJECTION_AMOUNT: float = 10.0


static func execute(
	debug_tools_enabled: bool,
	context: DebugContext,
	action: Action,
	state: GameState,
	incursion: IncursionSession = null
) -> DebugActionResult:
	var result: DebugActionResult = DebugActionResult.new()
	result.action = action

	if not debug_tools_enabled:
		result.blocked_reason = "debug_tools_disabled"
		return result
	if context == null:
		result.blocked_reason = "missing_context"
		return result
	if not context.can_execute_action(debug_tools_enabled, action):
		result.blocked_reason = "context_blocked"
		return result

	match action:
		Action.INJECT_BIOMASS:
			if state == null:
				result.blocked_reason = "missing_state"
				return result
			var next_state: GameState = state.duplicate_state()
			next_state.biomass = next_state.biomass.add(
				BigNumber.from_non_negative(BIOMASS_INJECTION_AMOUNT)
			)
			next_state.sanitize_invariants()
			result.executed = true
			result.next_state = next_state
			result.confirmation_text = "+1.000 Biomasa"
			return result

		Action.INJECT_SCRAP:
			if state == null:
				result.blocked_reason = "missing_state"
				return result
			var next_state: GameState = state.duplicate_state()
			var preserved_floor: BigNumber = next_state.irreversible_scrap_floor.add(
				BigNumber.zero()
			)
			next_state.scrap = next_state.scrap.add(
				BigNumber.from_non_negative(SCRAP_INJECTION_AMOUNT)
			)
			next_state.irreversible_scrap_floor = preserved_floor
			next_state.sanitize_invariants()
			result.executed = true
			result.next_state = next_state
			result.confirmation_text = "+1.000 Chatarra"
			return result

		Action.INJECT_CHROMOSOMES:
			if state == null:
				result.blocked_reason = "missing_state"
				return result
			var next_state: GameState = state.duplicate_state()
			next_state.mutant_chromosomes = next_state.mutant_chromosomes.add(
				BigNumber.from_non_negative(CHROMOSOMES_INJECTION_AMOUNT)
			)
			next_state.sanitize_invariants()
			result.executed = true
			result.next_state = next_state
			result.confirmation_text = "+10 Cromosomas"
			return result

		Action.REFILL_ANTIMATTER:
			if incursion == null or incursion.is_finished or incursion.antimatter == null:
				result.blocked_reason = "no_active_incursion"
				return result
			incursion.antimatter.remaining_seconds = incursion.antimatter.max_seconds.add(
				BigNumber.zero()
			)
			result.executed = true
			result.confirmation_text = "Antimateria 100%"
			return result

		Action.ADVANCE_SCALE:
			if state == null:
				result.blocked_reason = "missing_state"
				return result
			var next_state: GameState = state.duplicate_state()
			next_state.scale_level = mini(next_state.scale_level + 1, GameState.MAX_SCALE_LEVEL)
			next_state.sanitize_invariants()
			result.executed = true
			result.next_state = next_state
			result.confirmation_text = "Escala -> %d" % next_state.scale_level
			return result

		_:
			result.blocked_reason = "invalid_action"
			return result
