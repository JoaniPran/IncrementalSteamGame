class_name ScaleEvolutionTransition
extends RefCounted

## Smooth 1.0 s (configurable within [0.8, 1.2] s) scale evolution transition
## supporting multi-scale jumps, continuous mid-transition re-anchoring,
## exact Pause freeze, and MAX_FRAME_DELTA clamping.

const DEFAULT_DURATION_SECONDS: float = 1.0
const MIN_DURATION_SECONDS: float = 0.8
const MAX_DURATION_SECONDS: float = 1.2


class ScaleFactors:
	extends RefCounted

	var framing_scale: float = 1.0
	var ufo_visual_scale: float = 1.0
	var beam_width_mult: float = 1.0
	var suction_capacity_mult: float = 1.0
	var drone_scale_mult: float = 1.0

	func duplicate_factors() -> ScaleFactors:
		var copy: ScaleFactors = ScaleFactors.new()
		copy.framing_scale = framing_scale
		copy.ufo_visual_scale = ufo_visual_scale
		copy.beam_width_mult = beam_width_mult
		copy.suction_capacity_mult = suction_capacity_mult
		copy.drone_scale_mult = drone_scale_mult
		return copy

	static func from_config(config: ScaleProgressionConfig, scale_level: int) -> ScaleFactors:
		var factors: ScaleFactors = ScaleFactors.new()
		if config == null:
			return factors
		factors.framing_scale = config.get_framing_scale(scale_level)
		factors.ufo_visual_scale = config.get_ufo_visual_scale(scale_level)
		factors.beam_width_mult = config.get_beam_width_mult(scale_level)
		factors.suction_capacity_mult = config.get_suction_capacity_mult(scale_level)
		factors.drone_scale_mult = config.get_drone_scale_mult(scale_level)
		return factors

	static func lerp_factors(a: ScaleFactors, b: ScaleFactors, weight: float) -> ScaleFactors:
		var result: ScaleFactors = ScaleFactors.new()
		result.framing_scale = lerpf(a.framing_scale, b.framing_scale, weight)
		result.ufo_visual_scale = lerpf(a.ufo_visual_scale, b.ufo_visual_scale, weight)
		result.beam_width_mult = lerpf(a.beam_width_mult, b.beam_width_mult, weight)
		result.suction_capacity_mult = lerpf(
			a.suction_capacity_mult, b.suction_capacity_mult, weight
		)
		result.drone_scale_mult = lerpf(a.drone_scale_mult, b.drone_scale_mult, weight)
		return result


var duration_seconds: float = DEFAULT_DURATION_SECONDS
var is_active: bool = false
var from_scale: int = 1
var to_scale: int = 1
var elapsed_seconds: float = 0.0
var progress: float = 0.0
var start_factors: ScaleFactors = ScaleFactors.new()
var target_factors: ScaleFactors = ScaleFactors.new()
var current_factors: ScaleFactors = ScaleFactors.new()


func set_duration(p_duration: float) -> void:
	if is_nan(p_duration) or is_inf(p_duration) or p_duration <= 0.0:
		duration_seconds = DEFAULT_DURATION_SECONDS
		return
	duration_seconds = clampf(p_duration, MIN_DURATION_SECONDS, MAX_DURATION_SECONDS)


func start(p_from_scale: int, p_to_scale: int, p_config: ScaleProgressionConfig = null) -> bool:
	var cfg: ScaleProgressionConfig = p_config if p_config != null else ScaleProgressionConfig.new()
	if is_active:
		if p_to_scale <= to_scale:
			return false
		# Re-anchor smoothly from current interpolated factors to the new target.
		from_scale = p_from_scale
		to_scale = p_to_scale
		start_factors = current_factors.duplicate_factors()
		target_factors = ScaleFactors.from_config(cfg, p_to_scale)
		elapsed_seconds = 0.0
		progress = 0.0
		return true

	from_scale = p_from_scale
	to_scale = p_to_scale
	elapsed_seconds = 0.0
	progress = 0.0
	start_factors = ScaleFactors.from_config(cfg, p_from_scale)
	target_factors = ScaleFactors.from_config(cfg, p_to_scale)
	current_factors = start_factors.duplicate_factors()
	is_active = p_to_scale > p_from_scale
	return false


func step(delta: float, is_paused: bool) -> bool:
	if not is_active or is_paused:
		return false
	if is_nan(delta) or is_inf(delta) or delta <= 0.0:
		return false
	var safe_dt: float = clampf(delta, 0.0, SimulationEngine.MAX_FRAME_DELTA)
	elapsed_seconds = minf(elapsed_seconds + safe_dt, duration_seconds)
	var t: float = clampf(elapsed_seconds / duration_seconds, 0.0, 1.0)
	# Smoothstep ease-in-out curve for smooth visual transition
	progress = t * t * (3.0 - 2.0 * t)
	current_factors = ScaleFactors.lerp_factors(start_factors, target_factors, progress)
	if elapsed_seconds >= duration_seconds:
		progress = 1.0
		current_factors = target_factors.duplicate_factors()
		is_active = false
		return true
	return false


func snap_to_scale(p_scale: int, p_config: ScaleProgressionConfig = null) -> void:
	var cfg: ScaleProgressionConfig = p_config if p_config != null else ScaleProgressionConfig.new()
	var clamped_scale: int = clampi(
		p_scale, ScaleProgressionConfig.MIN_SCALE, ScaleProgressionConfig.MAX_SCALE
	)
	from_scale = clamped_scale
	to_scale = clamped_scale
	elapsed_seconds = duration_seconds
	progress = 1.0
	is_active = false
	var snapped: ScaleFactors = ScaleFactors.from_config(cfg, clamped_scale)
	start_factors = snapped.duplicate_factors()
	target_factors = snapped.duplicate_factors()
	current_factors = snapped.duplicate_factors()


func get_current_factors() -> ScaleFactors:
	return current_factors
