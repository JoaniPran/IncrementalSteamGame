extends GutTest

const MAIN_SCENE: PackedScene = preload("res://scenes/main/Main.tscn")
const GameSessionScript = preload("res://src/services/game_session.gd")


func before_each() -> void:
	GameSession.configure_debug_tools_enabled(false)


func after_each() -> void:
	GameSession.configure_debug_tools_enabled(false)


func test_main_mounts_zero_debug_overlay_nodes_when_debug_tools_disabled() -> void:
	GameSession.configure_debug_tools_enabled(false)

	var main_instance: Node = MAIN_SCENE.instantiate()
	add_child(main_instance)

	var debug_overlay: Node = main_instance.find_child("DebugOverlay", true, false)
	assert_null(
		debug_overlay,
		"Main.tscn must not mount any DebugOverlay node when ENABLE_DEBUG_TOOLS is false"
	)

	remove_child(main_instance)
	main_instance.free()


func test_main_mounts_debug_overlay_after_boot_when_debug_tools_enabled() -> void:
	GameSession.configure_debug_tools_enabled(true)

	var main_instance: Node = MAIN_SCENE.instantiate()
	add_child(main_instance)

	var debug_overlay: Node = main_instance.find_child("DebugOverlay", true, false)
	assert_not_null(
		debug_overlay,
		"Main.tscn must mount DebugOverlay after boot when ENABLE_DEBUG_TOOLS is true"
	)

	remove_child(main_instance)
	main_instance.free()


func test_debug_mutations_stay_in_memory_and_persist_only_on_normal_milestones() -> void:
	var stamp: int = Time.get_ticks_usec()
	var temp_settings_path: String = "user://test_dbg_int_settings_%d.cfg" % stamp
	var temp_save_dir: String = "user://test_dbg_int_saves_%d" % stamp
	var save_store: SaveStore = SaveStore.new(temp_save_dir)
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	session.configure_save_store(save_store)
	add_child(session)

	assert_true(session.save_user_settings(80, 70, 60, true))
	var settings_bytes_before: PackedByteArray = FileAccess.get_file_as_bytes(temp_settings_path)
	assert_gt(settings_bytes_before.size(), 0)

	session.configure_debug_tools_enabled(true)
	assert_true(session.start_new_game())
	assert_true(session.toggle_debug_panel())

	assert_true(session.execute_debug_action(DebugHarnessController.Action.INJECT_BIOMASS).executed)
	assert_true(session.execute_debug_action(DebugHarnessController.Action.INJECT_SCRAP).executed)
	assert_true(
		session.execute_debug_action(DebugHarnessController.Action.INJECT_CHROMOSOMES).executed
	)
	assert_true(session.execute_debug_action(DebugHarnessController.Action.ADVANCE_SCALE).executed)

	var before_milestone_state: GameState = (
		save_store.initialize_on_boot().get("state") as GameState
	)
	assert_not_null(before_milestone_state)
	assert_almost_eq(
		_bn_to_float(before_milestone_state.biomass),
		0.0,
		0.001,
		"Debug mutations must remain in-memory only and never auto-save"
	)
	assert_almost_eq(_bn_to_float(before_milestone_state.scrap), 0.0, 0.001)
	assert_almost_eq(_bn_to_float(before_milestone_state.mutant_chromosomes), 0.0, 0.001)
	assert_eq(before_milestone_state.scale_level, GameState.MIN_SCALE_LEVEL)
	assert_eq(
		FileAccess.get_file_as_bytes(temp_settings_path),
		settings_bytes_before,
		"user://settings.cfg must remain byte-identical after debug hotkeys"
	)

	var completed: bool = session.complete_incursion(
		BigNumber.zero(), BigNumber.zero(), BigNumber.zero(), false
	)
	assert_true(completed)
	var after_complete_state: GameState = save_store.initialize_on_boot().get("state") as GameState
	assert_not_null(after_complete_state)
	assert_almost_eq(_bn_to_float(after_complete_state.biomass), 1000.0, 0.001)
	assert_almost_eq(_bn_to_float(after_complete_state.scrap), 1000.0, 0.001)
	assert_almost_eq(_bn_to_float(after_complete_state.mutant_chromosomes), 10.0, 0.001)
	assert_eq(after_complete_state.scale_level, GameState.MIN_SCALE_LEVEL + 1)

	var upgrades: Array[UpgradeDefinition] = session.get_upgrade_definitions()
	assert_gt(upgrades.size(), 0)
	var first_upgrade_id: StringName = upgrades[0].id
	assert_true(session.purchase_upgrade(first_upgrade_id))
	var after_upgrade_state: GameState = save_store.initialize_on_boot().get("state") as GameState
	assert_not_null(after_upgrade_state)
	assert_eq(after_upgrade_state.get_upgrade_level(first_upgrade_id), 1)

	assert_true(session.perform_prestige(BigNumber.from_non_negative(5.0)))
	var after_prestige_state: GameState = save_store.initialize_on_boot().get("state") as GameState
	assert_not_null(after_prestige_state)
	assert_almost_eq(_bn_to_float(after_prestige_state.mutant_chromosomes), 15.0, 0.001)
	assert_almost_eq(_bn_to_float(after_prestige_state.biomass), 0.0, 0.001)

	assert_eq(
		FileAccess.get_file_as_bytes(temp_settings_path),
		settings_bytes_before,
		"user://settings.cfg must remain byte-identical across full debug + save lifecycle"
	)

	remove_child(session)
	session.free()
	_cleanup_temp_dir(temp_save_dir)
	if FileAccess.file_exists(temp_settings_path):
		@warning_ignore("return_value_discarded")
		DirAccess.remove_absolute(temp_settings_path)


func _bn_to_float(bn: BigNumber) -> float:
	if bn == null or bn.is_zero():
		return 0.0
	return bn.mantissa() * pow(10.0, float(bn.exponent()))


func _cleanup_temp_dir(dir_path: String) -> void:
	var abs_path: String = ProjectSettings.globalize_path(dir_path)
	if not DirAccess.dir_exists_absolute(abs_path):
		return
	var dir: DirAccess = DirAccess.open(abs_path)
	if dir == null:
		return
	@warning_ignore("return_value_discarded")
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			@warning_ignore("return_value_discarded")
			dir.remove(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	@warning_ignore("return_value_discarded")
	DirAccess.remove_absolute(abs_path)
