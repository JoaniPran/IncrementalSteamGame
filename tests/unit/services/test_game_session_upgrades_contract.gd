extends GutTest

const GameSessionScript = preload("res://src/services/game_session.gd")

var _temp_settings_path: String = ""


func before_each() -> void:
	_temp_settings_path = "user://test_gs_settings_%d.cfg" % Time.get_ticks_usec()
	_cleanup_dir(SaveStore.DEFAULT_SAVE_DIR)
	var layout_res: Resource = ResourceLoader.load(
		"res://default_bus_layout.tres", "AudioBusLayout"
	)
	if layout_res is AudioBusLayout:
		var layout: AudioBusLayout = layout_res
		AudioServer.set_bus_layout(layout)


func after_each() -> void:
	_cleanup_dir(SaveStore.DEFAULT_SAVE_DIR)
	if FileAccess.file_exists(_temp_settings_path):
		if DirAccess.remove_absolute(_temp_settings_path) != OK:
			push_warning("Could not remove temp settings: %s" % _temp_settings_path)


func _variant_is_true(val: Variant) -> bool:
	if val is bool:
		var b: bool = val
		return b
	return false


func _cleanup_dir(dir_path: String) -> void:
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir != null and dir.list_dir_begin() == OK:
		var entry: String = dir.get_next()
		while not entry.is_empty():
			if entry != "." and entry != "..":
				var rm_err: Error = DirAccess.remove_absolute(dir_path.path_join(entry))
				if rm_err != OK:
					push_warning("Cleanup failed for %s" % entry)
			entry = dir.get_next()
		dir.list_dir_end()
	var dir_rm: Error = DirAccess.remove_absolute(dir_path)
	if dir_rm != OK:
		push_warning("Cleanup failed for %s" % dir_path)


func _bn_to_float(value: BigNumber) -> float:
	if value == null:
		return 0.0
	return value.mantissa() * pow(10.0, float(value.exponent()))


func test_us1_antimatter_signals_declared_and_start_emits_full_reserve() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)

	assert_true(
		session.has_signal("incursion_antimatter_changed"),
		"GameSession must declare incursion_antimatter_changed for SPEC-004 US1"
	)
	assert_true(
		session.has_signal("incursion_fuel_critical_changed"),
		"GameSession must declare incursion_fuel_critical_changed for SPEC-004 US1"
	)

	watch_signals(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))
	assert_signal_emitted_with_parameters(
		session, "incursion_antimatter_changed", [20.0, 20.0, 1.0]
	)
	assert_signal_emitted_with_parameters(session, "incursion_fuel_critical_changed", [false])

	var incursion: IncursionSession = session.call("get_active_incursion")
	assert_not_null(incursion)
	if incursion != null:
		assert_not_null(incursion.antimatter, "Active incursion must compose AntimatterReserve")
		assert_almost_eq(
			session.get_tracked_antimatter_seconds(),
			_bn_to_float(incursion.antimatter.remaining_seconds),
			1e-6,
			"get_tracked_antimatter_seconds() must be backed by the reserve"
		)
	assert_almost_eq(session.get_tracked_antimatter_seconds(), 20.0, 1e-6)

	remove_child(session)
	session.free()


func test_us1_process_emits_antimatter_progress_and_tracks_reserve() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))
	watch_signals(session)

	session._process(1.0)
	assert_almost_eq(
		session.get_tracked_antimatter_seconds(),
		19.75,
		1e-5,
		"Frame spike must be clamped by SimulationEngine MAX_FRAME_DELTA"
	)
	assert_signal_emitted(session, "incursion_antimatter_changed")
	var params: Array = get_signal_parameters(session, "incursion_antimatter_changed")
	assert_eq(params.size(), 3)
	if params.size() == 3:
		assert_almost_eq(float(params[0]), 19.75, 1e-5)
		assert_almost_eq(float(params[1]), 20.0, 1e-5)
		assert_almost_eq(float(params[2]), 0.9875, 1e-5)

	var incursion: IncursionSession = session.call("get_active_incursion")
	if incursion != null:
		assert_almost_eq(
			session.get_tracked_antimatter_seconds(),
			_bn_to_float(incursion.antimatter.remaining_seconds),
			1e-6
		)

	remove_child(session)
	session.free()


