extends GutTest


func _make_zone_1() -> ZoneDefinition:
	return load("res://src/data/zones/zone_1_micro_garden.tres") as ZoneDefinition


func _make_zone_2() -> ZoneDefinition:
	return load("res://src/data/zones/zone_2_farm.tres") as ZoneDefinition


func _make_incursion() -> IncursionSession:
	return IncursionSession.create_zone_1()


func _make_spawner(zone_def: ZoneDefinition, seed_val: int = 12345) -> PreySpawner:
	var spawner: PreySpawner = PreySpawner.new()
	add_child_autofree(spawner)
	var lanes: Array[float] = [600.0, 680.0, 760.0, 840.0, 920.0]
	spawner.configure(zone_def, 80.0, 3760.0, 560.0, 960.0, lanes, seed_val)
	return spawner


func test_populate_initial_places_visible_biomass_and_scrap_at_frame_0() -> void:
	var zone_1: ZoneDefinition = _make_zone_1()
	var incursion: IncursionSession = _make_incursion()
	var spawner: PreySpawner = _make_spawner(zone_1, 101)

	var camera_x: float = 960.0
	var visible_half_w: float = 960.0
	var spawned: int = spawner.populate_initial(incursion, camera_x, visible_half_w)
	assert_eq(spawned, zone_1.target_active_prey)

	var visible_organic: int = 0
	var visible_scrap: int = 0
	var total_organic: int = 0
	var total_scrap: int = 0
	for entity: TerrainEntityState in incursion.abduction_controller.entities:
		assert_gte(entity.position.x, 80.0)
		assert_lte(entity.position.x, 3760.0)
		assert_gte(entity.ground_y, 560.0)
		assert_lte(entity.ground_y, 960.0)
		var in_frame: bool = absf(entity.position.x - camera_x) <= visible_half_w
		if entity.is_inorganic():
			total_scrap += 1
			if in_frame:
				visible_scrap += 1
		else:
			total_organic += 1
			if in_frame:
				visible_organic += 1

	assert_eq(total_organic, zone_1.target_active_prey)
	assert_gte(total_scrap, zone_1.min_active_scrap)
	assert_gte(visible_organic, zone_1.cluster_size_min * 2)
	assert_gte(visible_scrap, 1)


func test_cluster_members_respect_minimum_separation() -> void:
	var zone_2: ZoneDefinition = _make_zone_2()
	var incursion: IncursionSession = _make_incursion()
	var spawner: PreySpawner = _make_spawner(zone_2, 404)

	var spawned: int = spawner.populate_initial(incursion, 1200.0, 960.0)
	assert_eq(spawned, zone_2.target_active_prey)

	# First cluster members must be separated by at least cluster_min_separation_px.
	var first_cluster_xs: Array[float] = []
	for entity: TerrainEntityState in incursion.abduction_controller.entities:
		if not entity.is_inorganic() and first_cluster_xs.size() < zone_2.cluster_size_min:
			first_cluster_xs.append(entity.position.x)
	first_cluster_xs.sort()
	for i: int in range(1, first_cluster_xs.size()):
		assert_gte(
			first_cluster_xs[i] - first_cluster_xs[i - 1], zone_2.cluster_min_separation_px - 0.01
		)


func test_scrap_quota_replenishes_independently_of_biomass_target() -> void:
	var zone_1: ZoneDefinition = _make_zone_1()
	var incursion: IncursionSession = _make_incursion()
	var spawner: PreySpawner = _make_spawner(zone_1, 202)
	@warning_ignore("return_value_discarded")
	spawner.populate_initial(incursion, 960.0, 960.0)

	# Remove all inorganic entities while keeping Biomass at full target_active_prey.
	var only_organic: Array[TerrainEntityState] = []
	for entity: TerrainEntityState in incursion.abduction_controller.entities:
		if not entity.is_inorganic():
			only_organic.append(entity)
	incursion.abduction_controller.entities = only_organic

	var stats: Dictionary = spawner.step(incursion, 960.0, 600.0, 1.0, 0.1)
	@warning_ignore("unsafe_cast")
	var scrap_spawned: int = stats.get("scrap_spawned", 0) as int
	assert_eq(scrap_spawned, zone_1.min_active_scrap)

	var active_scrap: int = 0
	for entity: TerrainEntityState in incursion.abduction_controller.entities:
		if entity.is_inorganic():
			active_scrap += 1
	assert_eq(active_scrap, zone_1.min_active_scrap)


