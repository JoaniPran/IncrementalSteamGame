class_name IncursionSession
extends RefCounted

const ZONE_1_ID: StringName = &"zone_1_micro_garden"
const ZONE_1_FRAMING_SCALE: float = 1.0
const ZONE_1_MAX_ANTIMATTER_SECONDS: float = 20.0
const ZONE_1_UFO_INTEGRITY_PERCENT: float = 100.0
const ZONE_1_UFO_SPAWN_ANCHOR: Vector2 = Vector2(960.0, 140.0)

var zone_id: StringName = ZONE_1_ID
var framing_scale: float = ZONE_1_FRAMING_SCALE
var max_antimatter_seconds: float = ZONE_1_MAX_ANTIMATTER_SECONDS
var antimatter_seconds: float = ZONE_1_MAX_ANTIMATTER_SECONDS
var ufo_integrity_percent: float = ZONE_1_UFO_INTEGRITY_PERCENT
var ufo_spawn_anchor: Vector2 = ZONE_1_UFO_SPAWN_ANCHOR
var tractor_beam_active: bool = false
var pending_biomass: BigNumber = null
var pending_scrap: BigNumber = null
var is_finished: bool = false
var is_paused: bool = false
var airspace_bounds: SafeAirspaceBounds = null
var beam_state: TractorBeamState = null


func _init(
	p_zone_id: StringName = ZONE_1_ID,
	p_framing_scale: float = ZONE_1_FRAMING_SCALE,
	p_max_antimatter_seconds: float = ZONE_1_MAX_ANTIMATTER_SECONDS,
	p_ufo_spawn_anchor: Vector2 = ZONE_1_UFO_SPAWN_ANCHOR
) -> void:
	zone_id = p_zone_id if not String(p_zone_id).is_empty() else ZONE_1_ID
	framing_scale = p_framing_scale if p_framing_scale > 0.0 else ZONE_1_FRAMING_SCALE
	max_antimatter_seconds = (
		p_max_antimatter_seconds
		if p_max_antimatter_seconds > 0.0
		else ZONE_1_MAX_ANTIMATTER_SECONDS
	)
	antimatter_seconds = max_antimatter_seconds
	ufo_integrity_percent = ZONE_1_UFO_INTEGRITY_PERCENT
	ufo_spawn_anchor = p_ufo_spawn_anchor
	tractor_beam_active = false
	pending_biomass = BigNumber.zero()
	pending_scrap = BigNumber.zero()
	is_finished = false
	is_paused = false
	airspace_bounds = SafeAirspaceBounds.new()
	beam_state = TractorBeamState.new()


static func create_zone_1() -> IncursionSession:
	return IncursionSession.new(
		ZONE_1_ID, ZONE_1_FRAMING_SCALE, ZONE_1_MAX_ANTIMATTER_SECONDS, ZONE_1_UFO_SPAWN_ANCHOR
	)


func apply_antimatter_tick(dt: float) -> void:
	if is_finished or dt <= 0.0 or is_nan(dt) or is_inf(dt):
		return
	antimatter_seconds = clampf(antimatter_seconds - dt, 0.0, max_antimatter_seconds)
	if antimatter_seconds <= 0.0:
		finish()


func set_ufo_integrity(percent: float) -> void:
	if is_nan(percent) or is_inf(percent):
		return
	ufo_integrity_percent = clampf(percent, 0.0, 100.0)
	if ufo_integrity_percent <= 0.0:
		var _released: Array[StringName] = beam_state.force_off()
		tractor_beam_active = false


func set_paused(paused: bool) -> Array[StringName]:
	is_paused = paused
	var released: Array[StringName] = []
	if is_paused:
		released = beam_state.force_off()
		tractor_beam_active = false
	return released


func step_frame(
	dt: float, _mouse_world_pos: Vector2, _keyboard_dir: Vector2, beam_held: bool
) -> Array[StringName]:
	var safe_dt: float = (
		0.0 if (is_nan(dt) or is_inf(dt) or dt < 0.0) else minf(dt, SimulationEngine.MAX_FRAME_DELTA)
	)
	var blocked: bool = (
		is_finished or is_paused or antimatter_seconds <= 0.0 or ufo_integrity_percent <= 0.0
	)
	var released: Array[StringName] = beam_state.step(
		safe_dt, beam_held, blocked, ufo_spawn_anchor, 0.0, airspace_bounds.ground_y
	)
	tractor_beam_active = beam_state.is_suction_enabled()
	return released


func set_tractor_beam_active(active: bool) -> void:
	if is_finished:
		tractor_beam_active = false
		return
	tractor_beam_active = active


func add_pending_loot(biomass_delta: BigNumber, scrap_delta: BigNumber) -> void:
	if is_finished:
		return
	if biomass_delta != null:
		pending_biomass = pending_biomass.add(biomass_delta)
	if scrap_delta != null:
		pending_scrap = pending_scrap.add(scrap_delta)


func finish() -> void:
	is_finished = true
	var _released: Array[StringName] = beam_state.force_off()
	tractor_beam_active = false


func duplicate_state() -> IncursionSession:
	var copy: IncursionSession = IncursionSession.new(
		zone_id, framing_scale, max_antimatter_seconds, ufo_spawn_anchor
	)
	copy.antimatter_seconds = antimatter_seconds
	copy.ufo_integrity_percent = ufo_integrity_percent
	copy.tractor_beam_active = tractor_beam_active
	copy.pending_biomass = pending_biomass.add(BigNumber.zero())
	copy.pending_scrap = pending_scrap.add(BigNumber.zero())
	copy.is_finished = is_finished
	copy.is_paused = is_paused
	return copy
