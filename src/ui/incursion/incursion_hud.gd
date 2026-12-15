extends MarginContainer

const BioUiPalette = preload("res://src/ui/shared/bio_ui_palette.gd")

const DEFAULT_ZONE_TEXT: String = "Zona 1: Micro / Jardín (1x)"
const ANTIMATTER_WARNING_THRESHOLD_PCT: float = 20.0
const WARNING_BLINK_SPEED_RAD: float = 12.0
const POP_SCALE: Vector2 = Vector2(1.24, 1.24)
const POP_UP_DURATION_SEC: float = 0.07
const POP_DOWN_DURATION_SEC: float = 0.11

var _last_biomass_display: String = ""
var _last_scrap_display: String = ""
var _initialized_counters: bool = false
var _is_paused: bool = false
var _is_antimatter_warning: bool = false
var _warning_blink_phase: float = 0.0
var _biomass_pop_tween: Tween = null
var _scrap_pop_tween: Tween = null
var _scale_label: Label = null
var _scale_progress_bar: ProgressBar = null

@onready var _hud_panel: PanelContainer = %HudPanel
@onready var _zone_label: Label = %ZoneLabel
@onready var _antimatter_label: Label = %AntimatterLabel
@onready var _antimatter_bar: ProgressBar = %AntimatterBar
@onready var _fuel_critical_label: Label = %FuelCriticalLabel
@onready var _integrity_label: Label = %IntegrityLabel
@onready var _biomass_label: Label = %BiomassLabel
@onready var _scrap_label: Label = %ScrapLabel
@onready var _streak_label: Label = %StreakLabel


func _ready() -> void:
	_apply_scifi_theme()
	_zone_label.text = DEFAULT_ZONE_TEXT
	_connect_session_signals()
	var active: IncursionSession = GameSession.get_active_incursion()
	sync_from_session(active)
	_update_biomass(GameSession.get_incursion_biomass_display(), false)
	_update_scrap(_resolve_scrap_display(active), false)
	_update_streak(GameSession.get_incursion_manual_streak())
	_initialized_counters = true


func _exit_tree() -> void:
	_disconnect_session_signals()


func _process(delta: float) -> void:
	if _is_paused:
		return
	var active: IncursionSession = GameSession.get_active_incursion()
	sync_from_session(active)
	_update_scrap(_resolve_scrap_display(active), _initialized_counters)
	_update_warning_blink(delta)


func _apply_scifi_theme() -> void:
	_hud_panel.add_theme_stylebox_override(
		&"panel",
		BioUiPalette.create_panel_style(BioUiPalette.PANEL_BG_HUD, BioUiPalette.CYAN_PRIMARY, 4, 14)
	)
	BioUiPalette.apply_comic_label_style(_zone_label, BioUiPalette.CYAN_PRIMARY, 18, 5)
	BioUiPalette.apply_comic_label_style(_antimatter_label, BioUiPalette.TEXT_PRIMARY, 18, 5)
	BioUiPalette.apply_comic_label_style(_fuel_critical_label, BioUiPalette.DANGER_RED, 18, 6)
	BioUiPalette.apply_comic_label_style(_integrity_label, BioUiPalette.TEXT_PRIMARY, 18, 5)
	BioUiPalette.apply_comic_label_style(_biomass_label, BioUiPalette.BIOMASS_NEON, 19, 6)
	_ensure_scrap_scale_widgets()
	BioUiPalette.apply_comic_label_style(_scrap_label, BioUiPalette.SCRAP_AMBER, 19, 6)
	BioUiPalette.apply_comic_label_style(_streak_label, BioUiPalette.COMIC_YELLOW, 18, 5)
	BioUiPalette.apply_progress_bar_style(_antimatter_bar, BioUiPalette.CYAN_PRIMARY)


func sync_from_session(incursion: IncursionSession) -> void:
	if incursion == null:
		_antimatter_label.text = "Antimateria: 20.0 s"
		_antimatter_bar.value = 0.0
		_fuel_critical_label.visible = false
		_integrity_label.text = "Integridad: 100%"
		_set_antimatter_warning(false)
		return
	var pct_100: float = clampf(incursion.antimatter.percent_100(), 0.0, 100.0)
	_antimatter_label.text = "Antimateria: %.1f s" % _antimatter_seconds(incursion)
	_antimatter_bar.value = pct_100
	_fuel_critical_label.visible = incursion.antimatter.is_critical()
	_set_antimatter_warning(
		pct_100 < ANTIMATTER_WARNING_THRESHOLD_PCT and not incursion.is_retreating
	)
	_integrity_label.text = (
		"Integridad: %d%%" % int(roundf(clampf(incursion.ufo_integrity_percent, 0.0, 100.0)))
	)