func test_us1_pause_freezes_reserve_and_emits_antimatter_signals() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))
	session._process(1.0)

	watch_signals(session)
	session.call("set_incursion_paused", true)
	assert_signal_emitted(session, "incursion_antimatter_changed")
	assert_signal_emitted(session, "incursion_fuel_critical_changed")

	var frozen: float = session.get_tracked_antimatter_seconds()
	session._process(1.0)
	assert_almost_eq(
		session.get_tracked_antimatter_seconds(), frozen, 1e-6, "Paused reserve must not drain"
	)

	session.call("set_incursion_paused", false)
	session._process(0.25)
	assert_almost_eq(
		session.get_tracked_antimatter_seconds(),
		frozen - 0.25,
		1e-5,
		"Resuming must not apply delta accumulated while paused"
	)

	remove_child(session)
	session.free()


func test_us1_fuel_critical_signal_emitted_when_crossing_threshold() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))
	watch_signals(session)

	for _i: int in range(61):
		session._process(1.0)

	assert_signal_emitted_with_parameters(session, "incursion_fuel_critical_changed", [true])
	assert_between(
		session.get_tracked_antimatter_seconds(), 0.0, 20.0, "Reserve must stay in bounds"
	)

	remove_child(session)
	session.free()


func test_us2_retreat_signals_auto_liquidation_and_incursion_end_on_antimatter_depletion() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	session.set_process(false)

	var expected_signals: Array[String] = [
		"incursion_retreat_started",
		"incursion_invulnerability_changed",
	]
	for sig_name: String in expected_signals:
		assert_true(session.has_signal(sig_name), "GameSession must declare signal %s" % sig_name)

	assert_true(_variant_is_true(session.call("start_new_game", false)))
	var incursion: IncursionSession = session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		remove_child(session)
		session.free()
		return

	var biomass_gain: BigNumber = BigNumber.try_parse(5.0, 2)
	var scrap_gain: BigNumber = BigNumber.try_parse(3.0, 1)
	incursion.add_pending_loot(biomass_gain, scrap_gain)
	watch_signals(session)

	# Drain the full 20 s reserve; the last tick must close the round.
	for _i: int in range(80):
		session._process(0.25)
	assert_true(incursion.is_finished, "Depleting Antimatter must finish the active incursion")
	assert_eq(
		incursion.finish_reason,
		IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA,
		"Automatic closure must use AGOTAMIENTO_ANTIMATERIA"
	)
	assert_signal_emitted_with_parameters(
		session,
		"incursion_retreat_started",
		[IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA]
	)
	assert_signal_emitted_with_parameters(session, "incursion_invulnerability_changed", [true])
	assert_signal_emit_count(
		session, "incursion_retreat_started", 1, "Retreat start must be emitted exactly once"
	)

	# Advance the deterministic retreat to completion.
	for _i: int in range(8):
		session._process(0.25)
	assert_almost_eq(incursion.retreat_progress, 1.0, 1e-6, "Retreat must complete at progress 1.0")
	assert_signal_emitted_with_parameters(session, "incursion_ended", [false])
	assert_signal_emitted_with_parameters(
		session, "screen_requested", [GameSessionScript.Screen.MOTHERSHIP]
	)

	var state: GameState = session.get_game_state()
	assert_true(
		state.biomass.eq(biomass_gain),
		"Automatic liquidation must credit pending biomass exactly once"
	)
	assert_true(
		state.scrap.eq(scrap_gain), "Automatic liquidation must credit pending scrap exactly once"
	)

	remove_child(session)
	session.free()


func _read_saved_payload() -> Dictionary:
	var save_path: String = SaveStore.DEFAULT_SAVE_DIR.path_join("save.json")
	if not FileAccess.file_exists(save_path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not (parsed is Dictionary):
		return {}
	var root: Dictionary = parsed
	var payload: Variant = root.get("payload", {})
	return payload if payload is Dictionary else {}


func test_us3_catalog_includes_suction_force_and_exact_balance_purchase_is_atomic() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)

	var ids: Array[StringName] = []
	for def: UpgradeDefinition in session.get_upgrade_definitions():
		ids.append(def.id)
	assert_true(ids.has(&"suction_force"), "Upgrade catalog must include suction_force for US3")

	assert_true(_variant_is_true(session.call("start_new_game", false)))
	var definition: UpgradeDefinition = null
	for def: UpgradeDefinition in session.get_upgrade_definitions():
		if def.id == &"suction_force":
			definition = def
	assert_not_null(definition)
	if definition == null:
		remove_child(session)
		session.free()
		return
	var cost: BigNumber = UpgradeCalculator.calculate_cost(definition, 0)
	# Fund the account with exactly the first upgrade cost (10).
	assert_true(
		_variant_is_true(session.call("complete_incursion", cost, BigNumber.zero(), null, false))
	)

	watch_signals(session)
	assert_true(
		_variant_is_true(session.call("purchase_upgrade", &"suction_force")),
		"Purchase must succeed with a balance exactly equal to the cost"
	)
	assert_signal_emitted_with_parameters(session, "upgrade_purchased", [&"suction_force", 1])
	assert_signal_emitted(session, "save_completed")
	assert_eq(session.get_game_state().get_upgrade_level(&"suction_force"), 1)
	assert_true(
		session.get_game_state().biomass.eq(BigNumber.zero()),
		"Exact-cost purchase must leave a zero balance"
	)

	var payload: Dictionary = _read_saved_payload()
	assert_eq(int(payload.get("last_saved_utc", -1)), 1796683200)
	var levels: Variant = payload.get("upgrade_levels", {})
	assert_true(levels is Dictionary)
	if levels is Dictionary:
		var levels_dict: Dictionary = levels
		assert_eq(int(levels_dict.get("suction_force", -1)), 1)

	remove_child(session)
	session.free()


