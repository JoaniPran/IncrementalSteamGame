# gdlint:disable=max-public-methods,max-file-lines
extends Node

signal screen_requested(target_screen: Screen)
signal state_changed(current_state: GameState)
signal incursion_started(session: IncursionSession)
signal incursion_ended(was_aborted: bool)
signal upgrade_purchased(upgrade_id: StringName, new_level: int)
signal prestige_completed(total_chromosomes: BigNumber)
signal save_completed(saved_utc: int)
signal save_failed(error_code: Error, user_message: String)
signal notice_emitted(kind: NoticeKind, user_message: String)
signal settings_changed(current_settings: SettingsState)
signal tractor_beam_phase_changed(phase: int, suction_enabled: bool)
signal tractor_beam_entities_released(entity_ids: Array[StringName])
signal incursion_pause_changed(is_paused: bool)
signal incursion_biomass_changed(pending_biomass: BigNumber, formatted_display: String)
signal incursion_streak_changed(manual_streak: int)
signal entity_abducted_feedback(
	entity_id: StringName,
	reward_display: String,
	world_pos: Vector2,
	size_multiplier: float,
	gore_enabled: bool
)
signal blender_sfx_triggered(pitch_scale: float, size_multiplier: float)
signal abduction_vocal_started(
	entity_id: StringName, species_category: int, slot_index: int, pitch_scale: float
)
signal abduction_vocal_stopped(entity_id: StringName, slot_index: int)
signal tractor_beam_overload_changed(is_overloaded: bool)
signal incursion_antimatter_changed(remaining_seconds: float, max_seconds: float, percent: float)
signal incursion_fuel_critical_changed(is_critical: bool)
signal incursion_retreat_started(reason: IncursionSession.FinishReason)
signal incursion_invulnerability_changed(is_invulnerable: bool)
signal debug_panel_toggled(is_visible: bool)
signal debug_action_executed(result: DebugActionResult)
@warning_ignore("unused_signal")
signal scrap_collected(amount: BigNumber, pending_scrap: BigNumber, effective_scrap: BigNumber)
signal scale_evolution_started(from_scale: int, to_scale: int)
signal scale_evolution_reanchored(from_scale: int, to_scale: int)
signal scale_evolution_progressed(
	progress: float, visual_scale: float, beam_width_mult: float, framing_scale: float
)
signal scale_evolution_completed(new_scale: int)
@warning_ignore("unused_signal")
signal incursion_hud_scrap_updated(
	pending_scrap: BigNumber, current_scale: int, progress_ratio: float
)
signal zone_selection_changed(zone_id: StringName, is_unlocked: bool)
signal threat_telegraph_started(threat_id: StringName, threat_kind: int, position: Vector2)
signal threat_attack_launched(threat_id: StringName, threat_kind: int, position: Vector2)
signal threat_reclassified_passive(threat_id: StringName, species_id: StringName)
signal projectile_spawned(projectile_id: StringName, position: Vector2, velocity: Vector2)
signal ufo_threat_hit(
	damage_percent: float,
	new_integrity_percent: float,
	lost_biomass: BigNumber,
	lost_scrap: BigNumber
)
signal residual_batch_spawned(spawn_batch: Array[Dictionary])
signal residual_recycled(entity_ids: Array[StringName])
signal residual_purged(entity_ids: Array[StringName])
signal parallax_hierarchy_changed(
	active_scale: int, layers: Array[ParallaxHierarchy.DepthLayerSnapshot]
)

enum Screen {
	MAIN_MENU = 0,
	INCURSION_ZONE_1 = 1,
	MOTHERSHIP = 2,
}

enum NoticeKind {
	NONE = 0,
	RECOVERED_FROM_BACKUP = 1,
	CORRUPT_SAVE_UNRECOVERABLE = 2,
	NEWER_SCHEMA_VERSION_BLOCKED = 3,
	SAVE_WRITE_FAILED = 4,
}

const BUS_MASTER: StringName = &"Master"
const BUS_MUSIC: StringName = &"Music"
const BUS_SFX: StringName = &"SFX"
const DEBUG_TOOLS_SETTING_PATH: String = "debug/tools/enable_debug_tools"
const PARALLAX_PROFILE_GARDEN_PATH: String = "res://src/data/parallax/garden_micro.tres"
const PARALLAX_PROFILE_FARM_PATH: String = "res://src/data/parallax/farm_small.tres"
const ZONE_1_DEFINITION_PATH: String = "res://src/data/zones/zone_1_micro_garden.tres"
const ZONE_2_DEFINITION_PATH: String = "res://src/data/zones/zone_2_farm.tres"
const UPGRADE_RESOURCE_PATHS: Array[String] = [
	"res://src/data/upgrades/suction_force.tres",
	"res://src/data/upgrades/metabolism.tres",
	"res://src/data/upgrades/bio_seed_01.tres",
	"res://src/data/upgrades/eng_seed_01.tres",
	"res://src/data/upgrades/gen_seed_01.tres",
]

var _settings_store: SettingsStore = null
var _save_store: SaveStore = null
var _clock: ClockProvider = null
var _settings: SettingsState = SettingsState.create_defaults()
var _game_state: GameState = null
var _active_incursion: IncursionSession = null
var _upgrade_catalog: Dictionary = {}
var _upgrade_list: Array[UpgradeDefinition] = []
var _engine: SimulationEngine = SimulationEngine.new()
var _antimatter_active: bool = false
var _standalone_antimatter: AntimatterReserve = null
var _last_fuel_critical: bool = false
var _retreat_started_notified: bool = false
var _startup_save_status: SaveEnvelope.StartupSaveStatus = SaveEnvelope.StartupSaveStatus.NO_SAVE
var _current_screen: Screen = Screen.MAIN_MENU
var _debug_tools_enabled: bool = (
	ProjectSettings.get_setting(DEBUG_TOOLS_SETTING_PATH, false) == true
)
var _debug_panel_visible: bool = false
var _active_modal_count: int = 0
var _parallax_hierarchy: ParallaxHierarchy = ParallaxHierarchy.new()
var _active_parallax_profile: ParallaxProfile = null


