extends GutTest

const EntityShadowHelper = preload("res://src/ui/incursion/entity_shadow_helper.gd")


func _make_cat_entity(id: StringName) -> TerrainEntityState:
	var entity: TerrainEntityState = TerrainEntityState.new()
	entity.entity_id = id
	entity.position = Vector2(300.0, 500.0)
	entity.ground_y = 500.0
	return entity


func _make_cat_threat(id: StringName) -> ThreatState:
	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	cfg.species_id = &"cat_garden"
	cfg.is_hostile_threat = true
	cfg.threat_kind = EntitySpeciesConfig.ThreatKind.LEAPER
	var threat: ThreatState = ThreatState.from_species_config(
		id, cfg, Vector2(300.0, 500.0), 500.0
	)
	return threat


func test_zone1_threat_cat_shadow_matches_zone2_passive_cat_shadow() -> void:
	var parent: Node2D = Node2D.new()
	add_child(parent)
	var threat_shadows: Dictionary = {}
	var entity_shadows: Dictionary = {}
	var threat: ThreatState = _make_cat_threat(&"threat_cat_garden_0")
	var passive_entity: TerrainEntityState = _make_cat_entity(&"cat_passive_0")
	EntityShadowHelper.sync_threat_shadow(threat_shadows, parent, threat, 100)
	EntityShadowHelper.sync_shadow(entity_shadows, parent, passive_entity, 100)

	var threat_shadow: Polygon2D = threat_shadows[&"threat_cat_garden_0"]
	var passive_shadow: Polygon2D = entity_shadows[&"cat_passive_0"]
	assert_eq(threat_shadow.polygon, passive_shadow.polygon)
	assert_eq(threat_shadow.position, passive_shadow.position)
	assert_eq(threat_shadow.scale, passive_shadow.scale)
	assert_eq(threat_shadow.color, passive_shadow.color)
	assert_eq(threat_shadow.z_index, passive_shadow.z_index)
	assert_true(threat_shadow.visible)
	parent.free()


func test_zone1_threat_cat_shadow_stays_on_ground_and_fades_while_jumping() -> void:
	var parent: Node2D = Node2D.new()
	add_child(parent)
	var shadows: Dictionary = {}
	var threat: ThreatState = _make_cat_threat(&"threat_cat_jump")
	threat.position = Vector2(340.0, 380.0)
	threat.ground_y = 500.0
	EntityShadowHelper.sync_threat_shadow(shadows, parent, threat, 100)
	var shadow: Polygon2D = shadows[&"threat_cat_jump"]
	assert_eq(shadow.position, Vector2(340.0, 500.0))
	assert_lt(shadow.scale.x, 1.0)
	assert_lt(shadow.color.a, EntityShadowHelper.BASE_ALPHA)
	parent.free()
