extends GutTest

const ZONE_SCENE: PackedScene = preload("res://src/ui/incursion/IncursionZone1.tscn")
const ZONE_SCRIPT: Script = preload("res://src/ui/incursion/incursion_zone_1.gd")

var _zone: Node2D = null


func before_each() -> void:
	_zone = ZONE_SCENE.instantiate() as Node2D
	add_child(_zone)
	_zone.set_process(false)
	_zone.set_process_unhandled_input(false)
	_zone.set_process_input(false)


func after_each() -> void:
	if _zone != null:
		remove_child(_zone)
		_zone.free()
		_zone = null


func test_gameplay_containers_do_not_offset_y_sort_z_index() -> void:
	var ground_entities: Node2D = _zone.get_node("%GroundEntities") as Node2D
	var threat_layer: Node2D = _zone.get_node("%ThreatLayer") as Node2D
	var projectile_layer: Node2D = _zone.get_node("%ProjectileLayer") as Node2D
	var shadow_ring_layer: Node2D = _zone.get_node("ShadowAndRingLayer") as Node2D
	assert_eq(ground_entities.z_index, 0, "GroundEntities must not offset the Y-sort index")
	assert_eq(threat_layer.z_index, 0, "ThreatLayer must not offset the Y-sort index")
	assert_eq(projectile_layer.z_index, 0, "ProjectileLayer must not offset the Y-sort index")
	assert_eq(shadow_ring_layer.z_index, 0, "ShadowAndRingLayer must not offset the Y-sort index")


func test_absorbed_entity_renders_behind_ufo_hull() -> void:
	var ground_entities: Node2D = _zone.get_node("%GroundEntities") as Node2D
	var ufo_node: Node2D = _zone.get_node("%UfoNode") as Node2D
	# Simulate the front-depth-lane holder that _sync_ground_entities creates
	# (z_index = Y_SORT_BASE_Z_INDEX + ground_y).
	var holder: Node2D = Node2D.new()
	holder.z_index = 100 + 760
	ground_entities.add_child(holder)
	# The UFO hull is anchored two Y-sort slots above the ground shadow.
	ufo_node.z_index = 100 + 760 + 2
	assert_lt(
		ground_entities.z_index + holder.z_index,
		ufo_node.z_index,
		"Absorbed entity must render behind the UFO hull"
	)


func test_hatch_particles_emit_blood_color_on_consumption() -> void:
	var hatch: CPUParticles2D = _zone.get_node("%HatchParticles") as CPUParticles2D
	assert_not_null(hatch)
	_zone.call("_trigger_hatch_particles", true)
	assert_true(hatch.emitting, "Gore-enabled consumption must emit hatch particles")
	assert_eq(hatch.color, ZONE_SCRIPT.GORE_RED_COLOR, "Gore blood must be cartoon red")
	_zone.call("_trigger_hatch_particles", false)
	assert_eq(hatch.color, ZONE_SCRIPT.NON_GORE_GREEN_COLOR, "Non-gore fluid must be alien green")


func test_hatch_particles_anchor_to_scaled_lower_hatch() -> void:
	var hatch: CPUParticles2D = _zone.get_node("%HatchParticles") as CPUParticles2D
	var beam: TractorBeamState = TractorBeamState.new()
	beam.apply_scale_factors(
		1.5, 1.0, 1.0, 1.0, TractorBeamState.DEFAULT_EFFECTIVE_WIDTH, 80.0, 820.0
	)
	_zone.call("_sync_hatch_particles", beam)
	assert_eq(
		hatch.position,
		beam.hatch_local_offset,
		"Blood/particle origin must track the scaled lower hatch offset"
	)
	assert_ne(
		hatch.position,
		TractorBeamState.DEFAULT_HATCH_LOCAL_OFFSET,
		"Blood origin must not stay pinned to the unscaled (0,24) hatch offset"
	)


func test_hatch_particles_reset_to_base_offset_without_beam() -> void:
	var hatch: CPUParticles2D = _zone.get_node("%HatchParticles") as CPUParticles2D
	_zone.call("_sync_hatch_particles", null)
	assert_eq(
		hatch.position,
		TractorBeamState.DEFAULT_HATCH_LOCAL_OFFSET,
		"Without a beam the hatch particles fall back to the base lower-hatch offset"
	)


func test_abducting_entity_z_index_stays_behind_ufo_hull() -> void:
	var ufo_node: Node2D = _zone.get_node("%UfoNode") as Node2D
	ufo_node.z_index = 922
	var entity: TerrainEntityState = TerrainEntityState.new()
	entity.reset(&"ant_front", null, Vector2(960.0, 820.0), 920.0, 800.0, 1100.0, 1.0)
	entity.cycle_state = TerrainEntityState.CycleState.ABDUCTING
	var abduct_z: int = int(_zone.call("_entity_z_index", entity))
	assert_lt(
		abduct_z,
		ufo_node.z_index,
		"Abducting entity must render behind the UFO hull regardless of its depth lane"
	)
	entity.cycle_state = TerrainEntityState.CycleState.GROUND_PATROL
	var ground_z: int = int(_zone.call("_entity_z_index", entity))
	assert_eq(
		ground_z,
		int(ZONE_SCRIPT.Y_SORT_BASE_Z_INDEX) + int(entity.ground_y),
		"Grounded entity keeps its depth-lane Y-sort index"
	)


func test_free_fall_airborne_entity_z_index_stays_behind_ufo_hull() -> void:
	var ufo_node: Node2D = _zone.get_node("%UfoNode") as Node2D
	ufo_node.z_index = 862
	var entity: TerrainEntityState = TerrainEntityState.new()
	entity.reset(&"cow_front", null, Vector2(960.0, 560.0), 920.0, 800.0, 1100.0, 1.0)
	entity.cycle_state = TerrainEntityState.CycleState.FREE_FALL
	var fall_z: int = int(_zone.call("_entity_z_index", entity))
	assert_lt(
		fall_z,
		ufo_node.z_index,
		"Airborne FREE_FALL entity must stay behind UFO hull even from a front depth lane"
	)