func _ready() -> void:
	_ensure_dependencies()
	_settings = _settings_store.load_settings()
	_apply_audio_settings(_settings)
	_run_boot_save_sequence()


func _process(delta: float) -> void:
	if not _antimatter_active:
		return
	if _active_incursion != null and _active_incursion.is_paused:
		return
	var ticks: int = _engine.advance_frame(delta)
	if ticks <= 0:
		return
	var tick_seconds: float = float(ticks) * SimulationEngine.FIXED_TICK_SECONDS
	if _active_incursion != null and not _active_incursion.is_finished:
		var prev_phase: int = _active_incursion.beam_state.phase
		var prev_entities: Array[StringName] = (
			_active_incursion.beam_state.captured_entity_ids.duplicate()
		)
		_active_incursion.apply_antimatter_tick(tick_seconds)
		_emit_antimatter_changed()
		if _active_incursion.is_finished:
			if _active_incursion.beam_state.phase != prev_phase:
				tractor_beam_phase_changed.emit(
					_active_incursion.beam_state.phase,
					_active_incursion.beam_state.is_suction_enabled()
				)
			if not prev_entities.is_empty():
				tractor_beam_entities_released.emit(prev_entities)
			_notify_retreat_started()
	elif _active_incursion != null and _active_incursion.is_retreating:
		_notify_retreat_started()
		_active_incursion.step_retreat(tick_seconds)
		if _active_incursion.retreat_progress >= 1.0:
			@warning_ignore("return_value_discarded")
			_close_incursion(_active_incursion, false, null)
	elif _active_incursion == null:
		var reserve: AntimatterReserve = _resolve_antimatter_reserve()
		if reserve == null:
			return
		@warning_ignore("return_value_discarded")
		reserve.apply_drain(tick_seconds)
		_emit_antimatter_changed()


func configure_dependencies(settings_store: SettingsStore, clock: ClockProvider) -> void:
	_settings_store = settings_store
	_clock = clock


func configure_save_store(save_store: SaveStore) -> void:
	_save_store = save_store


func is_bootstrap_ready() -> bool:
	return _settings_store != null and _clock != null


func get_settings() -> SettingsState:
	return _settings


func get_upgrade_definitions() -> Array[UpgradeDefinition]:
	_ensure_dependencies()
	return _upgrade_list.duplicate()


func get_game_state() -> GameState:
	if _game_state == null:
		return null
	return _game_state.duplicate_state()


func get_active_incursion() -> IncursionSession:
	return _active_incursion


func requires_new_game_confirmation() -> bool:
	return (
		_game_state != null
		or _startup_save_status == SaveEnvelope.StartupSaveStatus.NEWER_VERSION_BLOCKED
	)


func get_startup_save_status() -> SaveEnvelope.StartupSaveStatus:
	return _startup_save_status


func can_continue() -> bool:
	return (
		_game_state != null
		and (
			_startup_save_status == SaveEnvelope.StartupSaveStatus.LOADED_PRIMARY
			or _startup_save_status == SaveEnvelope.StartupSaveStatus.RECOVERED_FROM_BACKUP
		)
	)


func get_continue_summary() -> Dictionary:
	if not can_continue():
		return {}
	return {
		"scale_label": "Escala %d" % _game_state.scale_level,
		"zone_label": _format_zone_label(_game_state.active_zone),
		"chromosomes_display": _game_state.mutant_chromosomes.format_display(),
	}


func continue_game() -> bool:
	_ensure_dependencies()
	if not can_continue():
		return false
	stop_antimatter_countdown()
	_active_incursion = null
	var elapsed: int = SimulationEngine.clamp_offline_elapsed(
		_clock.now_utc(), _game_state.last_saved_utc
	)
	if elapsed < 0:
		return false
	state_changed.emit(_game_state.duplicate_state())
	_current_screen = Screen.MOTHERSHIP
	screen_requested.emit(Screen.MOTHERSHIP)
	return true


func start_new_game(confirmed_overwrite: bool = false) -> bool:
	_ensure_dependencies()
	if requires_new_game_confirmation() and not confirmed_overwrite:
		return false
	_game_state = GameState.create_new_game(_clock.now_utc())
	_startup_save_status = SaveEnvelope.StartupSaveStatus.LOADED_PRIMARY
	_active_incursion = IncursionSession.create_zone_1()
	_active_incursion.configure_scale_progression(
		_game_state.scale_level,
		_game_state.irreversible_scrap_floor,
		_active_incursion.scale_progression_config
	)
	_apply_upgrade_snapshot()
	_active_parallax_profile = _resolve_parallax_profile(_game_state.active_zone)
	_begin_active_antimatter()
	_persist_reset(_game_state)
	state_changed.emit(_game_state.duplicate_state())
	incursion_started.emit(_active_incursion.duplicate_state())
	_emit_parallax_hierarchy_changed()
	_current_screen = Screen.INCURSION_ZONE_1
	screen_requested.emit(Screen.INCURSION_ZONE_1)
	return true


func start_incursion() -> bool:
	_ensure_dependencies()
	if _game_state == null:
		return false
	var target_zone: StringName = _game_state.active_zone
	if not _game_state.is_zone_unlocked(target_zone):
		return false
	if target_zone == GameState.ZONE_2_FARM:
		_active_incursion = IncursionSession.new(GameState.ZONE_2_FARM, 1.35)
	else:
		_active_incursion = IncursionSession.create_zone_1()
	_active_incursion.configure_scale_progression(
		_game_state.scale_level,
		_game_state.irreversible_scrap_floor,
		_active_incursion.scale_progression_config
	)
	_apply_upgrade_snapshot()
	_active_parallax_profile = _resolve_parallax_profile(target_zone)
	_configure_incursion_residuals_if_needed()
	_begin_active_antimatter()
	incursion_started.emit(_active_incursion.duplicate_state())
	_emit_parallax_hierarchy_changed()
	_current_screen = Screen.INCURSION_ZONE_1
	screen_requested.emit(Screen.INCURSION_ZONE_1)
	return true


