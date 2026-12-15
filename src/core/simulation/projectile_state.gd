class_name ProjectileState
extends RefCounted

const DEFAULT_PROJECTILE_ID: StringName = &"pellet"
const DEFAULT_DAMAGE_PERCENT: float = 15.0
const DEFAULT_LIFETIME: float = 3.0

var projectile_id: StringName = DEFAULT_PROJECTILE_ID
var position: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO
var damage_percent: float = DEFAULT_DAMAGE_PERCENT
var remaining_lifetime: float = DEFAULT_LIFETIME
var is_active: bool = true


func sanitize() -> void:
	if projectile_id == &"":
		projectile_id = DEFAULT_PROJECTILE_ID
	damage_percent = clampf(_sanitize_non_negative(damage_percent), 0.0, 100.0)
	remaining_lifetime = _sanitize_non_negative(remaining_lifetime)
	if remaining_lifetime <= 0.0:
		is_active = false


func deactivate() -> void:
	is_active = false
	remaining_lifetime = 0.0


static func _sanitize_non_negative(value: float) -> float:
	if is_nan(value) or is_inf(value) or value < 0.0:
		return 0.0
	return value