func test_step_recycles_offscreen_patrol_prey_and_respawns_clusters_offscreen() -> void:
	var zone_1: ZoneDefinition = _make_zone_1()
	var incursion: IncursionSession = _make_incursion()
	var spawner: PreySpawner = _make_spawner(zone_1, 205)
	var initial_count: int = spawner.populate_initial(incursion, 960.0, 960.0)
	assert_eq(initial_count, zone_1.target_active_prey)

	# Mark first organic entity as ABDUCTING so it is never recycled.
	var abducting_entity: TerrainEntityState = null
	for entity: TerrainEntityState in incursion.abduction_controller.entities:
		if not entity.is_inorganic():
			abducting_entity = entity
			break
	assert_not_null(abducting_entity)
	abducting_entity.position.x = 200.0
	abducting_entity.cycle_state = TerrainEntityState.CycleState.ABDUCTING

	var camera_x: float = 2800.0
	var visible_half_w: float = 600.0
	var stats: Dictionary = spawner.step(incursion, camera_x, visible_half_w, 1.0, 0.1)
	@warning_ignore("unsafe_cast")
	var recycled: int = stats.get("recycled", 0) as int
	@warning_ignore("unsafe_cast")
	var spawned: int = stats.get("spawned", 0) as int

	assert_gt(recycled, 0)
	assert_gt(spawned, 0)
	assert_true(incursion.abduction_controller.entities.has(abducting_entity))

	var organic_count: int = 0
	for entity: TerrainEntityState in incursion.abduction_controller.entities:
		if not entity.is_inorganic():
			organic_count += 1
	assert_eq(organic_count, zone_1.target_active_prey)

	var safe_left: float = camera_x - visible_half_w - zone_1.offscreen_spawn_margin_px
	var safe_right: float = camera_x + visible_half_w + zone_1.offscreen_spawn_margin_px
	var checked_new: int = 0
	for entity: TerrainEntityState in incursion.abduction_controller.entities:
		if String(entity.entity_id).begins_with("prey_zone_1_micro_garden_"):
			var parts: PackedStringArray = String(entity.entity_id).split("_")
			var seq_num: int = int(parts[parts.size() - 1])
			if seq_num > initial_count:
				checked_new += 1
				var is_offscreen: bool = (
					entity.position.x <= safe_left or entity.position.x >= safe_right
				)
				assert_true(
					is_offscreen,
					(
						"Newly spawned prey %s at x=%.1f must be outside [%.1f, %.1f]"
						% [entity.entity_id, entity.position.x, safe_left, safe_right]
					)
				)
	assert_eq(checked_new, spawned)


func test_hostile_spawns_only_after_first_hostile_delay_and_scale2_ensures_passive_cat() -> void:
	var zone_1: ZoneDefinition = _make_zone_1()
	var incursion: IncursionSession = _make_incursion()
	var spawner: PreySpawner = _make_spawner(zone_1, 505)
	@warning_ignore("return_value_discarded")
	spawner.populate_initial(incursion, 960.0, 960.0)

	# Before delay expires, no hostiles spawn.
	var half_delay: float = zone_1.first_hostile_delay_sec * 0.5
	var early_stats: Dictionary = spawner.step(incursion, 960.0, 600.0, 0.0, half_delay)
	@warning_ignore("unsafe_cast")
	var early_hostiles: int = early_stats.get("hostile_spawned", 0) as int
	assert_eq(early_hostiles, 0)
	assert_eq(incursion.threat_controller.threats.size(), 0)

	# Crossing first_hostile_delay_sec spawns target_active_hostiles.
	var late_stats: Dictionary = spawner.step(
		incursion, 960.0, 600.0, 0.0, zone_1.first_hostile_delay_sec
	)
	@warning_ignore("unsafe_cast")
	var late_hostiles: int = late_stats.get("hostile_spawned", 0) as int
	assert_eq(late_hostiles, zone_1.target_active_hostiles)
	assert_eq(incursion.threat_controller.threats.size(), zone_1.target_active_hostiles)

	# Transitioning to Scale 2 ensures a passive Cat just outside the visible camera edge.
	var camera_x: float = 1200.0
	var visible_half_w: float = 600.0
	var spawned_cat: bool = spawner.ensure_scale_transition_cat(incursion, camera_x, visible_half_w)
	assert_true(spawned_cat)
	var found_passive_cat: bool = false
	for entity: TerrainEntityState in incursion.abduction_controller.entities:
		if String(entity.entity_id).begins_with("scale2_cat_"):
			found_passive_cat = true
			assert_false(entity.config.is_hostile_threat)
			assert_gte(absf(entity.position.x - camera_x), visible_half_w)
	assert_true(found_passive_cat)


