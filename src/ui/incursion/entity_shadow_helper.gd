extends RefCounted

const SHADOW_SEGMENTS: int = 16
const ALTITUDE_SPAN_PX: float = 360.0
const MIN_SCALE: float = 0.28
const BASE_ALPHA: float = 0.52
const MIN_ALPHA: float = 0.18
const SHADOW_RGB: Color = Color(0.05, 0.07, 0.09, 1.0)


const CAT_RADII: Vector2 = Vector2(18.0, 6.0)


static func sync_shadow(
	shadows: Dictionary,
	parent: Node2D,
	entity: TerrainEntityState,
	y_sort_base_z: int,
) -> void:
	var shadow: Polygon2D = _get_or_create_shadow(
		shadows, parent, entity.entity_id, _radii_for_entity(entity)
	)
	_sync_shadow_pose(
		shadow, entity.is_active, entity.position, entity.ground_y, y_sort_base_z
	)


## Hostile cats are ThreatState instances in Zone 1 (transient prey cats use
## `sync_shadow`), so they need the same ground-projected oval shared with the
## Zone 2 passive cat shadow.
static func sync_threat_shadow(
	shadows: Dictionary,
	parent: Node2D,
	threat: ThreatState,
	y_sort_base_z: int,
) -> void:
	var shadow: Polygon2D = _get_or_create_shadow(
		shadows, parent, threat.threat_id, CAT_RADII
	)
	_sync_shadow_pose(shadow, true, threat.position, threat.ground_y, y_sort_base_z)


static func _sync_shadow_pose(
	shadow: Polygon2D,
	is_visible: bool,
	world_position: Vector2,
	ground_y: float,
	y_sort_base_z: int,
) -> void:
	shadow.visible = is_visible
	if not is_visible:
		return
	var altitude: float = maxf(ground_y - world_position.y, 0.0)
	var altitude_norm: float = clampf(altitude / ALTITUDE_SPAN_PX, 0.0, 1.0)
	var scale_factor: float = lerpf(1.0, MIN_SCALE, altitude_norm)
	var alpha: float = lerpf(BASE_ALPHA, MIN_ALPHA, altitude_norm)
	shadow.position = Vector2(world_position.x, ground_y)
	shadow.scale = Vector2(scale_factor, scale_factor)
	shadow.color = Color(SHADOW_RGB.r, SHADOW_RGB.g, SHADOW_RGB.b, alpha)
	shadow.z_index = y_sort_base_z + int(ground_y) - 2


static func _get_or_create_shadow(
	shadows: Dictionary,
	parent: Node2D,
	id: StringName,
	radii: Vector2,
) -> Polygon2D:
	var existing: Variant = shadows.get(id)
	if existing is Polygon2D:
		return existing
	var poly: Polygon2D = Polygon2D.new()
	poly.name = "%s_Shadow" % String(id)
	poly.polygon = _build_oval_polygon(radii)
	poly.color = Color(SHADOW_RGB.r, SHADOW_RGB.g, SHADOW_RGB.b, BASE_ALPHA)
	parent.add_child(poly)
	shadows[id] = poly
	return poly


static func _radii_for_entity(entity: TerrainEntityState) -> Vector2:
	var id_str: String = String(entity.entity_id)
	if id_str.begins_with("cow"):
		return Vector2(42.0, 13.0)
	if id_str.begins_with("boulder"):
		return Vector2(38.0, 12.0)
	if id_str.begins_with("ant"):
		return Vector2(20.0, 7.0)
	return CAT_RADII


static func _build_oval_polygon(radii: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(SHADOW_SEGMENTS):
		var angle: float = (TAU * float(i)) / float(SHADOW_SEGMENTS)
		@warning_ignore("return_value_discarded")
		points.append(Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	return points
