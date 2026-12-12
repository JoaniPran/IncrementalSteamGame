extends CanvasLayer

const CONFIRMATION_DURATION_SECONDS: float = 2.0

@onready var _telemetry_panel: PanelContainer = %TelemetryPanel
@onready var _fps_entities_label: Label = %FpsEntitiesLabel
@onready var _scale_label: Label = %ScaleLabel
@onready var _antimatter_label: Label = %AntimatterLabel
@onready var _resources_label: Label = %ResourcesLabel
@onready var _ufo_label: Label = %UfoLabel
@onready var _confirmation_label: Label = %ConfirmationLabel

var _confirmation_remaining_seconds: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not GameSession.debug_panel_toggled.is_connected(_on_debug_panel_toggled):
		var err: Error = GameSession.debug_panel_toggled.connect(_on_debug_panel_toggled)
		assert(err == OK)
	if not GameSession.debug_action_executed.is_connected(_on_debug_action_executed):
		var action_err: Error = GameSession.debug_action_executed.connect(_on_debug_action_executed)
		assert(action_err == OK)
	_apply_panel_visibility(GameSession.is_debug_panel_visible())


func _exit_tree() -> void:
	if GameSession.debug_panel_toggled.is_connected(_on_debug_panel_toggled):
		GameSession.debug_panel_toggled.disconnect(_on_debug_panel_toggled)
	if GameSession.debug_action_executed.is_connected(_on_debug_action_executed):
		GameSession.debug_action_executed.disconnect(_on_debug_action_executed)


func _input(event: InputEvent) -> void:
	if not GameSession.is_debug_tools_enabled():
		return
	if not (event is InputEventKey):
		return
	var key_event: InputEventKey = event
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_F1 or key_event.keycode == KEY_QUOTELEFT:
		@warning_ignore("return_value_discarded")
		GameSession.toggle_debug_panel()
		get_viewport().set_input_as_handled()
		return

	var action: DebugHarnessController.Action = _action_for_keycode(key_event.keycode)
	if action == DebugHarnessController.Action.NONE:
		return
	var result: DebugActionResult = GameSession.execute_debug_action(action)
	if result.executed:
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _telemetry_panel.visible:
		return
	if _confirmation_remaining_seconds > 0.0:
		_confirmation_remaining_seconds = maxf(0.0, _confirmation_remaining_seconds - delta)
		if _confirmation_remaining_seconds <= 0.0:
			_confirmation_label.visible = false
			_confirmation_label.text = ""
	_refresh_telemetry()


func _on_debug_panel_toggled(is_visible: bool) -> void:
	_apply_panel_visibility(is_visible)


func _on_debug_action_executed(result: DebugActionResult) -> void:
	if result == null or not result.executed:
		return
	_confirmation_label.text = result.confirmation_text
	_confirmation_label.visible = result.confirmation_text != ""
	_confirmation_remaining_seconds = CONFIRMATION_DURATION_SECONDS
	if _telemetry_panel.visible:
		_refresh_telemetry()


func _action_for_keycode(keycode: Key) -> DebugHarnessController.Action:
	match keycode:
		KEY_F2:
			return DebugHarnessController.Action.INJECT_BIOMASS
		KEY_F3:
			return DebugHarnessController.Action.INJECT_SCRAP
		KEY_F4:
			return DebugHarnessController.Action.INJECT_CHROMOSOMES
		KEY_F5:
			return DebugHarnessController.Action.REFILL_ANTIMATTER
		KEY_F6:
			return DebugHarnessController.Action.ADVANCE_SCALE
		_:
			return DebugHarnessController.Action.NONE


func _apply_panel_visibility(is_visible: bool) -> void:
	_telemetry_panel.visible = is_visible
	set_process(is_visible)
	if is_visible:
		_refresh_telemetry()


func _refresh_telemetry() -> void:
	var snapshot: DebugTelemetrySnapshot = GameSession.get_debug_telemetry_snapshot(
		Engine.get_frames_per_second()
	)
	_fps_entities_label.text = (
		"FPS: %.1f | Entities: %d" % [snapshot.fps, snapshot.active_entities_count]
	)
	_scale_label.text = (
		"Scale: %d | Framing: %.2fx" % [snapshot.scale_level, snapshot.framing_scale]
	)
	if snapshot.has_active_incursion:
		_antimatter_label.text = (
			"Antimatter: %.1fs / %.1fs"
			% [snapshot.antimatter_remaining_seconds, snapshot.antimatter_max_seconds]
		)
		var beam_text: String = "ON" if snapshot.tractor_beam_active else "OFF"
		_ufo_label.text = (
			"UFO: (%.0f, %.0f) v(%.0f, %.0f) | Beam: %s"
			% [
				snapshot.ufo_position.x,
				snapshot.ufo_position.y,
				snapshot.ufo_velocity.x,
				snapshot.ufo_velocity.y,
				beam_text,
			]
		)
	else:
		_antimatter_label.text = "Antimatter: --"
		_ufo_label.text = "UFO: --"
	_resources_label.text = (
		"Bio: %s | Scrap: %s (Floor: %s) | Chr: %s"
		% [
			snapshot.biomass_display,
			snapshot.scrap_display,
			snapshot.irreversible_scrap_floor_display,
			snapshot.chromosomes_display,
		]
	)