func complete_incursion(
	collected_biomass: BigNumber,
	collected_scrap: BigNumber,
	new_scrap_floor: BigNumber,
	was_aborted: bool
) -> bool:
	_ensure_dependencies()
	if _game_state == null:
		return false
	var session: IncursionSession = (
		_active_incursion if _active_incursion != null else IncursionSession.create_zone_1()
	)
	session.pending_biomass = (collected_biomass if collected_biomass != null else BigNumber.zero())
	session.pending_scrap = collected_scrap if collected_scrap != null else BigNumber.zero()
	session.finish()
	return _close_incursion(session, was_aborted, new_scrap_floor)


func _notify_retreat_started() -> void:
	if _retreat_started_notified or _active_incursion == null:
		return
	_retreat_started_notified = true
	incursion_retreat_started.emit(_active_incursion.finish_reason)
	incursion_invulnerability_changed.emit(true)


func _close_incursion(
	session: IncursionSession, was_aborted: bool, new_scrap_floor: BigNumber
) -> bool:
	if _game_state == null or session == null:
		return false
	stop_antimatter_countdown()
	_force_active_beam_off()
	var next_state: GameState = _game_state.apply_incursion_liquidation(session, _clock.now_utc())
	if new_scrap_floor != null:
		next_state.irreversible_scrap_floor = BigNumber.max_val(
			next_state.irreversible_scrap_floor, new_scrap_floor
		)
	_game_state = next_state
	_active_incursion = null
	_retreat_started_notified = false

	_persist_cycle_update(_game_state)
	incursion_invulnerability_changed.emit(false)
	incursion_ended.emit(was_aborted)
	state_changed.emit(_game_state.duplicate_state())
	_current_screen = Screen.MOTHERSHIP
	screen_requested.emit(Screen.MOTHERSHIP)
	return true


func get_highest_unlocked_zone() -> StringName:
	_ensure_dependencies()
	if _game_state == null:
		return GameState.ZONE_1_MICRO_GARDEN
	return _game_state.get_highest_unlocked_zone()


func select_incursion_zone(zone_id: StringName) -> bool:
	_ensure_dependencies()
	if _game_state == null:
		return false
	if not _game_state.select_zone(zone_id):
		return false
	zone_selection_changed.emit(zone_id, true)
	state_changed.emit(_game_state.duplicate_state())
	return true


func purchase_upgrade(upgrade_id: StringName) -> bool:
	_ensure_dependencies()
	if _game_state == null or not _upgrade_catalog.has(upgrade_id):
		return false
	var definition: UpgradeDefinition = _upgrade_catalog[upgrade_id]
	var current_level: int = _game_state.get_upgrade_level(upgrade_id)
	var cost: BigNumber = UpgradeCalculator.calculate_cost(definition, current_level)
	var next_state: GameState = _game_state.apply_upgrade_purchase(
		definition, cost, _clock.now_utc()
	)
	if next_state == null:
		return false
	_game_state = next_state
	_persist_cycle_update(_game_state)
	upgrade_purchased.emit(upgrade_id, _game_state.get_upgrade_level(upgrade_id))
	state_changed.emit(_game_state.duplicate_state())
	return true


func perform_prestige(earned_chromosomes: BigNumber) -> bool:
	_ensure_dependencies()
	if _game_state == null:
		return false
	stop_antimatter_countdown()
	_active_incursion = null
	_game_state = _game_state.apply_prestige_reset(
		earned_chromosomes, _upgrade_catalog, _clock.now_utc()
	)
	_persist_reset(_game_state)
	_active_parallax_profile = _resolve_parallax_profile(_game_state.active_zone)
	prestige_completed.emit(_game_state.mutant_chromosomes)
	state_changed.emit(_game_state.duplicate_state())
	_emit_parallax_hierarchy_changed()
	return true


func get_clock() -> ClockProvider:
	_ensure_dependencies()
	return _clock


func save_user_settings(master_pct: int, music_pct: int, sfx_pct: int, gore_enabled: bool) -> bool:
	_ensure_dependencies()
	var updated: SettingsState = SettingsState.new(master_pct, music_pct, sfx_pct, gore_enabled)
	_settings = updated
	_apply_audio_settings(updated)
	var err: Error = _settings_store.save_settings(updated)
	if err != OK:
		notify_notice(NoticeKind.SAVE_WRITE_FAILED, "No se pudieron guardar las preferencias.")
		return false
	settings_changed.emit(updated)
	return true


func start_antimatter_countdown(current_seconds: float, max_seconds: float) -> void:
	var safe_max: float = maxf(max_seconds, 0.0)
	var max_value: BigNumber = BigNumber.from_non_negative(safe_max)
	var remaining_value: BigNumber = BigNumber.from_non_negative(
		clampf(current_seconds, 0.0, safe_max)
	)
	var reserve: AntimatterReserve = (
		_active_incursion.antimatter if _active_incursion != null else null
	)
	if reserve == null:
		_standalone_antimatter = AntimatterReserve.new(max_value)
		reserve = _standalone_antimatter
	reserve.max_seconds = max_value
	reserve.remaining_seconds = remaining_value
	reserve.set_paused(false)
	_engine.reset_accumulator()
	_antimatter_active = true
	_last_fuel_critical = not reserve.is_critical()
	_emit_antimatter_changed()


func stop_antimatter_countdown() -> void:
	_antimatter_active = false
	_engine.reset_accumulator()


