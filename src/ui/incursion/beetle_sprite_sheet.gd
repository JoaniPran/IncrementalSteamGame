class_name BeetleSpriteSheet
extends RefCounted

## Pure mapping/geometry helper for the `beetle_garden.png` spritesheet.
##
## The sheet is a 2-row x 4-column grid (8 walk-cycle frames, 1344x756 -> 336x378 cells).

const ROWS: int = 2
const COLS: int = 4
const FRAME_COUNT: int = ROWS * COLS
const FOOT_BASELINE_FRACTION: float = 330.0 / 378.0


static func frame_rect(tex_size: Vector2, frame_index: int) -> Rect2:
	var frame_w: float = tex_size.x / float(COLS)
	var frame_h: float = tex_size.y / float(ROWS)
	var safe_idx: int = posmod(frame_index, FRAME_COUNT)
	var row: int = safe_idx / COLS
	var col: int = safe_idx % COLS
	return Rect2(Vector2(float(col) * frame_w, float(row) * frame_h), Vector2(frame_w, frame_h))


static func sprite_offset(tex_size: Vector2) -> Vector2:
	var frame_w: float = tex_size.x / float(COLS)
	var frame_h: float = tex_size.y / float(ROWS)
	return Vector2(-frame_w * 0.5, -frame_h * FOOT_BASELINE_FRACTION)
