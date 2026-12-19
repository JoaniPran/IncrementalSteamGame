extends GutTest

const _CONTROLLER_PATH: String = "res://src/core/simulation/residual_batch_controller.gd"
const _EVENTS_PATH: String = "res://src/core/simulation/residual_frame_events.gd"


func _load_script(path: String) -> GDScript:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as GDScript


func _make_zone_config(max_inorganics: int = 4, respawn_interval: float = 5.0) -> ZoneConfig:
	var zone: ZoneConfig = ZoneConfig.new()
	var catalog: InorganicZoneCatalog = InorganicZoneCatalog.new()
	catalog.max_simultaneous_inorganics = max_inorganics
	catalog.respawn_interval_seconds = respawn_interval

	var org_cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	org_cfg.species_id = &"ant"
	org_cfg.kind = EntitySpeciesConfig.EntityKind.ORGANIC
	org_cfg.is_organic = true
	org_cfg.visual_size = Vector2(20.0, 12.0)

	var inorg_def: EntitySpeciesDefinition = EntitySpeciesDefinition.new()
	inorg_def.species_id = &"bottle_cap"
	inorg_def.is_organic = false
	inorg_def.visual_size = Vector2(18.0, 10.0)
	catalog.entries = [inorg_def]

	zone.organic_configs = [org_cfg]
	zone.inorganic_catalog = catalog
	return zone


func _make_controller() -> RefCounted:
	var script: GDScript = _load_script(_CONTROLLER_PATH)
	assert_not_null(script, "ResidualBatchController script must exist")
	if script == null:
		return null
	return script.new()


func test_residual_frame_events_script_and_fields() -> void:
	var script: GDScript = _load_script(_EVENTS_PATH)
	assert_not_null(script, "ResidualFrameEvents script must exist")
	if script == null:
		return

	var events: RefCounted = script.new()
	assert_true(events.get(&"spawn_batch") is Array, "spawn_batch must be an Array")
	assert_true(events.get(&"recycled") is Array, "recycled must be an Array")
	assert_true(events.get(&"purged") is Array, "purged must be an Array")


func test_configure_sets_origin_scale_sources_and_inherited_caps() -> void:
	var ctrl: RefCounted = _make_controller()
	if ctrl == null:
		return

	var zone: ZoneConfig = _make_zone_config(5, 4.0)
	ctrl.call("configure", 1, zone, 2)

	assert_eq(int(ctrl.get(&"origin_scale_tier")), 1)
	assert_eq(int(ctrl.get(&"max_simultaneous")), 5)
	assert_lte(int(ctrl.get(&"batch_size")), 8)
	assert_almost_eq(float(ctrl.get(&"respawn_interval_seconds")), 4.0, 1e-6)
	var orgs: Array = ctrl.get(&"source_organic_configs")
	var inorgs: Array = ctrl.get(&"source_inorganic_configs")
	assert_eq(orgs.size(), 1)
	assert_eq(inorgs.size(), 1)


func test_step_respects_pause_inactive_and_batch_limits() -> void:
	var ctrl: RefCounted = _make_controller()
	if ctrl == null:
		return

	var zone: ZoneConfig = _make_zone_config(4, 1.0)
	ctrl.call("configure", 1, zone, 2)

	var paused_ev: RefCounted = ctrl.call("step", 2.0, true, 960.0, 960.0, true)
	assert_eq((paused_ev.get(&"spawn_batch") as Array).size(), 0, "Paused step must not emit")
	assert_eq((paused_ev.get(&"recycled") as Array).size(), 0)

	var inactive_ev: RefCounted = ctrl.call("step", 2.0, false, 960.0, 960.0, false)
	assert_eq((inactive_ev.get(&"spawn_batch") as Array).size(), 0, "Inactive step must not emit")

	# Advance past respawn_interval using clamped MAX_FRAME_DELTA steps
	var total_spawned: int = 0
	for _i: int in range(15):
		var ev: RefCounted = ctrl.call("step", 0.1, false, 960.0, 960.0, true)
		var batch: Array = ev.get(&"spawn_batch")
		assert_lte(batch.size(), 8, "Single batch must not exceed batch_size (8)")
		total_spawned += batch.size()

	assert_gt(total_spawned, 0, "Active step must spawn residual batch")
	assert_lte(total_spawned, 4, "Total active residuals must respect max_simultaneous cap")


