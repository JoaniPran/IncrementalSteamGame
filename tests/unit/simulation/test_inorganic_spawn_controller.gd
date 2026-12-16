extends GutTest


func test_zones_1_to_4_catalog_loading_initializes_controller() -> void:
	var paths: Array[String] = [
		"res://src/data/inorganic_catalogs/zone_1_micro_garden.tres",
		"res://src/data/inorganic_catalogs/zone_2_farm.tres",
		"res://src/data/inorganic_catalogs/zone_3_suburbs.tres",
		"res://src/data/inorganic_catalogs/zone_4_metropolis.tres",
	]
	for path: String in paths:
		var catalog: InorganicZoneCatalog = load(path) as InorganicZoneCatalog
		assert_not_null(catalog, "Catalog must load: %s" % path)
		var controller: InorganicSpawnController = InorganicSpawnController.from_catalog(catalog)
		assert_eq(controller.zone_id, catalog.zone_id, "zone_id must match catalog")
		assert_almost_eq(controller.min_ratio, 0.15, 1e-6, "min_ratio must be 0.15")
		assert_almost_eq(controller.max_ratio, 0.25, 1e-6, "max_ratio must be 0.25")
		assert_gte(controller.max_simultaneous, 1, "max_simultaneous must be >= 1")
		assert_gt(controller.respawn_interval_seconds, 0.0, "respawn_interval_seconds must be > 0")


func test_ratio_stays_within_15_to_25_percent_with_and_without_population_density() -> void:
	var controller: InorganicSpawnController = InorganicSpawnController.new()
	controller.min_ratio = 0.15
	controller.max_ratio = 0.25
	controller.max_simultaneous = 20

	for organic_count: int in [12, 20, 40]:
		for density_mult: float in [1.0, 1.5, 2.0]:
			var effective_organics: int = int(round(float(organic_count) * density_mult))
			var target: int = controller.compute_target_inorganic_count(effective_organics)
			var total: int = effective_organics + target
			var ratio: float = float(target) / float(total)
			assert_true(
				ratio >= 0.15 and ratio <= 0.25,
				(
					"Inorganic ratio %.4f must stay in [0.15, 0.25] for organics=%d"
					% [ratio, effective_organics]
				)
			)


func test_max_simultaneous_cap_prevents_spawn_debt() -> void:
	var controller: InorganicSpawnController = InorganicSpawnController.new()
	controller.max_simultaneous = 2
	controller.respawn_interval_seconds = 3.0
	controller.active_inorganic_count = 2

	# Advance past multiple intervals while at cap
	for _i: int in range(5):
		var spawned: int = controller.step(2.0, false, true)
		assert_eq(spawned, 0, "Must not spawn when active_inorganic_count >= max_simultaneous")

	# Release one slot; must still wait a fresh interval (no accumulated debt)
	controller.on_inorganic_processed()
	assert_eq(controller.active_inorganic_count, 1, "Processed object must release one slot")
	var immediate: int = controller.step(1.0, false, true)
	assert_eq(immediate, 0, "Must not spawn immediately from accumulated debt")
	var after_interval: int = controller.step(2.1, false, true)
	assert_eq(after_interval, 1, "Must spawn 1 object after respawn_interval_seconds elapses")
	assert_eq(controller.active_inorganic_count, 2, "Active count must increment on spawn")


func test_non_overlap_placement_avoids_existing_positions() -> void:
	var controller: InorganicSpawnController = InorganicSpawnController.new()
	var existing_xs: Array[float] = [100.0, 220.0, 340.0]
	var min_spacing: float = 48.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 12345

	var candidate: float = controller.find_non_overlapping_x(
		existing_xs, 50.0, 500.0, min_spacing, rng
	)
	for x: float in existing_xs:
		assert_gte(
			absf(candidate - x),
			min_spacing,
			"Spawned X %.2f must not overlap existing X %.2f" % [candidate, x]
		)


func test_pause_and_modal_freeze_respawn_timer() -> void:
	var controller: InorganicSpawnController = InorganicSpawnController.new()
	controller.max_simultaneous = 3
	controller.respawn_interval_seconds = 2.0
	controller.active_inorganic_count = 0

	var spawned_paused: int = controller.step(5.0, true, true)
	assert_eq(spawned_paused, 0, "Paused/modal state must not spawn")
	assert_almost_eq(
		controller.respawn_timer, 0.0, 1e-6, "Paused/modal state must freeze respawn_timer"
	)


func test_stop_on_incursion_end() -> void:
	var controller: InorganicSpawnController = InorganicSpawnController.new()
	controller.max_simultaneous = 3
	controller.respawn_interval_seconds = 2.0
	controller.active_inorganic_count = 0

	var spawned_ended: int = controller.step(5.0, false, false)
	assert_eq(spawned_ended, 0, "Ended incursion must not spawn")
	assert_almost_eq(
		controller.respawn_timer, 0.0, 1e-6, "Ended incursion must freeze respawn_timer"
	)


func test_session_inorganic_respawn_lifecycle_cap_pause_and_finish() -> void:
	var catalog_res: Resource = ResourceLoader.load(
		"res://src/data/inorganic_catalogs/zone_1_micro_garden.tres"
	)
	var catalog: InorganicZoneCatalog = catalog_res as InorganicZoneCatalog
	assert_not_null(catalog, "Zone 1 inorganic catalog must load")

	var session: IncursionSession = IncursionSession.create_zone_1()
	session.configure_inorganic_spawner(catalog)
	var cap: int = session.inorganic_spawn_controller.max_simultaneous
	session.inorganic_spawn_controller.active_inorganic_count = cap

	# At cap: stepping must not produce pending spawns
	for _i: int in range(600):
		session.step_frame(1.0 / 60.0, session.flight_state.position, Vector2.ZERO, false)
	assert_eq(session.consume_pending_inorganic_spawns(), 0, "At cap must emit 0 pending spawns")

	# Capture one inorganic: frees 1 slot below cap
	session.notify_inorganic_processed()
	assert_eq(session.inorganic_spawn_controller.active_inorganic_count, cap - 1)

	# Pause freezes timer: 0 spawns while paused
	session.set_paused(true)
	for _i: int in range(600):
		session.step_frame(1.0 / 60.0, session.flight_state.position, Vector2.ZERO, false)
	assert_eq(session.consume_pending_inorganic_spawns(), 0, "Paused session must emit 0 spawns")
	assert_almost_eq(session.inorganic_spawn_controller.respawn_timer, 0.0, 1e-6)

	# Unpause and advance past respawn_interval_seconds -> exactly 1 pending spawn
	session.set_paused(false)
	var frames_needed: int = int(ceilf(catalog.respawn_interval_seconds * 60.0)) + 2
	for _i: int in range(frames_needed):
		session.step_frame(1.0 / 60.0, session.flight_state.position, Vector2.ZERO, false)
	assert_eq(
		session.consume_pending_inorganic_spawns(),
		1,
		"Capturing 1 inorganic must trigger 1 pending respawn after interval"
	)
	assert_eq(session.inorganic_spawn_controller.active_inorganic_count, cap)
	assert_eq(session.consume_pending_inorganic_spawns(), 0, "Consume must reset pending count")

	# Finish stops all future spawning even if below cap
	session.notify_inorganic_processed()
	session.finish(IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA)
	for _i: int in range(frames_needed):
		session.step_frame(1.0 / 60.0, session.flight_state.position, Vector2.ZERO, false)
	assert_eq(
		session.consume_pending_inorganic_spawns(), 0, "Finished session must never emit spawns"
	)
