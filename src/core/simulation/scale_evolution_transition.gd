class_name ScaleEvolutionTransition
extends RefCounted

## Smooth 0.6 s scale evolution transition supporting multi-scale jumps and Pause freeze.

const DURATION_SECONDS: float = 0.6

var is_active: bool = false
var from_scale: int = 1
var to_scale: int = 1
var elapsed_seconds: float = 0.0
var progress: float = 0.0


func start(p_from_scale: int, p_to_scale: int) -> void:
	if is_active:
		# Multi-scale jump while active: extend target without restarting elapsed progress.
		to_scale = maxi(to_scale, p_to_scale)
		return
	from_scale = p_from_scale
	to_scale = p_to_scale
	elapsed_seconds = 0.0
	progress = 0.0
	is_active = p_to_scale > p_from_scale


func step(delta: float, is_paused: bool) -> bool:
	if not is_active or is_paused or delta <= 0.0:
		return false
	elapsed_seconds = minf(elapsed_seconds + delta, DURATION_SECONDS)
	var t: float = clampf(elapsed_seconds / DURATION_SECONDS, 0.0, 1.0)
	# Smoothstep-like ease-out curve for smooth visual transition
	progress = t * t * (3.0 - 2.0 * t)
	if elapsed_seconds >= DURATION_SECONDS:
		progress = 1.0
		is_active = false
		return true
	return false
