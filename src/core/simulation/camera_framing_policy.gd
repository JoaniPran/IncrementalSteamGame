class_name CameraFramingPolicy
extends RefCounted

## Pure 2.5D camera framing policy (008-dynamic-camera-ufo-scaling).
##
## Unifies horizontal deadzone follow (CameraHorizontalFollow) with dynamic
## 1.0 / framing_scale zoom, ground-horizon vertical anchoring, and optional
## world-edge clamping without any Node or SceneTree dependencies.

const DEFAULT_VIEWPORT_SIZE: Vector2 = Vector2(1920.0, 1080.0)
const DEFAULT_GROUND_Y: float = 820.0
const DEFAULT_WORLD_MIN_X: float = 0.0
const DEFAULT_WORLD_MAX_X: float = 3840.0
const DEFAULT_WORLD_MIN_Y: float = -1600.0
const DEFAULT_WORLD_MAX_Y: float = 1400.0
const DEFAULT_SMOOTHNESS: float = CameraHorizontalFollow.DEFAULT_SMOOTHNESS

var viewport_size: Vector2 = DEFAULT_VIEWPORT_SIZE
var ground_y: float = DEFAULT_GROUND_Y
var world_min_x: float = DEFAULT_WORLD_MIN_X
var world_max_x: float = DEFAULT_WORLD_MAX_X
var world_min_y: float = DEFAULT_WORLD_MIN_Y
var world_max_y: float = DEFAULT_WORLD_MAX_Y
var world_bounded: bool = true
var smoothness: float = DEFAULT_SMOOTHNESS


class FramingResult:
	extends RefCounted

	var camera_position: Vector2 = Vector2.ZERO
	var zoom: Vector2 = Vector2.ONE
	var visible_world_rect: Rect2 = Rect2()
	var scroll_active: bool = false


func _init(
	p_viewport_size: Vector2 = DEFAULT_VIEWPORT_SIZE,
	p_ground_y: float = DEFAULT_GROUND_Y,
	p_world_min_x: float = DEFAULT_WORLD_MIN_X,
	p_world_max_x: float = DEFAULT_WORLD_MAX_X,
	p_world_min_y: float = DEFAULT_WORLD_MIN_Y,
	p_world_max_y: float = DEFAULT_WORLD_MAX_Y,
	p_world_bounded: bool = true,
) -> void:
	viewport_size = _sanitize_viewport(p_viewport_size)
	ground_y = p_ground_y if _is_finite(p_ground_y) else DEFAULT_GROUND_Y
	world_min_x = p_world_min_x if _is_finite(p_world_min_x) else DEFAULT_WORLD_MIN_X
	world_max_x = p_world_max_x if _is_finite(p_world_max_x) else DEFAULT_WORLD_MAX_X
	if world_max_x < world_min_x:
		var mid_x: float = (world_min_x + world_max_x) * 0.5
		world_min_x = mid_x
		world_max_x = mid_x
	world_min_y = p_world_min_y if _is_finite(p_world_min_y) else DEFAULT_WORLD_MIN_Y
	world_max_y = p_world_max_y if _is_finite(p_world_max_y) else DEFAULT_WORLD_MAX_Y
	if world_max_y < world_min_y:
		var mid_y: float = (world_min_y + world_max_y) * 0.5
		world_min_y = mid_y
		world_max_y = mid_y
	world_bounded = p_world_bounded


func compute_framing(
	target_x: float,
	current_camera_x: float,
	framing_scale: float,
	delta: float,
) -> FramingResult:
	var safe_viewport: Vector2 = _sanitize_viewport(viewport_size)
	var safe_scale: float = _sanitize_positive(framing_scale, 1.0)
	var safe_ground_y: float = ground_y if _is_finite(ground_y) else DEFAULT_GROUND_Y
	var safe_min_x: float = world_min_x if _is_finite(world_min_x) else DEFAULT_WORLD_MIN_X
	var safe_max_x: float = world_max_x if _is_finite(world_max_x) else DEFAULT_WORLD_MAX_X
	if safe_max_x < safe_min_x:
		var mid_x: float = (safe_min_x + safe_max_x) * 0.5
		safe_min_x = mid_x
		safe_max_x = mid_x
	var safe_min_y: float = world_min_y if _is_finite(world_min_y) else DEFAULT_WORLD_MIN_Y
	var safe_max_y: float = world_max_y if _is_finite(world_max_y) else DEFAULT_WORLD_MAX_Y
	if safe_max_y < safe_min_y:
		var mid_y: float = (safe_min_y + safe_max_y) * 0.5
		safe_min_y = mid_y
		safe_max_y = mid_y
	var safe_smoothness: float = _sanitize_positive(smoothness, DEFAULT_SMOOTHNESS)

	var visible_size: Vector2 = safe_viewport * safe_scale
	var visible_half: Vector2 = visible_size * 0.5

	var follow: CameraHorizontalFollow = (
		CameraHorizontalFollow
		. new(
			visible_half.x,
			safe_smoothness,
			safe_min_x,
			safe_max_x,
			world_bounded,
		)
	)
	var step_res: CameraHorizontalFollow.StepResult = follow.step(target_x, current_camera_x, delta)
	var cam_x: float = (
		follow.get_clamped_camera_x(step_res.camera_x) if world_bounded else step_res.camera_x
	)

	var base_camera_y: float = safe_viewport.y * 0.5
	var ground_offset_screen_y: float = safe_ground_y - base_camera_y
	var raw_camera_y: float = safe_ground_y - (ground_offset_screen_y * safe_scale)
	var cam_y: float = raw_camera_y
	if world_bounded:
		var min_cam_y: float = safe_min_y + visible_half.y
		var max_cam_y: float = maxf(min_cam_y, safe_max_y - visible_half.y)
		cam_y = clampf(raw_camera_y, min_cam_y, max_cam_y)

	var inv_scale: float = 1.0 / safe_scale
	var result: FramingResult = FramingResult.new()
	result.camera_position = Vector2(cam_x, cam_y)
	result.zoom = Vector2(inv_scale, inv_scale)
	result.visible_world_rect = Rect2(result.camera_position - visible_half, visible_size)
	result.scroll_active = step_res.scroll_active
	return result


func screen_to_world(
	screen_pos: Vector2,
	camera_position: Vector2,
	framing_scale: float,
) -> Vector2:
	var safe_viewport: Vector2 = _sanitize_viewport(viewport_size)
	var viewport_half: Vector2 = safe_viewport * 0.5
	var safe_screen: Vector2 = Vector2(
		screen_pos.x if _is_finite(screen_pos.x) else viewport_half.x,
		screen_pos.y if _is_finite(screen_pos.y) else viewport_half.y,
	)
	var safe_cam: Vector2 = Vector2(
		camera_position.x if _is_finite(camera_position.x) else viewport_half.x,
		camera_position.y if _is_finite(camera_position.y) else viewport_half.y,
	)
	var safe_scale: float = _sanitize_positive(framing_scale, 1.0)
	return safe_cam + (safe_screen - viewport_half) * safe_scale


static func _is_finite(value: float) -> bool:
	return not is_nan(value) and not is_inf(value)


static func _sanitize_positive(value: float, fallback: float) -> float:
	if _is_finite(value) and value > 0.0:
		return value
	return fallback


static func _sanitize_viewport(value: Vector2) -> Vector2:
	return Vector2(
		_sanitize_positive(value.x, DEFAULT_VIEWPORT_SIZE.x),
		_sanitize_positive(value.y, DEFAULT_VIEWPORT_SIZE.y),
	)