func get_tracked_antimatter_seconds() -> float:
	var reserve: AntimatterReserve = _resolve_antimatter_reserve()
	if reserve == null:
		return 0.0
	return _big_number_to_float(reserve.remaining_seconds)


func _apply_upgrade_snapshot() -> void:
	if _active_incursion == null or _game_state == null:
		return
	var base: IncursionAbductionParams = IncursionAbductionParams.new()
	var scale_mult: float = get_effective_suction_capacity_mult()
	var resolved: IncursionAbductionParams = MothershipUpgradeEffects.resolve_params(
		base,
		_game_state.get_upgrade_level(&"suction_force"),
		_game_state.get_upgrade_level(&"metabolism"),
		scale_mult
	)
	_active_incursion.abduction_controller.set_params(resolved)


func _begin_active_antimatter() -> void:
	_standalone_antimatter = null
	_retreat_started_notified = false
	_engine.reset_accumulator()
	_antimatter_active = true
	if _active_incursion != null and _active_incursion.antimatter != null:
		_last_fuel_critical = not _active_incursion.antimatter.is_critical()
	_emit_antimatter_changed()


func _resolve_antimatter_reserve() -> AntimatterReserve:
	if _active_incursion != null:
		return _active_incursion.antimatter
	return _standalone_antimatter


func _emit_antimatter_changed() -> void:
	var reserve: AntimatterReserve = _resolve_antimatter_reserve()
	if reserve == null:
		return
	incursion_antimatter_changed.emit(
		_big_number_to_float(reserve.remaining_seconds),
		_big_number_to_float(reserve.max_seconds),
		reserve.percent()
	)
	var critical: bool = reserve.is_critical()
	if critical != _last_fuel_critical:
		_last_fuel_critical = critical
		incursion_fuel_critical_changed.emit(critical)


static func _big_number_to_float(value: BigNumber) -> float:
	if value == null:
		return 0.0
	return value.mantissa() * pow(10.0, float(value.exponent()))


func step_incursion_controls(
	delta: float, mouse_world_pos: Vector2, keyboard_dir: Vector2, beam_held: bool
) -> void:
	if _active_incursion == null:
		return
	_step_scale_progression(delta)
	if _current_screen != Screen.INCURSION_ZONE_1:
		_force_active_beam_off()
		return
	var prev_phase: int = _active_incursion.beam_state.phase
	var prev_streak: int = _active_incursion.abduction_controller.manual_streak
	var prev_overloaded: bool = _active_incursion.beam_state.is_overloaded
	var released: Array[StringName] = _active_incursion.step_frame(
		delta, mouse_world_pos, keyboard_dir, beam_held
	)
	if _active_incursion.beam_state.phase != prev_phase:
		tractor_beam_phase_changed.emit(
			_active_incursion.beam_state.phase, _active_incursion.beam_state.is_suction_enabled()
		)
	if _active_incursion.beam_state.is_overloaded != prev_overloaded:
		tractor_beam_overload_changed.emit(_active_incursion.beam_state.is_overloaded)
	if not released.is_empty():
		tractor_beam_entities_released.emit(released)
	_emit_abduction_frame_events(prev_streak)
	_emit_threat_frame_events()
	_emit_residual_frame_events()


func _emit_abduction_frame_events(prev_streak: int) -> void:
	var events: AbductionFrameEvents = _active_incursion.get_last_abduction_events()
	if events != null:
		if not events.captured_events.is_empty():
			incursion_biomass_changed.emit(
				_active_incursion.pending_biomass,
				_active_incursion.pending_biomass.format_display()
			)
			for cap: Dictionary in events.captured_events:
				var ent_id: StringName = cap.get("entity_id", &"")
				var reward_disp: String = str(cap.get("reward_display", "0"))
				var w_pos: Vector2 = cap.get("world_pos", Vector2.ZERO)
				var size_m: float = _variant_to_float(cap.get("size_multiplier", 1.0), 1.0)
				entity_abducted_feedback.emit(
					ent_id, reward_disp, w_pos, size_m, _settings.satirical_gore_enabled
				)
		for burst: Dictionary in events.blender_bursts:
			blender_sfx_triggered.emit(
				_variant_to_float(burst.get("pitch_scale", 1.0), 1.0),
				_variant_to_float(burst.get("size_multiplier", 1.0), 1.0)
			)
		_emit_vocal_events(events)
	var current_streak: int = _active_incursion.abduction_controller.manual_streak
	if current_streak != prev_streak:
		incursion_streak_changed.emit(current_streak)


