class_name CatSpriteSheet
extends RefCounted

## Pure mapping/geometry helper for the `cat_placeholder.png` spritesheet.
##
## The sheet is a single 3-row x 10-column grid (30 frames). Rows map to cat
## animation states; columns are the frames within each row. Rendering lives in
## `IncursionZone1`; this class only computes rows, frame indices and regions so
## the state->row/frame mapping stays deterministic and headless-testable.

enum Row {
	WALK = 0,
	JUMP = 1,
	FALL = 2,
}

const ROWS: int = 3
const COLS: int = 10
const FRAME_COUNT: int = ROWS * COLS

## `cat_placeholder.png` has no dedicated attack row. The leap (`JUMP`) row is
## the documented fallback for attack/telegraph poses. Swap to a dedicated row
## here once the sheet gains an attack strip.
const ATTACK_ROW_FALLBACK: int = Row.JUMP


static func row_for_ground_entity(cycle_state: int) -> int:
	match cycle_state:
		TerrainEntityState.CycleState.ABDUCTING, TerrainEntityState.CycleState.FREE_FALL:
			return Row.FALL
		_:
			return Row.WALK


static func row_for_threat(phase: int) -> int:
	match phase:
		ThreatState.Phase.ATTACKING:
			return Row.JUMP
		ThreatState.Phase.TELEGRAPH:
			return ATTACK_ROW_FALLBACK
		_:
			return Row.WALK


static func frame_index(row: int, column: int) -> int:
	return (clampi(row, 0, ROWS - 1) * COLS) + clampi(column, 0, COLS - 1)


static func frame_rect(texture_size: Vector2, row: int, column: int) -> Rect2:
	var safe_row: int = clampi(row, 0, ROWS - 1)
	var safe_col: int = clampi(column, 0, COLS - 1)
	var frame_w: float = texture_size.x / float(COLS)
	var frame_h: float = texture_size.y / float(ROWS)
	return Rect2(frame_w * float(safe_col), frame_h * float(safe_row), frame_w, frame_h)
