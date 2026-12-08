extends GutTest

var _temp_dir: String = ""


func before_each() -> void:
	_temp_dir = "user://test_saves_%d" % Time.get_ticks_usec()


func after_each() -> void:
	_remove_dir_recursive(_temp_dir)


func _remove_dir_recursive(dir_path: String) -> void:
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	if dir.list_dir_begin() != OK:
		return
	var entry: String = dir.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var full_path: String = dir_path.path_join(entry)
			if DirAccess.remove_absolute(full_path) != OK:
				push_warning("Could not remove temp save artifact: %s" % full_path)
		entry = dir.get_next()
	dir.list_dir_end()
	if DirAccess.remove_absolute(dir_path) != OK:
		push_warning("Could not remove temp save dir: %s" % dir_path)


func test_write_cycle_update_rotates_previous_save_to_bak_and_cleans_tmp() -> void:
	var store: SaveStore = SaveStore.new(_temp_dir)
	var first_state: GameState = GameState.create_new_game(1000)
	first_state.biomass = BigNumber.try_parse(1.5, 2)

	assert_eq(
		store.write_cycle_update(first_state),
		OK,
		"First write_cycle_update must succeed"
	)
	assert_true(FileAccess.file_exists(store.get_save_path()), "save.json must exist")
	assert_false(
		FileAccess.file_exists(store.get_backup_path()),
		"save.bak must not exist when there was no prior save.json"
	)
	assert_false(
		FileAccess.file_exists(store.get_temp_path()),
		"save.tmp must be cleaned up after atomic rename"
	)

	var first_raw: String = FileAccess.get_file_as_string(store.get_save_path())
	var second_state: GameState = GameState.create_new_game(2000)
	second_state.biomass = BigNumber.try_parse(9.0, 3)

	assert_eq(
		store.write_cycle_update(second_state),
		OK,
		"Second write_cycle_update must succeed and rotate prior save to save.bak"
	)
	assert_true(FileAccess.file_exists(store.get_backup_path()), "save.bak must exist after 2nd write")
	assert_false(FileAccess.file_exists(store.get_temp_path()), "save.tmp must not remain on disk")

	var backup_raw: String = FileAccess.get_file_as_string(store.get_backup_path())
	assert_eq(backup_raw, first_raw, "save.bak must preserve exact bytes of prior save.json")

	var current_env: SaveEnvelope = SaveEnvelope.parse_and_validate(
		FileAccess.get_file_as_string(store.get_save_path())
	)
	assert_not_null(current_env, "Updated save.json must pass SaveEnvelope validation")
	assert_true(current_env.to_game_state().biomass.eq(second_state.biomass))


func test_write_reset_purges_existing_backup_and_writes_new_primary() -> void:
	var store: SaveStore = SaveStore.new(_temp_dir)
	var s1: GameState = GameState.create_new_game(1000)
	var s2: GameState = GameState.create_new_game(2000)
	s2.biomass = BigNumber.try_parse(4.2, 4)

	assert_eq(store.write_cycle_update(s1), OK)
	assert_eq(store.write_cycle_update(s2), OK)
	assert_true(FileAccess.file_exists(store.get_backup_path()), "Precondition: save.bak exists")

	var reset_state: GameState = GameState.create_new_game(3000)
	assert_eq(store.write_reset(reset_state), OK, "write_reset must succeed")
	assert_true(FileAccess.file_exists(store.get_save_path()), "save.json must exist after reset")
	assert_false(
		FileAccess.file_exists(store.get_backup_path()),
		"write_reset must purge save.bak (FR-010)"
	)
	assert_false(FileAccess.file_exists(store.get_temp_path()), "save.tmp must not remain")

	var reset_env: SaveEnvelope = SaveEnvelope.parse_and_validate(
		FileAccess.get_file_as_string(store.get_save_path())
	)
	assert_not_null(reset_env)
	assert_true(reset_env.to_game_state().biomass.is_zero())


func test_write_cycle_update_preserves_last_good_save_on_mid_write_io_failure() -> void:
	var good_store: SaveStore = SaveStore.new(_temp_dir)
	var initial_state: GameState = GameState.create_new_game(1500)
	initial_state.scrap = BigNumber.try_parse(7.5, 1)
	assert_eq(good_store.write_cycle_update(initial_state), OK)

	var expected_raw: String = FileAccess.get_file_as_string(good_store.get_save_path())
	var fail_hook: Callable = func(_stage: String) -> Error: return ERR_FILE_CANT_WRITE
	var failing_store: SaveStore = SaveStore.new(_temp_dir, fail_hook)

	var next_state: GameState = GameState.create_new_game(2500)
	next_state.scrap = BigNumber.try_parse(9.9, 5)

	var err: Error = failing_store.write_cycle_update(next_state)
	assert_ne(err, OK, "Simulated mid-write I/O failure must return controlled non-OK Error")
	assert_eq(
		FileAccess.get_file_as_string(good_store.get_save_path()),
		expected_raw,
		"Last valid save.json must remain intact when mid-write fails"
	)
	assert_false(
		FileAccess.file_exists(good_store.get_backup_path()),
		"save.bak must not be overwritten or created on aborted write"
	)