func test_30fps_and_144fps_equivalence_with_seedable_rng() -> void:
	var ctrl_30: RefCounted = _make_controller()
	var ctrl_144: RefCounted = _make_controller()
	if ctrl_30 == null or ctrl_144 == null:
		return

	var zone: ZoneConfig = _make_zone_config(4, 1.0)
	ctrl_30.call("configure", 1, zone, 2)
	ctrl_144.call("configure", 1, zone, 2)

	var rng_a: RandomNumberGenerator = RandomNumberGenerator.new()
	rng_a.seed = 424242
	var rng_b: RandomNumberGenerator = RandomNumberGenerator.new()
	rng_b.seed = 424242
	ctrl_30.set(&"_rng", rng_a)
	ctrl_144.set(&"_rng", rng_b)

	var spawned_30: int = 0
	for _i: int in range(30):
		var ev: RefCounted = ctrl_30.call("step", 1.0 / 30.0, false, 960.0, 960.0, true)
		spawned_30 += (ev.get(&"spawn_batch") as Array).size()

	var spawned_144: int = 0
	for _i: int in range(144):
		var ev: RefCounted = ctrl_144.call("step", 1.0 / 144.0, false, 960.0, 960.0, true)
		spawned_144 += (ev.get(&"spawn_batch") as Array).size()

	assert_eq(spawned_30, spawned_144, "30 FPS and 144 FPS must spawn identical counts over 1s")


func test_spatial_recycling_and_purge_older_than() -> void:
	var ctrl: RefCounted = _make_controller()
	if ctrl == null:
		return

	var zone: ZoneConfig = _make_zone_config(4, 1.0)
	ctrl.call("configure", 1, zone, 2)

	# Retain two entities from scale 1
	var e1: TerrainEntityState = TerrainEntityState.new()
	e1.reset(&"res_far", zone.organic_configs[0], Vector2(100.0, 820.0))
	var e2: TerrainEntityState = TerrainEntityState.new()
	e2.reset(&"res_near", zone.organic_configs[0], Vector2(960.0, 820.0))
	var marked: int = int(ctrl.call("retain_as_residual", [e1, e2]))
	assert_eq(marked, 2)

	# RECYCLE = visible_half_width * (1 + 2.0) = 300 * 3 = 900.
	# Camera at 2000 => [1100, 2900]; both 100 and 960 are outside => recycled
	var ev: RefCounted = ctrl.call("step", 1.0 / 60.0, false, 2000.0, 300.0, true)
	var recycled: Array = ev.get(&"recycled")
	assert_true(recycled.has(&"res_far"), "Entity beyond recycle window must be recycled")

	# purge_older_than(2) preserves origin_scale_tier == 1 (S - 1)
	var purged_s2: Array = ctrl.call("purge_older_than", 2)
	assert_eq(purged_s2.size(), 0, "Scale 2 must preserve Scale 1 residuals")

	# purge_older_than(3) purges origin_scale_tier <= 1 (<= S - 2)
	var purged_s3: Array = ctrl.call("purge_older_than", 3)
	assert_eq(purged_s3.size(), 2, "Scale 3 must purge Scale 1 residuals")


func test_sanitizes_nan_inf_and_negative_inputs() -> void:
	var ctrl: RefCounted = _make_controller()
	if ctrl == null:
		return

	var zone: ZoneConfig = _make_zone_config(4, 1.0)
	ctrl.call("configure", 1, zone, 2)

	for bad_dt: float in [NAN, INF, -INF, -1.0]:
		var ev: RefCounted = ctrl.call("step", bad_dt, false, NAN, -500.0, true)
		assert_not_null(ev, "step() must handle invalid delta/camera/half_width safely")
		assert_eq((ev.get(&"spawn_batch") as Array).size(), 0)
