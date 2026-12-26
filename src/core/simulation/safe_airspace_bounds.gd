class_name SafeAirspaceBounds
extends RefCounted

const DEFAULT_VIEWPORT_SIZE: Vector2 = Vector2(1920.0, 1080.0)
const DEFAULT_GROUND_Y: float = 820.0
const DEFAULT_HORIZONTAL_MARGIN: float = 96.0
const DEFAULT_TOP_MARGIN: float = 80.0
const DEFAULT_MIN_ALTITUDE_ABOVE_GROUND: float = 160.0

var min_x: float = 96.0
var max_x: float = 1824.0
var min_y: float = 80.0
var max_y: float = 660.0
var ground_y: float = 820.0
var horizontal_bounded: bool = true


func _init(
	p_min_x: float = 96.0,
	p_max_x: float = 1824.0,
	p_min_y: float = 80.0,
	p_max_y: float = 660.0,
	p_ground_y: float = DEFAULT_GROUND_Y,
	p_horizontal_bounded: bool = true,
) -> void:
	var safe_ground_y: float = p_ground_y if _is_finite(p_ground_y) else DEFAULT_GROUND_Y
	var safe_min_x: float = p_min_x if _is_finite(p_min_x) else DEFAULT_HORIZONTAL_MARGIN
	var safe_max_x: float = (
		p_max_x if _is_finite(p_max_x) else DEFAULT_VIEWPORT_SIZE.x - DEFAULT_HORIZONTAL_MARGIN
	)
	var safe_min_y: float = p_min_y if _is_finite(p_min_y) else DEFAULT_TOP_MARGIN
	var safe_max_y: float = (
		p_max_y if _is_finite(p_max_y) else safe_ground_y - DEFAULT_MIN_ALTITUDE_ABOVE_GROUND
	)

	if safe_min_x >= safe_max_x:
		var mid_x: float = (safe_min_x + safe_max_x) * 0.5
		safe_min_x = mid_x - 1.0
		safe_max_x = mid_x + 1.0

	if safe_max_y >= safe_ground_y:
		safe_max_y = safe_ground_y - 1.0

	if safe_min_y >= safe_max_y:
		safe_min_y = safe_max_y - 1.0

	min_x = safe_min_x
	max_x = safe_max_x
	min_y = safe_min_y
	max_y = safe_max_y
	ground_y = safe_ground_y
	horizontal_bounded = p_horizontal_bounded


## Computes navigable airspace bounds scaled proportionally by framing_scale and ufo_visual_scale.
## Spec: specs/008-dynamic-camera-ufo-scaling/data-model.md
## (SafeAirspaceBounds.min_x, SafeAirspaceBounds.max_x, SafeAirspaceBounds.min_y,
## SafeAirspaceBounds.max_y, SafeAirspaceBounds.ground_y).
static func from_viewport(
	viewport_size: Vector2 = DEFAULT_VIEWPORT_SIZE,
	framing_scale: float = 1.0,
	p_ground_y: float = DEFAULT_GROUND_Y,
	horizontal_margin: float = DEFAULT_HORIZONTAL_MARGIN,
	top_margin: float = DEFAULT_TOP_MARGIN,
	min_altitude_above_ground: float = DEFAULT_MIN_ALTITUDE_ABOVE_GROUND,
	horizontal_bounded: bool = true,
	ufo_visual_scale: float = 1.0,
	camera_center_x: float = NAN,
) -> SafeAirspaceBounds:
	var safe_viewport: Vector2 = viewport_size
	if (
		not _is_finite(safe_viewport.x)
		or not _is_finite(safe_viewport.y)
		or safe_viewport.x <= 0.0
		or safe_viewport.y <= 0.0
	):
		safe_viewport = DEFAULT_VIEWPORT_SIZE

	var safe_scale: float = framing_scale
	if not _is_finite(safe_scale) or safe_scale <= 0.0:
		safe_scale = 1.0

	var safe_ufo_scale: float = ufo_visual_scale
	if not _is_finite(safe_ufo_scale) or safe_ufo_scale <= 0.0:
		safe_ufo_scale = 1.0

	var safe_ground: float = p_ground_y if _is_finite(p_ground_y) else DEFAULT_GROUND_Y
	var safe_h_margin: float = (
		maxf(horizontal_margin, 0.0) if _is_finite(horizontal_margin) else DEFAULT_HORIZONTAL_MARGIN
	)
	var safe_top_margin: float = (
		maxf(top_margin, 0.0) if _is_finite(top_margin) else DEFAULT_TOP_MARGIN
	)
	var safe_min_alt: float = (
		maxf(min_altitude_above_ground, 1.0)
		if _is_finite(min_altitude_above_ground)
		else DEFAULT_MIN_ALTITUDE_ABOVE_GROUND
	)

	var visible_size: Vector2 = safe_viewport * safe_scale
	var center_x: float = camera_center_x if _is_finite(camera_center_x) else safe_viewport.x * 0.5
	var half_visible_w: float = visible_size.x * 0.5
	var scaled_h_margin: float = safe_h_margin * safe_scale
	var scaled_top_margin: float = safe_top_margin * safe_scale

	var new_min_x: float = center_x - half_visible_w + scaled_h_margin
	var new_max_x: float = center_x + half_visible_w - scaled_h_margin
	var new_max_y: float = safe_ground - (safe_min_alt * safe_ufo_scale)
	var ground_ratio: float = safe_ground / safe_viewport.y
	var visible_top: float = safe_ground - visible_size.y * ground_ratio
	var new_min_y: float = visible_top + scaled_top_margin

	return SafeAirspaceBounds.new(
		new_min_x, new_max_x, new_min_y, new_max_y, safe_ground, horizontal_bounded
	)


func get_safe_center() -> Vector2:
	return Vector2((min_x + max_x) * 0.5, (min_y + max_y) * 0.5)


func clamp_position(pos: Vector2) -> Vector2:
	if not _is_finite(pos.x) or not _is_finite(pos.y):
		return get_safe_center()
	var clamped_x: float = clampf(pos.x, min_x, max_x) if horizontal_bounded else pos.x
	return Vector2(clamped_x, clampf(pos.y, min_y, max_y))


func contains(pos: Vector2) -> bool:
	if not _is_finite(pos.x) or not _is_finite(pos.y):
		return false
	if not horizontal_bounded:
		return pos.y >= min_y and pos.y <= max_y
	return pos.x >= min_x and pos.x <= max_x and pos.y >= min_y and pos.y <= max_y


static func _is_finite(value: float) -> bool:
	return not is_nan(value) and not is_inf(value)