func _emit_threat_frame_events() -> void:
	if _active_incursion == null:
		return
	var t_events: ThreatFrameEvents = _active_incursion.get_last_threat_events()
	if t_events == null or t_events.is_empty():
		return
	for entry: Dictionary in t_events.telegraph_started:
		var t_id_var: Variant = entry.get("threat_id", &"")
		var t_id: StringName = t_id_var if t_id_var is StringName else &""
		var kind_var: Variant = entry.get("threat_kind", 0)
		var kind: int = kind_var if kind_var is int else 0
		var pos_var: Variant = entry.get("position", Vector2.ZERO)
		var pos: Vector2 = pos_var if pos_var is Vector2 else Vector2.ZERO
		threat_telegraph_started.emit(t_id, kind, pos)
	for entry: Dictionary in t_events.attack_launched:
		var a_id_var: Variant = entry.get("threat_id", &"")
		var a_id: StringName = a_id_var if a_id_var is StringName else &""
		var a_kind_var: Variant = entry.get("threat_kind", 0)
		var a_kind: int = a_kind_var if a_kind_var is int else 0
		var a_pos_var: Variant = entry.get("position", Vector2.ZERO)
		var a_pos: Vector2 = a_pos_var if a_pos_var is Vector2 else Vector2.ZERO
		threat_attack_launched.emit(a_id, a_kind, a_pos)
	for entry: Dictionary in t_events.reclassified_passive:
		var r_id_var: Variant = entry.get("threat_id", &"")
		var r_id: StringName = r_id_var if r_id_var is StringName else &""
		var sp_var: Variant = entry.get("species_id", &"")
		var sp_id: StringName = sp_var if sp_var is StringName else &""
		threat_reclassified_passive.emit(r_id, sp_id)
	for entry: Dictionary in t_events.projectiles_spawned:
		var p_id_var: Variant = entry.get("projectile_id", &"")
		var p_id: StringName = p_id_var if p_id_var is StringName else &""
		var p_pos_var: Variant = entry.get("position", Vector2.ZERO)
		var p_pos: Vector2 = p_pos_var if p_pos_var is Vector2 else Vector2.ZERO
		var p_vel_var: Variant = entry.get("velocity", Vector2.ZERO)
		var p_vel: Vector2 = p_vel_var if p_vel_var is Vector2 else Vector2.ZERO
		projectile_spawned.emit(p_id, p_pos, p_vel)
	for entry: Dictionary in t_events.ufo_hits:
		if _active_incursion == null:
			break
		var dmg: float = _variant_to_float(entry.get("damage_percent", 0.0), 0.0)
		var hit_result: Dictionary = _active_incursion.apply_threat_hit(dmg)
		if hit_result.get("applied", false):
			var new_integrity: float = _variant_to_float(
				hit_result.get("new_integrity_percent", _active_incursion.ufo_integrity_percent),
				_active_incursion.ufo_integrity_percent
			)
			var lost_bio_var: Variant = hit_result.get("lost_biomass", null)
			var lost_bio: BigNumber = (
				lost_bio_var if lost_bio_var is BigNumber else BigNumber.zero()
			)
			var lost_scrap_var: Variant = hit_result.get("lost_scrap", null)
			var lost_scrap: BigNumber = (
				lost_scrap_var if lost_scrap_var is BigNumber else BigNumber.zero()
			)
			ufo_threat_hit.emit(dmg, new_integrity, lost_bio, lost_scrap)
			incursion_streak_changed.emit(0)
			incursion_biomass_changed.emit(
				_active_incursion.pending_biomass,
				_active_incursion.pending_biomass.format_display()
			)
			if hit_result.get("triggered_abort", false):
				abort_incursion_emergency()
				break


static func _variant_to_float(val: Variant, fallback: float) -> float:
	if val is float:
		var f: float = val
		return f
	if val is int:
		var i: int = val
		return float(i)
	return fallback


func set_incursion_paused(paused: bool) -> void:
	if _active_incursion == null or _active_incursion.is_finished:
		return
	var prev_phase: int = _active_incursion.beam_state.phase
	var released: Array[StringName] = _active_incursion.set_paused(paused)
	incursion_pause_changed.emit(_active_incursion.is_paused)
	_emit_antimatter_changed()
	_last_fuel_critical = _active_incursion.antimatter.is_critical()
	incursion_fuel_critical_changed.emit(_last_fuel_critical)
	if _active_incursion.beam_state.phase != prev_phase:
		tractor_beam_phase_changed.emit(
			_active_incursion.beam_state.phase, _active_incursion.beam_state.is_suction_enabled()
		)
	if not released.is_empty():
		tractor_beam_entities_released.emit(released)
	if _active_incursion.is_paused:
		_emit_vocal_events(_active_incursion.get_last_abduction_events())


func _emit_vocal_events(events: AbductionFrameEvents) -> void:
	if events == null:
		return
	for started: Dictionary in events.vocal_started:
		var ent_id_var: Variant = started.get("entity_id", &"")
		var ent_id: StringName = ent_id_var if ent_id_var is StringName else &""
		var cat_var: Variant = started.get("species_category", 0)
		var cat: int = cat_var if cat_var is int else 0
		var slot_var: Variant = started.get("slot_index", -1)
		var slot_idx: int = slot_var if slot_var is int else -1
		var pitch: float = _variant_to_float(started.get("pitch_scale", 1.0), 1.0)
		abduction_vocal_started.emit(ent_id, cat, slot_idx, pitch)
	for stopped: Dictionary in events.vocal_stopped:
		var stop_id_var: Variant = stopped.get("entity_id", &"")
		var stop_id: StringName = stop_id_var if stop_id_var is StringName else &""
		var stop_slot_var: Variant = stopped.get("slot_index", -1)
		var stop_slot: int = stop_slot_var if stop_slot_var is int else -1
		abduction_vocal_stopped.emit(stop_id, stop_slot)


func set_tractor_beam_auto_fire(enabled: bool) -> void:
	if _active_incursion == null:
		return
	_active_incursion.beam_state.auto_fire_enabled = enabled


func set_tractor_beam_params(
	effective_width: float, vertical_reach: float, top_width: float = 44.0
) -> void:
	if _active_incursion == null:
		return
	if not is_nan(effective_width) and not is_inf(effective_width) and effective_width > 0.0:
		_active_incursion.beam_state.effective_width = effective_width
	if not is_nan(vertical_reach) and not is_inf(vertical_reach) and vertical_reach > 0.0:
		_active_incursion.beam_state.effective_vertical_reach = vertical_reach
	if not is_nan(top_width) and not is_inf(top_width) and top_width > 0.0:
		_active_incursion.beam_state.top_width = top_width


func set_ufo_tilt_angle(angle_rad: float) -> void:
	if _active_incursion == null:
		return
	_active_incursion.set_ufo_tilt_angle(angle_rad)


func set_incursion_framing_scale(scale: float) -> void:
	if _active_incursion == null:
		return
	_active_incursion.set_framing_scale(scale)


