class_name HorizontalTiler
extends RefCounted

## Pure horizontal infinite-tiling math for the visual layers (FR-015).
##
## Computes the world-space `x` positions of the tile copies needed to cover the
## visible `[camera_x - half_view, camera_x + half_view]` range without gaps,
## applying a parallax offset `factor * (camera_x - base_x)` (wrapped into
## `[0, tile_width)`). A factor of `0.0` yields world-anchored layers (sky and
## ground); a factor in `(0, 1)` yields parallax layers (far horizon, midground).

const DEFAULT_TILE_WIDTH: float = 3840.0
const DEFAULT_HALF_VIEW: float = 960.0

var tile_width: float = DEFAULT_TILE_WIDTH


func _init(p_tile_width: float = DEFAULT_TILE_WIDTH) -> void:
	tile_width = _sanitize_positive(p_tile_width, DEFAULT_TILE_WIDTH)


func wrap_offset(scroll: float) -> float:
	if not _is_finite(scroll):
		return 0.0
	return fposmod(scroll, tile_width)


func tile_positions(
	factor: float, camera_x: float, base_x: float, half_view: float
) -> Array[float]:
	var safe_factor: float = factor if _is_finite(factor) else 0.0
	var safe_camera: float = camera_x if _is_finite(camera_x) else 0.0
	var safe_base: float = base_x if _is_finite(base_x) else 0.0
	var safe_half: float = (
		half_view if _is_finite(half_view) and half_view > 0.0 else DEFAULT_HALF_VIEW
	)
	var offset: float = wrap_offset(safe_factor * (safe_camera - safe_base))
	var view_min: float = safe_camera - safe_half
	var view_max: float = safe_camera + safe_half
	var k_min: int = floori((view_min - offset) / tile_width) - 1
	var k_max: int = ceili((view_max - offset) / tile_width) + 1
	var positions: Array[float] = []
	for k: int in range(k_min, k_max + 1):
		positions.append(offset + float(k) * tile_width)
	return positions


func tile_positions_for_framing(
	factor: float,
	camera_x: float,
	base_x: float,
	viewport_width: float,
	framing_scale: float,
) -> Array[float]:
	var safe_viewport_width: float = _sanitize_positive(viewport_width, DEFAULT_HALF_VIEW * 2.0)
	var safe_scale: float = _sanitize_positive(framing_scale, 1.0)
	var half_view: float = (safe_viewport_width * 0.5) * safe_scale
	return tile_positions(factor, camera_x, base_x, half_view)


static func _is_finite(value: float) -> bool:
	return not is_nan(value) and not is_inf(value)


static func _sanitize_positive(value: float, fallback: float) -> float:
	if _is_finite(value) and value > 0.0:
		return value
	return fallback