func _antimatter_seconds(incursion: IncursionSession) -> float:
	var remaining: BigNumber = incursion.antimatter.remaining_seconds
	return maxf(remaining.mantissa() * pow(10.0, float(remaining.exponent())), 0.0)


func _resolve_scrap_display(incursion: IncursionSession) -> String:
	if incursion == null or incursion.pending_scrap == null:
		return "0"
	return incursion.pending_scrap.format_display()


func _set_antimatter_warning(is_warning: bool) -> void:
	if _is_antimatter_warning == is_warning:
		return
	_is_antimatter_warning = is_warning
	if not _is_antimatter_warning:
		_warning_blink_phase = 0.0
		_antimatter_label.modulate = Color.WHITE
		_antimatter_bar.modulate = Color.WHITE
		_antimatter_bar.rotation_degrees = 0.0
		_antimatter_bar.scale = Vector2.ONE
		_fuel_critical_label.modulate = Color.WHITE
		BioUiPalette.apply_progress_bar_style(_antimatter_bar, BioUiPalette.CYAN_PRIMARY)
	else:
		BioUiPalette.apply_progress_bar_style(_antimatter_bar, BioUiPalette.DANGER_RED)


func _update_warning_blink(delta: float) -> void:
	if not _is_antimatter_warning:
		return
	_warning_blink_phase = fmod(_warning_blink_phase + (delta * 26.0), TAU)
	var blink: float = 0.45 + (0.55 * (0.5 + 0.5 * sin(_warning_blink_phase)))
	var alert_tint: Color = Color(1.0, 0.30 + 0.70 * blink, 0.35 + 0.65 * blink, 1.0)
	_antimatter_label.modulate = alert_tint
	_antimatter_bar.pivot_offset = _antimatter_bar.size * 0.5
	_antimatter_bar.rotation_degrees = sin(_warning_blink_phase * 2.0) * 3.8
	var stretch: float = 1.0 + sin(_warning_blink_phase) * 0.06
	_antimatter_bar.scale = Vector2(stretch, 2.0 - stretch)
	_antimatter_bar.modulate = Color(1.0, 0.65 + 0.35 * blink, 0.65 + 0.35 * blink, 1.0)
	_fuel_critical_label.modulate = Color(1.0, 1.0, 1.0, blink)


func _connect_session_signals() -> void:
	if not GameSession.incursion_started.is_connected(_on_incursion_started):
		var err_started: Error = GameSession.incursion_started.connect(_on_incursion_started)
		assert(err_started == OK)
	if not GameSession.incursion_biomass_changed.is_connected(_on_incursion_biomass_changed):
		var err_bio: Error = GameSession.incursion_biomass_changed.connect(
			_on_incursion_biomass_changed
		)
		assert(err_bio == OK)
	if not GameSession.incursion_hud_scrap_updated.is_connected(_on_incursion_hud_scrap_updated):
		var err_scrap: Error = GameSession.incursion_hud_scrap_updated.connect(
			_on_incursion_hud_scrap_updated
		)
		assert(err_scrap == OK)
	if not GameSession.incursion_streak_changed.is_connected(_on_incursion_streak_changed):
		var err_streak: Error = GameSession.incursion_streak_changed.connect(
			_on_incursion_streak_changed
		)
		assert(err_streak == OK)
	if not GameSession.incursion_pause_changed.is_connected(_on_incursion_pause_changed):
		var err_pause: Error = GameSession.incursion_pause_changed.connect(
			_on_incursion_pause_changed
		)
		assert(err_pause == OK)
	if not GameSession.incursion_antimatter_changed.is_connected(_on_incursion_antimatter_changed):
		var err_am: Error = GameSession.incursion_antimatter_changed.connect(
			_on_incursion_antimatter_changed
		)
		assert(err_am == OK)
	if not GameSession.incursion_fuel_critical_changed.is_connected(
		_on_incursion_fuel_critical_changed
	):
		var err_crit: Error = GameSession.incursion_fuel_critical_changed.connect(
			_on_incursion_fuel_critical_changed
		)
		assert(err_crit == OK)
	if not GameSession.incursion_retreat_started.is_connected(_on_incursion_retreat_started):
		var err_retreat: Error = GameSession.incursion_retreat_started.connect(
			_on_incursion_retreat_started
		)
		assert(err_retreat == OK)
	if not GameSession.ufo_threat_hit.is_connected(_on_ufo_threat_hit):
		var err_hit: Error = GameSession.ufo_threat_hit.connect(_on_ufo_threat_hit)
		assert(err_hit == OK)


