extends CanvasLayer

@onready var _telemetry_panel: PanelContainer = %TelemetryPanel
@onready var _fps_entities_label: Label = %FpsEntitiesLabel
@onready var _scale_label: Label = %ScaleLabel
@onready var _antimatter_label: Label = %AntimatterLabel
@onready var _resources_label: Label = %ResourcesLabel
@onready var _ufo_label: Label = %UfoLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not GameSession.debug_panel_toggled.is_connected(_on_debug_panel_toggled):
		var err: Error = GameSession.debug_panel_toggled.connect(_on_debug_panel_toggled)
		assert(err == OK)
	_apply_panel_visibility(GameSession.is_debug_panel_visible())


func _exit_tree() -> void:
	if GameSession.debug_panel_toggled.is_connected(_on_debug_panel_toggled):
		GameSession.debug_panel_toggled.disconnect(_on_debug_panel_toggled)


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


func _process(_delta: float) -> void:
	if not _telemetry_panel.visible:
		return
	_refresh_telemetry()


func _on_debug_panel_toggled(is_visible: bool) -> void:
	_apply_panel_visibility(is_visible)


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
