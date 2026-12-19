class_name TerrainEntityState
extends RefCounted

enum CycleState {
	GROUND_PATROL = 0,
	ABDUCTING = 1,
	FREE_FALL = 2,
	PROCESSED = 3,
	PURGED = 4,
}

var entity_id: StringName = &""
var config: EntitySpeciesConfig = EntitySpeciesConfig.new()
var is_active: bool = true
var cycle_state: CycleState = CycleState.GROUND_PATROL
var position: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO
var patrol_min_x: float = 96.0
var patrol_max_x: float = 1824.0
var patrol_dir: float = 1.0
var ground_y: float = 820.0
var is_overloaded: bool = false
var overload_shake_phase: float = 0.0
var panic_phase_rad: float = 0.0
var visual_rotation_rad: float = 0.0
var visual_scale: Vector2 = Vector2.ONE
var active_voice_slot: int = -1
var active_tension_slot: int = -1
var origin_scale_tier: int = 1
var is_residual: bool = false
var residual_visual_ratio: float = 1.0


func reset(
	p_entity_id: StringName,
	p_config: EntitySpeciesConfig,
	p_position: Vector2,
	p_ground_y: float = 820.0,
	p_patrol_min_x: float = 96.0,
	p_patrol_max_x: float = 1824.0,
	p_patrol_dir: float = 1.0
) -> void:
	entity_id = p_entity_id
	config = p_config if p_config != null else EntitySpeciesConfig.new()
	is_active = true
	cycle_state = CycleState.GROUND_PATROL
	ground_y = p_ground_y if _is_finite(p_ground_y) else 820.0

	var safe_min_x: float = p_patrol_min_x if _is_finite(p_patrol_min_x) else 96.0
	var safe_max_x: float = p_patrol_max_x if _is_finite(p_patrol_max_x) else 1824.0
	patrol_min_x = minf(safe_min_x, safe_max_x)
	patrol_max_x = maxf(safe_min_x, safe_max_x)
	patrol_dir = -1.0 if p_patrol_dir < 0.0 else 1.0

	var safe_x: float = p_position.x if _is_finite(p_position.x) else patrol_min_x
	var safe_y: float = p_position.y if _is_finite(p_position.y) else ground_y
	position = Vector2(safe_x, minf(safe_y, ground_y))
	velocity = Vector2.ZERO
	is_overloaded = false
	overload_shake_phase = 0.0
	panic_phase_rad = 0.0
	visual_rotation_rad = 0.0
	visual_scale = Vector2.ONE
	active_voice_slot = -1
	active_tension_slot = -1
	origin_scale_tier = 1
	is_residual = false
	residual_visual_ratio = 1.0


func effective_visual_size() -> Vector2:
	var base_size: Vector2 = config.visual_size if config != null else Vector2.ZERO
	return base_size * _sanitized_visual_ratio()


func effective_visual_scale() -> Vector2:
	return visual_scale * _sanitized_visual_ratio()


func is_inorganic() -> bool:
	return config != null and config.kind == EntitySpeciesConfig.EntityKind.INORGANIC


func _sanitized_visual_ratio() -> float:
	if _is_finite(residual_visual_ratio) and residual_visual_ratio > 0.0:
		return clampf(residual_visual_ratio, 0.0, 1.0)
	return 1.0


static func _is_finite(value: float) -> bool:
	return not is_nan(value) and not is_inf(value)
