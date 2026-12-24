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

## The cat artwork sits in the upper-middle of each 252 px tall cell, with its
## walk-cycle feet resting at y=200 px inside the frame (52 px of transparent
## padding below). Anchoring at the cell bottom would lift the cat off its
## ground shadow/hitbox, so the pivot is the visible foot baseline at the
## horizontal centre of the frame.
const FOOT_BASELINE_FRACTION: float = 200.0 / 252.0

## Short cross-fade window used when a cat lands and returns from JUMP/FALL to
## WALK, so the animation switch never snaps between frames.
const LANDING_BLEND_SEC: float = 0.18

## Preserved cat jump audio cue (hiss emitted on the existing leaper telegraph
## signal). Kept as constants so presentation tests can pin the exact effect.
const CAT_JUMP_AUDIO_PITCH: float = 1.15

const PASSIVE_PREY_MODULATE: Color = Color(0.85, 0.95, 1.0, 1.0)
const FARMER_TELEGRAPH_MODULATE: Color = Color(1.0, 0.55, 0.45, 1.0)
const FARMER_ATTACK_MODULATE: Color = Color(1.0, 0.35, 0.25, 1.0)


static func row_for_ground_entity(cycle_state: int) -> int:
	match cycle_state:
		TerrainEntityState.CycleState.ABDUCTING, TerrainEntityState.CycleState.FREE_FALL:
			return Row.FALL
		_:
			return Row.WALK


static func row_for_threat(phase: int) -> int:
	# Cats have no visual charge pose: TELEGRAPH keeps the patrol walk cycle and
	# the leap starts directly in the JUMP row once ATTACKING begins.
	if phase == ThreatState.Phase.ATTACKING:
		return Row.JUMP
	return Row.WALK


## Threat tint resolver. Leaper cats never receive a red charge/jump tint; the
## passive-prey tint and the farmer's aim/fire tint are preserved.
static func threat_modulate(threat_kind: int, phase: int) -> Color:
	if phase == ThreatState.Phase.PASSIVE_PREY:
		return PASSIVE_PREY_MODULATE
	if threat_kind == EntitySpeciesConfig.ThreatKind.RANGED_BURST:
		match phase:
			ThreatState.Phase.TELEGRAPH:
				return FARMER_TELEGRAPH_MODULATE
			ThreatState.Phase.ATTACKING:
				return FARMER_ATTACK_MODULATE
	return Color.WHITE


## Threat squash resolver. Leaper cats jump with their anchored sprite scale
## untouched; farmer telegraph/attack squash remains unchanged.
static func threat_scale(threat_kind: int, phase: int) -> Vector2:
	if threat_kind == EntitySpeciesConfig.ThreatKind.LEAPER:
		return Vector2.ONE
	match phase:
		ThreatState.Phase.TELEGRAPH:
			return Vector2(1.25, 0.72)
		ThreatState.Phase.ATTACKING:
			return Vector2(0.86, 1.22)
		_:
			return Vector2.ONE


static func is_landing_transition(previous_row: int, current_row: int) -> bool:
	if previous_row == current_row or current_row != Row.WALK:
		return false
	return previous_row == Row.JUMP or previous_row == Row.FALL


## Weight of the outgoing (JUMP/FALL) frame during the landing cross-fade.
## Starts at 1.0, decreases smoothly and reaches exactly 0.0 at LANDING_BLEND_SEC.
static func landing_blend_weight(elapsed_sec: float) -> float:
	if elapsed_sec <= 0.0:
		return 1.0
	if elapsed_sec >= LANDING_BLEND_SEC:
		return 0.0
	var t: float = elapsed_sec / LANDING_BLEND_SEC
	var smooth: float = t * t * (3.0 - (2.0 * t))
	return 1.0 - smooth


static func is_cat_jump_audio_kind(threat_kind: int) -> bool:
	return threat_kind == EntitySpeciesConfig.ThreatKind.LEAPER


static func frame_index(row: int, column: int) -> int:
	return (clampi(row, 0, ROWS - 1) * COLS) + clampi(column, 0, COLS - 1)


static func frame_rect(texture_size: Vector2, row: int, column: int) -> Rect2:
	var safe_row: int = clampi(row, 0, ROWS - 1)
	var safe_col: int = clampi(column, 0, COLS - 1)
	var frame_w: float = texture_size.x / float(COLS)
	var frame_h: float = texture_size.y / float(ROWS)
	return Rect2(frame_w * float(safe_col), frame_h * float(safe_row), frame_w, frame_h)


## Pixel position (relative to the frame's top-left corner) of the cat's
## ground contact point: horizontally centred, vertically on the foot baseline.
static func frame_pivot(texture_size: Vector2) -> Vector2:
	var frame: Rect2 = frame_rect(texture_size, 0, 0)
	return Vector2(frame.size.x * 0.5, frame.size.y * FOOT_BASELINE_FRACTION)


## `Sprite2D.offset` for `centered = false` so the frame pivot lands exactly on
## the holder origin (the entity position / ground contact point). Keeping this
## negative makes scale and horizontal flip operate around that pivot without
## shifting the sprite away from its shadow or hitbox.
static func sprite_offset(texture_size: Vector2) -> Vector2:
	return -frame_pivot(texture_size)
