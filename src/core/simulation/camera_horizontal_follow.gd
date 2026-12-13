class_name CameraHorizontalFollow
extends RefCounted

## Pure horizontal camera-follow policy with a central one-third deadzone.
##
## The camera stays completely still while the followed target remains within
## the central third of the visible viewport and only scrolls (revealing new
## terrain) once the target crosses the 1/3 or 2/3 threshold. Operates only on
## the horizontal (X) axis, so the vertical axis is never affected.

const DEADZONE_CENTER_FRACTION: float = 1.0 / 3.0
const DEFAULT_VIEWPORT_HALF_WIDTH: float = 960.0
const DEFAULT_SMOOTHNESS: float = 8.0
const DEFAULT_WORLD_MIN_X: float = 0.0
const DEFAULT_WORLD_MAX_X: float = 3840.0
const MAX_STEP_DELTA: float = 0.1

var viewport_half_width: float = DEFAULT_VIEWPORT_HALF_WIDTH
var smoothness: float = DEFAULT_SMOOTHNESS
var world_min_x: float = DEFAULT_WORLD_MIN_X
var world_max_x: float = DEFAULT_WORLD_MAX_X
var world_bounded: bool = true


class StepResult:
	var camera_x: float = 0.0
	var scroll_active: bool = false


func _init(
	p_viewport_half_width: float = DEFAULT_VIEWPORT_HALF_WIDTH,
	p_smoothness: float = DEFAULT_SMOOTHNESS,
	p_world_min_x: float = DEFAULT_WORLD_MIN_X,
	p_world_max_x: float = DEFAULT_WORLD_MAX_X,
	p_world_bounded: bool = true,
) -> void:
	viewport_half_width = _sanitize_positive(p_viewport_half_width, DEFAULT_VIEWPORT_HALF_WIDTH)
	smoothness = _sanitize_positive(p_smoothness, DEFAULT_SMOOTHNESS)
	world_min_x = p_world_min_x if _is_finite(p_world_min_x) else DEFAULT_WORLD_MIN_X
	world_max_x = p_world_max_x if _is_finite(p_world_max_x) else DEFAULT_WORLD_MAX_X
	if world_max_x < world_min_x:
		var mid_x: float = (world_min_x + world_max_x) * 0.5
		world_min_x = mid_x
		world_max_x = mid_x
	world_bounded = p_world_bounded


func get_deadzone_half_width() -> float:
	return viewport_half_width * DEADZONE_CENTER_FRACTION


func is_within_deadzone(target_x: float, camera_x: float) -> bool:
	if not _is_finite(target_x) or not _is_finite(camera_x):
		return true
	return absf(target_x - camera_x) <= get_deadzone_half_width()


func get_scroll_target_x(target_x: float, camera_x: float) -> float:
	if not _is_finite(target_x):
		return camera_x
	var safe_camera_x: float = camera_x if _is_finite(camera_x) else _get_world_center_x()
	var half: float = get_deadzone_half_width()
	var delta: float = target_x - safe_camera_x
	if delta > half:
		return target_x - half
	if delta < -half:
		return target_x + half
	return safe_camera_x


func get_clamped_camera_x(x: float) -> float:
	var safe_x: float = x if _is_finite(x) else _get_world_center_x()
	if not world_bounded:
		return safe_x
	var min_x: float = world_min_x + viewport_half_width
	var max_x: float = maxf(min_x, world_max_x - viewport_half_width)
	return clampf(safe_x, min_x, max_x)


func step(target_x: float, current_x: float, delta: float) -> StepResult:
	var result: StepResult = StepResult.new()
	var safe_current_x: float = current_x if _is_finite(current_x) else _get_world_center_x()
	if not _is_finite(target_x):
		result.camera_x = safe_current_x
		result.scroll_active = false
		return result
	result.scroll_active = not is_within_deadzone(target_x, safe_current_x)
	var target_cam_x: float = get_scroll_target_x(target_x, safe_current_x)
	var clamped_target: float = get_clamped_camera_x(target_cam_x)
	var safe_delta: float = clampf(delta if _is_finite(delta) else 0.0, 0.0, MAX_STEP_DELTA)
	var alpha: float = 1.0 - exp(-smoothness * safe_delta)
	result.camera_x = lerpf(safe_current_x, clamped_target, alpha)
	return result


func _get_world_center_x() -> float:
	return (world_min_x + world_max_x) * 0.5


static func _is_finite(value: float) -> bool:
	return not is_nan(value) and not is_inf(value)


static func _sanitize_positive(value: float, fallback: float) -> float:
	if _is_finite(value) and value > 0.0:
		return value
	return fallback