func test_us3_invalid_purchases_by_funds_and_max_level_leave_state_untouched() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))

	watch_signals(session)
	assert_false(
		_variant_is_true(session.call("purchase_upgrade", &"suction_force")),
		"Purchase must fail with insufficient biomass"
	)
	assert_signal_not_emitted(session, "upgrade_purchased")
	assert_eq(session.get_game_state().get_upgrade_level(&"suction_force"), 0)

	# Fund generously so the max-level boundary is the only blocker.
	assert_true(
		_variant_is_true(
			session.call(
				"complete_incursion", BigNumber.try_parse(1.0, 12), BigNumber.zero(), null, false
			)
		)
	)
	for _i: int in range(10):
		assert_true(_variant_is_true(session.call("purchase_upgrade", &"suction_force")))
	assert_eq(session.get_game_state().get_upgrade_level(&"suction_force"), 10)
	var biomass_before: BigNumber = session.get_game_state().biomass
	assert_signal_emit_count(session, "upgrade_purchased", 10)

	assert_false(
		_variant_is_true(session.call("purchase_upgrade", &"suction_force")),
		"Purchase must fail at max level"
	)
	assert_signal_emit_count(session, "upgrade_purchased", 10)
	assert_eq(session.get_game_state().get_upgrade_level(&"suction_force"), 10)
	assert_true(
		session.get_game_state().biomass.eq(biomass_before),
		"Failed max-level purchase must not mutate the balance"
	)

	remove_child(session)
	session.free()


func test_us3_incursion_snapshot_applies_resolved_suction_params() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))

	var base_incursion: IncursionSession = session.get_active_incursion()
	assert_not_null(base_incursion)
	if base_incursion == null:
		remove_child(session)
		session.free()
		return
	assert_almost_eq(
		base_incursion.abduction_controller.params.suction_power,
		IncursionAbductionParams.BASE_SUCTION_POWER,
		1e-5,
		"Level 0 snapshot must keep base suction power"
	)
	assert_almost_eq(
		base_incursion.abduction_controller.params.max_weight_capacity,
		IncursionAbductionParams.BASE_MAX_WEIGHT_CAPACITY,
		1e-5
	)

	var definition: UpgradeDefinition = null
	for def: UpgradeDefinition in session.get_upgrade_definitions():
		if def.id == &"suction_force":
			definition = def
	assert_not_null(definition)
	if definition == null:
		remove_child(session)
		session.free()
		return
	var cost: BigNumber = UpgradeCalculator.calculate_cost(definition, 0)
	assert_true(
		_variant_is_true(session.call("complete_incursion", cost, BigNumber.zero(), null, false))
	)
	assert_true(_variant_is_true(session.call("purchase_upgrade", &"suction_force")))
	assert_true(_variant_is_true(session.call("start_incursion")))

	var incursion: IncursionSession = session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		remove_child(session)
		session.free()
		return
	assert_almost_eq(
		incursion.abduction_controller.params.suction_power,
		IncursionAbductionParams.BASE_SUCTION_POWER * 1.25,
		1e-5,
		"Level 1 snapshot must scale suction power by 1.25"
	)
	assert_almost_eq(
		incursion.abduction_controller.params.max_weight_capacity,
		IncursionAbductionParams.BASE_MAX_WEIGHT_CAPACITY * 1.25,
		1e-5,
		"Level 1 snapshot must scale weight capacity by 1.25"
	)

	remove_child(session)
	session.free()