func spawn_incursion_entity(
	entity_id: StringName,
	species: EntitySpeciesDefinition,
	world_pos: Vector2,
	patrol_min_x: float,
	patrol_max_x: float
) -> bool:
	if _active_incursion == null or _active_incursion.is_finished or species == null:
		return false
	var cfg: EntitySpeciesConfig = species.to_config()
	var entity: TerrainEntityState = TerrainEntityState.new()
	var entity_ground_y: float = (
		clampf(world_pos.y, _active_incursion.ground_z_min, _active_incursion.ground_z_max)
		if _active_incursion.belt_scroller_hover_altitude > 0.0
		else _active_incursion.airspace_bounds.ground_y
	)
	entity.reset(entity_id, cfg, world_pos, entity_ground_y, patrol_min_x, patrol_max_x, 1.0)
	_active_incursion.abduction_controller.register_entity(entity)
	return true


func get_incursion_entities() -> Array[TerrainEntityState]:
	if _active_incursion == null:
		return []
	return _active_incursion.abduction_controller.entities


func get_incursion_biomass_display() -> String:
	if _active_incursion == null or _active_incursion.pending_biomass == null:
		return "0"
	return _active_incursion.pending_biomass.format_display()


func get_incursion_manual_streak() -> int:
	if _active_incursion == null:
		return 0
	return _active_incursion.abduction_controller.manual_streak


func set_incursion_abduction_params(params: IncursionAbductionParams) -> void:
	if _active_incursion == null or params == null:
		return
	_active_incursion.abduction_controller.set_params(params)


func request_screen(target_screen: Screen) -> void:
	_current_screen = target_screen
	if target_screen != Screen.INCURSION_ZONE_1:
		_force_active_beam_off()
	screen_requested.emit(target_screen)


func _force_active_beam_off() -> void:
	if _active_incursion == null:
		return
	var prev_phase: int = _active_incursion.beam_state.phase
	var prev_overloaded: bool = _active_incursion.beam_state.is_overloaded
	var released: Array[StringName] = _active_incursion.beam_state.force_off()
	_active_incursion.beam_state.is_overloaded = false
	_active_incursion.tractor_beam_active = false
	if _active_incursion.beam_state.phase != prev_phase:
		tractor_beam_phase_changed.emit(
			_active_incursion.beam_state.phase, _active_incursion.beam_state.is_suction_enabled()
		)
	if prev_overloaded:
		tractor_beam_overload_changed.emit(false)
	if not released.is_empty():
		tractor_beam_entities_released.emit(released)


func notify_save_failed(error_code: Error, user_message: String) -> void:
	save_failed.emit(error_code, user_message)


func notify_notice(kind: NoticeKind, user_message: String) -> void:
	notice_emitted.emit(kind, user_message)


func _ensure_dependencies() -> void:
	if _settings_store == null:
		_settings_store = SettingsStore.new()
	if _save_store == null:
		_save_store = SaveStore.new()
	if _clock == null:
		_clock = ClockProvider.SystemClockProvider.new(
			func() -> int: return int(Time.get_unix_time_from_system())
		)
	if _upgrade_catalog.is_empty():
		_load_upgrade_catalog()


func _run_boot_save_sequence() -> void:
	var boot: Dictionary = _save_store.initialize_on_boot()
	var status_val: int = boot.get("status", SaveEnvelope.StartupSaveStatus.NO_SAVE)
	_startup_save_status = status_val as SaveEnvelope.StartupSaveStatus
	var loaded_state: Variant = boot.get("state", null)
	if loaded_state is GameState:
		_game_state = loaded_state
	else:
		_game_state = null

	match _startup_save_status:
		SaveEnvelope.StartupSaveStatus.RECOVERED_FROM_BACKUP:
			notify_notice(
				NoticeKind.RECOVERED_FROM_BACKUP, "Partida recuperada desde respaldo automático."
			)
		SaveEnvelope.StartupSaveStatus.CORRUPT_UNRECOVERABLE:
			notify_notice(NoticeKind.CORRUPT_SAVE_UNRECOVERABLE, "Archivo de guardado dañado.")
		SaveEnvelope.StartupSaveStatus.NEWER_VERSION_BLOCKED:
			notify_notice(
				NoticeKind.NEWER_SCHEMA_VERSION_BLOCKED,
				"El archivo de guardado pertenece a una versión más reciente. Actualiza el juego."
			)
		_:
			pass


func _format_zone_label(zone_id: StringName) -> String:
	if zone_id == GameState.ZONE_1_MICRO_GARDEN:
		return "Zona 1: Micro / Jardín"
	return String(zone_id)


func configure_debug_tools_enabled(enabled: bool) -> void:
	_debug_tools_enabled = enabled
	if not _debug_tools_enabled:
		_debug_panel_visible = false


func is_debug_tools_enabled() -> bool:
	return _debug_tools_enabled


func is_debug_panel_visible() -> bool:
	return _debug_tools_enabled and _debug_panel_visible


func get_current_screen() -> Screen:
	return _current_screen


func is_incursion_paused() -> bool:
	return _active_incursion != null and _active_incursion.is_paused


func set_modal_active(active: bool) -> void:
	if active:
		_active_modal_count += 1
	else:
		_active_modal_count = maxi(0, _active_modal_count - 1)


func is_modal_active() -> bool:
	return _active_modal_count > 0


func toggle_debug_panel() -> bool:
	if not is_debug_tools_enabled():
		return false
	_debug_panel_visible = not _debug_panel_visible
	debug_panel_toggled.emit(_debug_panel_visible)
	return _debug_panel_visible


func get_debug_telemetry_snapshot(fps: float) -> DebugTelemetrySnapshot:
	return DebugTelemetrySnapshot.from_session_state(fps, _game_state, _active_incursion)


