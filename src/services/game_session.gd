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

var _settings_store: SettingsStore = null
var _clock: ClockProvider = null
var _settings: SettingsState = SettingsState.create_defaults()
var _game_state: GameState = null
var _active_incursion: IncursionSession = null
var _engine: SimulationEngine = SimulationEngine.new()
var _antimatter_active: bool = false
var _antimatter_seconds: float = 0.0
var _antimatter_max_seconds: float = 0.0


func _ready() -> void:
	_ensure_dependencies()
	_settings = _settings_store.load_settings()
	_apply_audio_settings(_settings)


func _process(delta: float) -> void:
	if not _antimatter_active:
		return
	var ticks: int = _engine.advance_frame(delta)
	if ticks <= 0:
		return
	_antimatter_seconds = SimulationEngine.step_antimatter(
		_antimatter_seconds, ticks, _antimatter_max_seconds
	)
	if _active_incursion != null and not _active_incursion.is_finished:
		_active_incursion.apply_antimatter_tick(float(ticks) * SimulationEngine.FIXED_TICK_SECONDS)


func configure_dependencies(settings_store: SettingsStore, clock: ClockProvider) -> void:
	_settings_store = settings_store
	_clock = clock


func is_bootstrap_ready() -> bool:
	return _settings_store != null and _clock != null


func get_settings() -> SettingsState:
	return _settings


func get_game_state() -> GameState:
	if _game_state == null:
		return null
	return _game_state.duplicate_state()


func get_active_incursion() -> IncursionSession:
	if _active_incursion == null:
		return null
	return _active_incursion.duplicate_state()


func requires_new_game_confirmation() -> bool:
	return _game_state != null


func start_new_game(confirmed_overwrite: bool = false) -> bool:
	_ensure_dependencies()
	if requires_new_game_confirmation() and not confirmed_overwrite:
		return false
	_game_state = GameState.create_new_game(_clock.now_utc())
	_active_incursion = IncursionSession.create_zone_1()
	start_antimatter_countdown(
		_active_incursion.antimatter_seconds, _active_incursion.max_antimatter_seconds
	)
	state_changed.emit(_game_state.duplicate_state())
	incursion_started.emit(_active_incursion.duplicate_state())
	screen_requested.emit(Screen.INCURSION_ZONE_1)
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
	_antimatter_max_seconds = maxf(max_seconds, 0.0)
	_antimatter_seconds = clampf(current_seconds, 0.0, _antimatter_max_seconds)
	_engine.reset_accumulator()
	_antimatter_active = true


func stop_antimatter_countdown() -> void:
	_antimatter_active = false
	_engine.reset_accumulator()


func get_tracked_antimatter_seconds() -> float:
	return _antimatter_seconds


func request_screen(target_screen: Screen) -> void:
	screen_requested.emit(target_screen)


func notify_state_changed(current_state: GameState) -> void:
	state_changed.emit(current_state)


func notify_incursion_started(session: IncursionSession) -> void:
	incursion_started.emit(session)


func notify_incursion_ended(was_aborted: bool) -> void:
	incursion_ended.emit(was_aborted)


func notify_upgrade_purchased(upgrade_id: StringName, new_level: int) -> void:
	upgrade_purchased.emit(upgrade_id, new_level)


func notify_prestige_completed(total_chromosomes: BigNumber) -> void:
	prestige_completed.emit(total_chromosomes)


func notify_save_completed(saved_utc: int) -> void:
	save_completed.emit(saved_utc)


func notify_save_failed(error_code: Error, user_message: String) -> void:
	save_failed.emit(error_code, user_message)


func notify_notice(kind: NoticeKind, user_message: String) -> void:
	notice_emitted.emit(kind, user_message)


func _ensure_dependencies() -> void:
	if _settings_store == null:
		_settings_store = SettingsStore.new()
	if _clock == null:
		_clock = ClockProvider.SystemClockProvider.new(
			func() -> int: return int(Time.get_unix_time_from_system())
		)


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