func test_us4_catalog_includes_metabolism_and_exact_balance_purchase_is_atomic() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)

	var ids: Array[StringName] = []
	for def: UpgradeDefinition in session.get_upgrade_definitions():
		ids.append(def.id)
	assert_true(ids.has(&"metabolism"), "Upgrade catalog must include metabolism for US4")

	assert_true(_variant_is_true(session.call("start_new_game", false)))
	var definition: UpgradeDefinition = null
	for def: UpgradeDefinition in session.get_upgrade_definitions():
		if def.id == &"metabolism":
			definition = def
	assert_not_null(definition)
	if definition == null:
		remove_child(session)
		session.free()
		return
	var cost: BigNumber = UpgradeCalculator.calculate_cost(definition, 0)
	assert_true(
		_variant_is_true(session.call("complete_incursion", cost, BigNumber.zero(), null, false))
	)

	watch_signals(session)
	assert_true(
		_variant_is_true(session.call("purchase_upgrade", &"metabolism")),
		"Metabolism purchase must succeed with a balance exactly equal to the cost"
	)
	assert_signal_emitted_with_parameters(session, "upgrade_purchased", [&"metabolism", 1])
	assert_signal_emitted(session, "save_completed")
	assert_eq(session.get_game_state().get_upgrade_level(&"metabolism"), 1)
	assert_true(
		session.get_game_state().biomass.eq(BigNumber.zero()),
		"Exact-cost metabolism purchase must leave a zero balance"
	)

	var payload: Dictionary = _read_saved_payload()
	var levels: Variant = payload.get("upgrade_levels", {})
	assert_true(levels is Dictionary)
	if levels is Dictionary:
		var levels_dict: Dictionary = levels
		assert_eq(int(levels_dict.get("metabolism", -1)), 1)

	remove_child(session)
	session.free()


func test_us4_invalid_metabolism_purchases_leave_state_untouched() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))

	watch_signals(session)
	assert_false(
		_variant_is_true(session.call("purchase_upgrade", &"metabolism")),
		"Metabolism purchase must fail with insufficient biomass"
	)
	assert_signal_not_emitted(session, "upgrade_purchased")
	assert_eq(session.get_game_state().get_upgrade_level(&"metabolism"), 0)

	assert_true(
		_variant_is_true(
			session.call(
				"complete_incursion", BigNumber.try_parse(1.0, 12), BigNumber.zero(), null, false
			)
		)
	)
	for _i: int in range(10):
		assert_true(_variant_is_true(session.call("purchase_upgrade", &"metabolism")))
	assert_eq(session.get_game_state().get_upgrade_level(&"metabolism"), 10)
	assert_signal_emit_count(session, "upgrade_purchased", 10)

	assert_false(
		_variant_is_true(session.call("purchase_upgrade", &"metabolism")),
		"Metabolism purchase must fail at max level"
	)
	assert_signal_emit_count(session, "upgrade_purchased", 10)
	assert_eq(session.get_game_state().get_upgrade_level(&"metabolism"), 10)

	remove_child(session)
	session.free()


func test_us4_incursion_snapshot_applies_resolved_metabolism_multiplier() -> void:
	var session: GameSessionScript = GameSessionScript.new()
	session.configure_dependencies(
		SettingsStore.new(_temp_settings_path), ClockProvider.MockClockProvider.new(1796683200)
	)
	add_child(session)
	assert_true(_variant_is_true(session.call("start_new_game", false)))

	var base_incursion: IncursionSession = session.get_active_incursion()
	assert_not_null(base_incursion)
	if base_incursion == null:
		remove_child(session)
		session.free()
		return
	assert_almost_eq(
		base_incursion.abduction_controller.params.metabolism_multiplier,
		1.0,
		1e-5,
		"Internal level 0 must keep a neutral metabolism multiplier"
	)

	var definition: UpgradeDefinition = null
	for def: UpgradeDefinition in session.get_upgrade_definitions():
		if def.id == &"metabolism":
			definition = def
	assert_not_null(definition)
	if definition == null:
		remove_child(session)
		session.free()
		return
	var cost: BigNumber = UpgradeCalculator.calculate_cost(definition, 0)
	assert_true(
		_variant_is_true(session.call("complete_incursion", cost, BigNumber.zero(), null, false))
	)
	assert_true(_variant_is_true(session.call("purchase_upgrade", &"metabolism")))
	assert_true(_variant_is_true(session.call("start_incursion")))

	var incursion: IncursionSession = session.get_active_incursion()
	assert_not_null(incursion)
	if incursion == null:
		remove_child(session)
		session.free()
		return
	assert_almost_eq(
		incursion.abduction_controller.params.metabolism_multiplier,
		2.0,
		1e-5,
		"Internal level 1 (display level 2) must resolve metabolism multiplier to 2.0"
	)

	remove_child(session)
	session.free()
