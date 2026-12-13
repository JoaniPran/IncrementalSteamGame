extends RefCounted

const SHADOW_SEGMENTS: int = 16
const ALTITUDE_SPAN_PX: float = 360.0
const MIN_SCALE: float = 0.28
const BASE_ALPHA: float = 0.52
const MIN_ALPHA: float = 0.18
const SHADOW_RGB: Color = Color(0.05, 0.07, 0.09, 1.0)


static func sync_shadow(
	shadows: Dictionary,
	parent: Node2D,
	entity: TerrainEntityState,
	y_sort_base_z: int,
) -> void:
	var shadow: Polygon2D = _get_or_create_shadow(shadows, parent, entity)
	shadow.visible = entity.is_active
	if not entity.is_active:
		return
	var altitude: float = maxf(entity.ground_y - entity.position.y, 0.0)
	var altitude_norm: float = clampf(altitude / ALTITUDE_SPAN_PX, 0.0, 1.0)
	var scale_factor: float = lerpf(1.0, MIN_SCALE, altitude_norm)
	var alpha: float = lerpf(BASE_ALPHA, MIN_ALPHA, altitude_norm)
	shadow.position = Vector2(entity.position.x, entity.ground_y)
	shadow.scale = Vector2(scale_factor, scale_factor)
	shadow.color = Color(SHADOW_RGB.r, SHADOW_RGB.g, SHADOW_RGB.b, alpha)
	shadow.z_index = y_sort_base_z + int(entity.ground_y) - 2


static func _get_or_create_shadow(
	shadows: Dictionary,
	parent: Node2D,
	entity: TerrainEntityState,
) -> Polygon2D:
	var existing: Variant = shadows.get(entity.entity_id)
	if existing is Polygon2D:
		return existing
	var poly: Polygon2D = Polygon2D.new()
	poly.name = "%s_Shadow" % String(entity.entity_id)
	poly.polygon = _build_oval_polygon(_radii_for_entity(entity))
	poly.color = Color(SHADOW_RGB.r, SHADOW_RGB.g, SHADOW_RGB.b, BASE_ALPHA)
	parent.add_child(poly)
	shadows[entity.entity_id] = poly
	return poly


static func _radii_for_entity(entity: TerrainEntityState) -> Vector2:
	var id_str: String = String(entity.entity_id)
	if id_str.begins_with("cow"):
		return Vector2(42.0, 13.0)
	if id_str.begins_with("boulder"):
		return Vector2(38.0, 12.0)
	if id_str.begins_with("ant"):
		return Vector2(20.0, 7.0)
	return Vector2(18.0, 6.0)


static func _build_oval_polygon(radii: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(SHADOW_SEGMENTS):
		var angle: float = (TAU * float(i)) / float(SHADOW_SEGMENTS)
		@warning_ignore("return_value_discarded")
		points.append(Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	return points
