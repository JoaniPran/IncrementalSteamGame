class_name DebugTelemetrySnapshot
extends RefCounted

var fps: float = 0.0
var active_entities_count: int = 0
var scale_level: int = GameState.MIN_SCALE_LEVEL
var framing_scale: float = 1.0
var antimatter_remaining_seconds: float = 0.0
var antimatter_max_seconds: float = 0.0
var biomass_display: String = "0"
var scrap_display: String = "0"
var chromosomes_display: String = "0"
var irreversible_scrap_floor_display: String = "0"
var ufo_position: Vector2 = Vector2.ZERO
var ufo_velocity: Vector2 = Vector2.ZERO
var tractor_beam_active: bool = false
var has_active_incursion: bool = false


static func from_session_state(
	current_fps: float, game_state: GameState, incursion: IncursionSession
) -> DebugTelemetrySnapshot:
	var snapshot: DebugTelemetrySnapshot = DebugTelemetrySnapshot.new()
	snapshot.fps = _sanitize_non_negative_float(current_fps)

	if game_state != null:
		snapshot.scale_level = clampi(
			game_state.scale_level, GameState.MIN_SCALE_LEVEL, GameState.MAX_SCALE_LEVEL
		)
		snapshot.biomass_display = _format_big_number(game_state.biomass)
		snapshot.scrap_display = _format_big_number(game_state.scrap)
		snapshot.chromosomes_display = _format_big_number(game_state.mutant_chromosomes)
		snapshot.irreversible_scrap_floor_display = _format_big_number(
			game_state.irreversible_scrap_floor
		)
	else:
		snapshot.scale_level = GameState.MIN_SCALE_LEVEL
		var zero_display: String = BigNumber.zero().format_display()
		snapshot.biomass_display = zero_display
		snapshot.scrap_display = zero_display
		snapshot.chromosomes_display = zero_display
		snapshot.irreversible_scrap_floor_display = zero_display

	if incursion != null and not incursion.is_finished:
		snapshot.has_active_incursion = true
		snapshot.framing_scale = (
			incursion.framing_scale
			if (
				incursion.framing_scale > 0.0
				and not is_nan(incursion.framing_scale)
				and not is_inf(incursion.framing_scale)
			)
			else 1.0
		)
		if incursion.abduction_controller != null:
			snapshot.active_entities_count = incursion.abduction_controller.entities.size()
		if incursion.antimatter != null:
			snapshot.antimatter_remaining_seconds = _big_number_to_non_negative_float(
				incursion.antimatter.remaining_seconds
			)
			snapshot.antimatter_max_seconds = _big_number_to_non_negative_float(
				incursion.antimatter.max_seconds
			)
		if incursion.flight_state != null:
			snapshot.ufo_position = incursion.flight_state.position
			snapshot.ufo_velocity = incursion.flight_state.velocity
		snapshot.tractor_beam_active = incursion.tractor_beam_active

	return snapshot


static func _sanitize_non_negative_float(value: float) -> float:
	if is_nan(value) or is_inf(value) or value < 0.0:
		return 0.0
	return value


static func _format_big_number(value: BigNumber) -> String:
	if value == null:
		return BigNumber.zero().format_display()
	return value.format_display()


static func _big_number_to_non_negative_float(value: BigNumber) -> float:
	if value == null or value.is_zero():
		return 0.0
	var raw: float = value.mantissa() * pow(10.0, float(value.exponent()))
	return _sanitize_non_negative_float(raw)
