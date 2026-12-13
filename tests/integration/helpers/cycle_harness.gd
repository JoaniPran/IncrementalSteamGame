class_name CycleHarness
extends RefCounted

const GameSessionScript = preload("res://src/services/game_session.gd")
const TEST_SETTINGS_PREFIX: String = "user://test_cycle_settings_"

var _sandbox: SaveSandbox = SaveSandbox.new()
var _settings_store: SettingsStore = null
var _settings_path: String = ""
var _clock: ClockProvider.MockClockProvider = null
var _session: GameSessionScript = null


func _init() -> void:
	_settings_path = "%s%d.cfg" % [TEST_SETTINGS_PREFIX, Time.get_ticks_usec()]
	_settings_store = SettingsStore.new(_settings_path)
	_clock = ClockProvider.MockClockProvider.new(1796683200)


func attach(parent: Node) -> GameSessionScript:
	_session = GameSessionScript.new()
	_session.configure_dependencies(_settings_store, _clock)
	_session.configure_save_store(_sandbox.make_store())
	parent.add_child(_session)
	# The harness drives _process manually so frame deltas stay deterministic.
	_session.set_process(false)
	return _session


func get_session() -> GameSessionScript:
	return _session


func get_settings_store() -> SettingsStore:
	return _settings_store


func get_clock() -> ClockProvider.MockClockProvider:
	return _clock


func get_save_sandbox() -> SaveSandbox:
	return _sandbox


func advance(frames: int, delta: float) -> void:
	if _session == null:
		return
	for _frame: int in range(maxi(frames, 0)):
		_session._process(delta)


func cleanup() -> void:
	if _session != null:
		var parent_node: Node = _session.get_parent()
		if parent_node != null:
			parent_node.remove_child(_session)
		_session.free()
		_session = null
	_sandbox.cleanup()
	if FileAccess.file_exists(_settings_path):
		if DirAccess.remove_absolute(_settings_path) != OK:
			push_warning("Could not remove cycle settings: %s" % _settings_path)