func _disconnect_session_signals() -> void:
	if GameSession.incursion_started.is_connected(_on_incursion_started):
		GameSession.incursion_started.disconnect(_on_incursion_started)
	if GameSession.incursion_biomass_changed.is_connected(_on_incursion_biomass_changed):
		GameSession.incursion_biomass_changed.disconnect(_on_incursion_biomass_changed)
	if GameSession.incursion_hud_scrap_updated.is_connected(_on_incursion_hud_scrap_updated):
		GameSession.incursion_hud_scrap_updated.disconnect(_on_incursion_hud_scrap_updated)
	if GameSession.incursion_streak_changed.is_connected(_on_incursion_streak_changed):
		GameSession.incursion_streak_changed.disconnect(_on_incursion_streak_changed)
	if GameSession.incursion_pause_changed.is_connected(_on_incursion_pause_changed):
		GameSession.incursion_pause_changed.disconnect(_on_incursion_pause_changed)
	if GameSession.incursion_antimatter_changed.is_connected(_on_incursion_antimatter_changed):
		GameSession.incursion_antimatter_changed.disconnect(_on_incursion_antimatter_changed)
	if GameSession.incursion_fuel_critical_changed.is_connected(
		_on_incursion_fuel_critical_changed
	):
		GameSession.incursion_fuel_critical_changed.disconnect(_on_incursion_fuel_critical_changed)
	if GameSession.incursion_retreat_started.is_connected(_on_incursion_retreat_started):
		GameSession.incursion_retreat_started.disconnect(_on_incursion_retreat_started)
	if GameSession.ufo_threat_hit.is_connected(_on_ufo_threat_hit):
		GameSession.ufo_threat_hit.disconnect(_on_ufo_threat_hit)


func _on_incursion_started(session: IncursionSession) -> void:
	_is_paused = false
	_integrity_label.modulate = Color.WHITE
	sync_from_session(session)
	_update_biomass(GameSession.get_incursion_biomass_display(), false)
	_update_scrap(_resolve_scrap_display(session), false)


func _on_ufo_threat_hit(
	_damage_percent: float,
	new_integrity_percent: float,
	_lost_biomass: BigNumber,
	_lost_scrap: BigNumber
) -> void:
	var clamped_pct: float = clampf(new_integrity_percent, 0.0, 100.0)
	_integrity_label.text = "Integridad: %d%%" % int(roundf(clamped_pct))
	_integrity_label.modulate = BioUiPalette.DANGER_RED
	var target_color: Color = BioUiPalette.DANGER_RED if clamped_pct <= 25.0 else Color.WHITE
	var tween: Tween = create_tween()
	@warning_ignore("return_value_discarded")
	tween.tween_property(_integrity_label, "modulate", target_color, 0.25)
	_update_streak(GameSession.get_incursion_manual_streak())


func _on_incursion_biomass_changed(_pending_biomass: BigNumber, formatted_display: String) -> void:
	_update_biomass(formatted_display, _initialized_counters)


func _on_incursion_streak_changed(manual_streak: int) -> void:
	_update_streak(manual_streak)


func _on_incursion_pause_changed(is_paused: bool) -> void:
	_is_paused = is_paused
	if _is_paused:
		if _biomass_pop_tween != null and _biomass_pop_tween.is_valid():
			_biomass_pop_tween.pause()
		if _scrap_pop_tween != null and _scrap_pop_tween.is_valid():
			_scrap_pop_tween.pause()
	else:
		if _biomass_pop_tween != null and _biomass_pop_tween.is_valid():
			_biomass_pop_tween.play()
		if _scrap_pop_tween != null and _scrap_pop_tween.is_valid():
			_scrap_pop_tween.play()
	sync_from_session(GameSession.get_active_incursion())