func execute_debug_action(action: DebugHarnessController.Action) -> DebugActionResult:
	var ctx: DebugContext = DebugContext.new()
	match _current_screen:
		Screen.MOTHERSHIP:
			ctx.screen = DebugContext.ScreenState.MOTHERSHIP
		Screen.INCURSION_ZONE_1:
			ctx.screen = DebugContext.ScreenState.INCURSION
		_:
			ctx.screen = DebugContext.ScreenState.MAIN_MENU
	ctx.is_paused = is_incursion_paused()
	ctx.modal_open = is_modal_active()
	ctx.panel_visible = is_debug_panel_visible()
	ctx.has_active_incursion = _active_incursion != null and not _active_incursion.is_finished

	var result: DebugActionResult = DebugHarnessController.execute(
		is_debug_tools_enabled(), ctx, action, _game_state, _active_incursion
	)
	if not result.executed:
		return result

	if result.next_state != null:
		_game_state = result.next_state
		state_changed.emit(_game_state)

		if action == DebugHarnessController.Action.ADVANCE_SCALE and _active_incursion != null:
			_active_incursion.current_scale_level = _game_state.scale_level
			@warning_ignore("return_value_discarded")
			_active_incursion.on_scale_level_changed(_active_incursion.current_scale_level)
			_configure_incursion_residuals_if_needed()
			_apply_upgrade_snapshot()
			_emit_threat_frame_events()
			_emit_residual_frame_events()
			_emit_parallax_hierarchy_changed()

	if (
		action == DebugHarnessController.Action.REFILL_ANTIMATTER
		and _active_incursion != null
		and _active_incursion.antimatter != null
	):
		var rem: float = _bignumber_to_float(_active_incursion.antimatter.remaining_seconds)
		var max_s: float = _bignumber_to_float(_active_incursion.antimatter.max_seconds)
		var pct: float = clampf(rem / max_s, 0.0, 1.0) if max_s > 0.0 else 0.0
		incursion_antimatter_changed.emit(rem, max_s, pct)

	debug_action_executed.emit(result)
	return result


func _bignumber_to_float(bn: BigNumber) -> float:
	if bn == null or bn.is_zero():
		return 0.0
	return bn.mantissa() * pow(10.0, float(bn.exponent()))


func _load_upgrade_catalog() -> void:
	_upgrade_catalog.clear()
	_upgrade_list.clear()
	for path: String in UPGRADE_RESOURCE_PATHS:
		var res: Resource = ResourceLoader.load(path)
		if res is UpgradeDefinition:
			var def: UpgradeDefinition = res
			_upgrade_catalog[def.id] = def
			_upgrade_list.append(def)


func _persist_cycle_update(state: GameState) -> void:
	_emit_persist_result(
		_save_store.write_cycle_update(state), state, "No se pudo guardar el progreso en disco."
	)


func _persist_reset(state: GameState) -> void:
	_emit_persist_result(
		_save_store.write_reset(state), state, "No se pudo guardar el reinicio de partida en disco."
	)


func _emit_persist_result(err: Error, state: GameState, fail_msg: String) -> void:
	if err == OK:
		save_completed.emit(state.last_saved_utc)
	else:
		save_failed.emit(err, fail_msg)
		notice_emitted.emit(NoticeKind.SAVE_WRITE_FAILED, fail_msg)


func _apply_audio_settings(state: SettingsState) -> void:
	_apply_bus_volume(BUS_MASTER, state.master_volume_percent)
	_apply_bus_volume(BUS_MUSIC, state.music_volume_percent)
	_apply_bus_volume(BUS_SFX, state.sfx_volume_percent)


func _apply_bus_volume(bus_name: StringName, percent: int) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var clamped: int = clampi(percent, 0, 100)
	AudioServer.set_bus_mute(idx, clamped == 0)
	if clamped > 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(float(clamped) / 100.0))


func get_current_scale_level() -> int:
	if _active_incursion != null:
		return _active_incursion.current_scale_level
	if _game_state != null:
		return _game_state.scale_level
	return GameState.MIN_SCALE_LEVEL


func get_active_scale_factors() -> ScaleEvolutionTransition.ScaleFactors:
	if _active_incursion != null:
		var st: ScaleEvolutionTransition = _active_incursion.scale_transition
		if st != null and st.is_active and st.current_factors != null:
			return st.current_factors.duplicate_factors()
		var cfg: ScaleProgressionConfig = (
			_active_incursion.scale_progression_config
			if _active_incursion.scale_progression_config != null
			else ScaleProgressionConfig.new()
		)
		return ScaleEvolutionTransition.ScaleFactors.from_config(
			cfg, _active_incursion.current_scale_level
		)
	var default_cfg: ScaleProgressionConfig = ScaleProgressionConfig.new()
	return ScaleEvolutionTransition.ScaleFactors.from_config(default_cfg, get_current_scale_level())


func get_active_drone_scale_mult() -> float:
	return get_active_scale_factors().drone_scale_mult


func get_effective_beam_width() -> float:
	var factors: ScaleEvolutionTransition.ScaleFactors = get_active_scale_factors()
	return TractorBeamState.compute_effective_width(
		TractorBeamState.DEFAULT_EFFECTIVE_WIDTH, factors.beam_width_mult, 1.0
	)


func get_effective_suction_capacity_mult() -> float:
	return get_active_scale_factors().suction_capacity_mult


func get_active_residual_batch_controller() -> ResidualBatchController:
	if _active_incursion == null:
		return null
	return _active_incursion.residual_batch_controller


func get_active_parallax_layers() -> Array[ParallaxHierarchy.DepthLayerSnapshot]:
	var zone_id: StringName = (
		_game_state.active_zone if _game_state != null else GameState.ZONE_1_MICRO_GARDEN
	)
	var profile: ParallaxProfile = (
		_active_parallax_profile
		if _active_parallax_profile != null
		else _resolve_parallax_profile(zone_id)
	)
	return _parallax_hierarchy.active_layers(get_current_scale_level(), profile)