func test_zone_transition_switches_definition_recycles_zone1_and_spawns_zone2() -> void:
	var zone_1: ZoneDefinition = _make_zone_1()
	var zone_2: ZoneDefinition = _make_zone_2()
	var incursion: IncursionSession = _make_incursion()
	var spawner: PreySpawner = _make_spawner(zone_1, 303)
	var initial_count: int = spawner.populate_initial(incursion, 600.0, 500.0)
	assert_eq(initial_count, zone_1.target_active_prey)

	spawner.set_zone_definition(zone_2)
	assert_eq(spawner.get_active_zone_definition(), zone_2)

	var camera_x: float = 2600.0
	var visible_half_w: float = 600.0
	var stats: Dictionary = spawner.step(incursion, camera_x, visible_half_w, 1.0, 0.1)
	@warning_ignore("unsafe_cast")
	var recycled: int = stats.get("recycled", 0) as int
	@warning_ignore("unsafe_cast")
	var spawned: int = stats.get("spawned", 0) as int
	assert_gt(recycled, 0)
	assert_gt(spawned, 0)

	var z2_species: Array[StringName] = [
		&"chicken_farm",
		&"sheep_farm",
		&"cow_large",
		&"cat_passive",
	]
	var found_z2_count: int = 0
	var organic_count: int = 0
	for entity: TerrainEntityState in incursion.abduction_controller.entities:
		if not entity.is_inorganic():
			organic_count += 1
		if String(entity.entity_id).begins_with("prey_zone_2_farm_"):
			found_z2_count += 1
			assert_true(
				z2_species.has(entity.config.species_id),
				(
					"Zone 2 entity %s should have Zone 2 species, got %s"
					% [entity.entity_id, entity.config.species_id]
				)
			)
	assert_gt(found_z2_count, 0)
	assert_eq(organic_count, zone_2.target_active_prey)


func test_continuous_camera_sweep_recycles_trailing_prey_and_spawns_ahead_without_gaps() -> void:
	var zone_1: ZoneDefinition = _make_zone_1()
	var incursion: IncursionSession = _make_incursion()
	var spawner: PreySpawner = _make_spawner(zone_1, 707)
	var visible_half_w: float = 960.0
	@warning_ignore("return_value_discarded")
	spawner.populate_initial(incursion, 960.0, visible_half_w)

	var total_recycled: int = 0
	var total_spawned: int = 0
	var cam_x: float = 960.0
	while cam_x <= 2800.0:
		cam_x += 120.0
		var stats: Dictionary = spawner.step(incursion, cam_x, visible_half_w, 1.0, 0.1)
		@warning_ignore("unsafe_cast")
		total_recycled += stats.get("recycled", 0) as int
		@warning_ignore("unsafe_cast")
		total_spawned += stats.get("spawned", 0) as int

	assert_gt(total_recycled, 0)
	assert_gt(total_spawned, 0)

	var organic_count: int = 0
	var near_or_ahead_count: int = 0
	var recycle_limit: float = visible_half_w + zone_1.recycle_distance_margin_px
	for entity: TerrainEntityState in incursion.abduction_controller.entities:
		if not entity.is_inorganic():
			organic_count += 1
			assert_lte(absf(entity.position.x - cam_x), recycle_limit + 1.0)
			if absf(entity.position.x - cam_x) <= visible_half_w + zone_1.offscreen_spawn_margin_px:
				near_or_ahead_count += 1

	assert_eq(organic_count, zone_1.target_active_prey)
	assert_gt(near_or_ahead_count, 0)