func _on_incursion_antimatter_changed(
	remaining_seconds: float, _max_seconds: float, percent: float
) -> void:
	var pct_100: float = clampf(percent * 100.0, 0.0, 100.0)
	_antimatter_label.text = "Antimateria: %.1f s" % maxf(remaining_seconds, 0.0)
	_antimatter_bar.value = pct_100
	_set_antimatter_warning(pct_100 < ANTIMATTER_WARNING_THRESHOLD_PCT)


func _on_incursion_fuel_critical_changed(is_critical: bool) -> void:
	_fuel_critical_label.visible = is_critical


func _on_incursion_retreat_started(_reason: int) -> void:
	_fuel_critical_label.visible = false
	_set_antimatter_warning(false)


func _update_biomass(formatted_display: String, animate_pop: bool) -> void:
	_biomass_label.text = "Biomasa: %s" % formatted_display
	if animate_pop and formatted_display != _last_biomass_display and formatted_display != "0":
		_trigger_counter_pop(_biomass_label, true)
	_last_biomass_display = formatted_display


func _update_scrap(formatted_display: String, animate_pop: bool) -> void:
	_scrap_label.text = "Chatarra: %s" % formatted_display
	if animate_pop and formatted_display != _last_scrap_display and formatted_display != "0":
		_trigger_counter_pop(_scrap_label, false)
	_last_scrap_display = formatted_display


func _ensure_scrap_scale_widgets() -> void:
	if _scale_label != null or _biomass_label == null:
		return
	var parent_node: Node = _biomass_label.get_parent()
	if parent_node == null:
		return
	_scale_label = Label.new()
	_scale_label.name = "ScaleLabel"
	_scale_label.text = "Escala %d" % GameSession.get_current_scale_level()
	parent_node.add_child(_scale_label)

	_scale_progress_bar = ProgressBar.new()
	_scale_progress_bar.name = "ScaleProgressBar"
	_scale_progress_bar.min_value = 0.0
	_scale_progress_bar.max_value = 1.0
	_scale_progress_bar.value = 0.0
	_scale_progress_bar.show_percentage = false
	_scale_progress_bar.custom_minimum_size = Vector2(120.0, 10.0)
	parent_node.add_child(_scale_progress_bar)


func _on_incursion_hud_scrap_updated(
	pending_scrap: BigNumber, current_scale: int, progress_ratio: float
) -> void:
	if _scrap_label != null:
		var formatted: String = pending_scrap.format_display() if pending_scrap != null else "0"
		_update_scrap(formatted, true)
	if _scale_label != null:
		_scale_label.text = "Escala %d" % current_scale
	if _scale_progress_bar != null:
		_scale_progress_bar.value = clampf(progress_ratio, 0.0, 1.0)


func _trigger_counter_pop(label: Label, is_biomass: bool) -> void:
	if _is_paused:
		return
	label.pivot_offset = label.size * 0.5
	var active_tween: Tween = _biomass_pop_tween if is_biomass else _scrap_pop_tween
	if active_tween != null and active_tween.is_valid():
		active_tween.kill()
	var tween: Tween = label.create_tween()
	@warning_ignore("return_value_discarded")
	tween.set_trans(Tween.TRANS_QUAD)
	@warning_ignore("return_value_discarded")
	tween.set_ease(Tween.EASE_OUT)
	@warning_ignore("return_value_discarded")
	tween.tween_property(label, "scale", Vector2(1.28, 0.80), 0.05)
	@warning_ignore("return_value_discarded")
	tween.set_trans(Tween.TRANS_BACK)
	@warning_ignore("return_value_discarded")
	tween.tween_property(label, "scale", Vector2(0.92, 1.18), 0.06)
	@warning_ignore("return_value_discarded")
	tween.tween_property(label, "scale", Vector2.ONE, 0.09)
	if is_biomass:
		_biomass_pop_tween = tween
	else:
		_scrap_pop_tween = tween


func _update_streak(manual_streak: int) -> void:
	var clamped_streak: int = maxi(manual_streak, 0)
	_streak_label.visible = clamped_streak >= 1
	_streak_label.text = "Racha: x%d" % clamped_streak