func _resolve_parallax_profile(zone_id: StringName) -> ParallaxProfile:
	var zone_path: String = (
		ZONE_2_DEFINITION_PATH if zone_id == GameState.ZONE_2_FARM else ZONE_1_DEFINITION_PATH
	)
	var zone_res: Resource = ResourceLoader.load(zone_path)
	if zone_res is ZoneDefinition:
		var zone_def: ZoneDefinition = zone_res
		if zone_def.parallax_profile != null:
			var linked: ParallaxProfile = zone_def.parallax_profile
			if linked.depth_slots.is_empty():
				linked.sanitize()
			return linked
	var path: String = (
		PARALLAX_PROFILE_FARM_PATH
		if zone_id == GameState.ZONE_2_FARM
		else PARALLAX_PROFILE_GARDEN_PATH
	)
	var res: Resource = ResourceLoader.load(path)
	if res is ParallaxProfile:
		var profile: ParallaxProfile = res
		if profile.depth_slots.is_empty():
			profile.sanitize()
		return profile
	var fallback: ParallaxProfile = ParallaxProfile.new()
	fallback.sanitize()
	return fallback


func _emit_parallax_hierarchy_changed() -> void:
	var active_scale: int = get_current_scale_level()
	parallax_hierarchy_changed.emit(active_scale, get_active_parallax_layers())


func _configure_incursion_residuals_if_needed() -> void:
	if _active_incursion == null:
		return
	var active_scale: int = _active_incursion.current_scale_level
	if active_scale < 2:
		return
	var prev_scale: int = active_scale - 1
	var zone_path: String = (
		ZONE_2_DEFINITION_PATH
		if _active_incursion.zone_id == GameState.ZONE_2_FARM
		else ZONE_1_DEFINITION_PATH
	)
	var prev_zone_cfg: ZoneConfig = null
	var z_res: Resource = ResourceLoader.load(zone_path)
	if z_res is ZoneDefinition:
		var z_def: ZoneDefinition = z_res
		prev_zone_cfg = z_def.to_config()
	_active_incursion.configure_residual_scale(prev_scale, prev_zone_cfg)


func _emit_residual_frame_events() -> void:
	if _active_incursion == null or _active_incursion.last_residual_events == null:
		return
	var r_events: ResidualFrameEvents = _active_incursion.last_residual_events
	if not r_events.spawn_batch.is_empty():
		residual_batch_spawned.emit(r_events.spawn_batch)
	if not r_events.recycled.is_empty():
		residual_recycled.emit(r_events.recycled)
	if not r_events.purged.is_empty():
		residual_purged.emit(r_events.purged)


func get_irreversible_scrap_floor() -> BigNumber:
	if _game_state != null and _game_state.irreversible_scrap_floor != null:
		return _game_state.irreversible_scrap_floor
	return BigNumber.zero()


func get_effective_scrap() -> BigNumber:
	var base: BigNumber = BigNumber.zero()
	if _game_state != null:
		var s: BigNumber = _game_state.scrap if _game_state.scrap != null else BigNumber.zero()
		var f: BigNumber = get_irreversible_scrap_floor()
		base = BigNumber.max_val(s, f)
	if _active_incursion != null and _active_incursion.pending_scrap != null:
		return base.add(_active_incursion.pending_scrap)
	return base


func abort_incursion_emergency() -> void:
	if _active_incursion == null:
		return
	_active_incursion.finish(IncursionSession.FinishReason.ABORTO_EMERGENCIA)
	if _game_state != null:
		_game_state = _game_state.liquidate_incursion(
			_active_incursion, IncursionSession.FinishReason.ABORTO_EMERGENCIA, _clock.now_utc()
		)
		_persist_cycle_update(_game_state)
		state_changed.emit(_game_state)
	_active_incursion = null
	incursion_ended.emit(true)
	request_screen(Screen.MOTHERSHIP)


func _step_scale_progression(delta: float) -> void:
	if _active_incursion == null:
		return
	var prev_scale: int = (
		_game_state.scale_level if _game_state != null else _active_incursion.current_scale_level
	)
	var effective_scrap: BigNumber = get_effective_scrap()
	if _active_incursion.scale_progression_config != null:
		var max_scale: int = mini(ScaleProgressionConfig.MAX_SCALE, GameState.MAX_SCALE_LEVEL)
		var target_scale: int = _active_incursion.scale_progression_config.resolve_target_scale(
			prev_scale, effective_scrap, max_scale
		)
		if target_scale > prev_scale:
			_active_incursion.current_scale_level = target_scale
			var reanchored: bool = false
			var st_ref: ScaleEvolutionTransition = _active_incursion.scale_transition
			if st_ref != null:
				if not st_ref.is_active or st_ref.to_scale != target_scale:
					reanchored = st_ref.start(
						prev_scale, target_scale, _active_incursion.scale_progression_config
					)
			if _game_state != null:
				_game_state.scale_level = maxi(_game_state.scale_level, target_scale)
				_game_state.irreversible_scrap_floor = BigNumber.max_val(
					_game_state.irreversible_scrap_floor, effective_scrap
				)
				_persist_cycle_update(_game_state)
			if reanchored:
				scale_evolution_reanchored.emit(prev_scale, target_scale)
			else:
				scale_evolution_started.emit(prev_scale, target_scale)
			@warning_ignore("return_value_discarded")
			_active_incursion.on_scale_level_changed(target_scale)
			_configure_incursion_residuals_if_needed()
			_apply_upgrade_snapshot()
			_emit_threat_frame_events()
			_emit_residual_frame_events()
			_emit_parallax_hierarchy_changed()

	var st: ScaleEvolutionTransition = _active_incursion.scale_transition
	if st != null and st.is_active:
		var completed: bool = _active_incursion.step_scale_transition(delta)
		var factors: ScaleEvolutionTransition.ScaleFactors = st.current_factors
		(
			scale_evolution_progressed
			. emit(
				st.progress,
				factors.ufo_visual_scale,
				factors.beam_width_mult,
				factors.framing_scale,
			)
		)
		if completed:
			scale_evolution_completed.emit(_active_incursion.current_scale_level)
