class_name ChickenSpriteSheet
extends RefCounted

## Pure mapping/geometry helper for the `chicken_farm.png` spritesheet.
##
## The sheet is a 3-row x 7-column grid (21 frames, 1344x756 -> 192x252 cells):
## Row 0: ground walk cycle
## Row 1: startled / liftoff flap
## Row 2: panic flap while abducting or falling

enum Row {
	WALK = 0,
	ALERT = 1,
	PANIC = 2,
}

const ROWS: int = 3
const COLS: int = 7
const FRAME_COUNT: int = ROWS * COLS
const FOOT_BASELINE_FRACTION: float = 216.0 / 252.0


static func row_for_ground_entity(cycle_state: int) -> int:
	match cycle_state:
		TerrainEntityState.CycleState.ABDUCTING, TerrainEntityState.CycleState.FREE_FALL:
			return Row.PANIC
		_:
			return Row.WALK


static func frame_rect(tex_size: Vector2, row: int, column: int) -> Rect2:
	var frame_w: float = tex_size.x / float(COLS)
	var frame_h: float = tex_size.y / float(ROWS)
	var safe_row: int = clampi(row, 0, ROWS - 1)
	var safe_col: int = posmod(column, COLS)
	return Rect2(
		Vector2(float(safe_col) * frame_w, float(safe_row) * frame_h), Vector2(frame_w, frame_h)
	)


static func sprite_offset(tex_size: Vector2) -> Vector2:
	var frame_w: float = tex_size.x / float(COLS)
	var frame_h: float = tex_size.y / float(ROWS)
	return Vector2(-frame_w * 0.5, -frame_h * FOOT_BASELINE_FRACTION)
