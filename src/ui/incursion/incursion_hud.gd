extends MarginContainer

const BioUiPalette = preload("res://src/ui/shared/bio_ui_palette.gd")

const DEFAULT_ZONE_TEXT: String = "Zona 1: Micro / Jardín (1x)"
const CRITICAL_TEXT: String = "Antimateria Crítica"
const CRITICAL_VIOLET: Color = Color("#9D4EDD")
const WARNING_BLINK_SPEED_RAD: float = 12.0
const ALARM_SFX_SAMPLE_RATE: int = 22050
const ALARM_SFX_DURATION_SEC: float = 0.08
const ALARM_SFX_FREQ_HZ: float = 880.0
const ALARM_SFX_AMPLITUDE: float = 0.28
const ALARM_SFX_FADE_FRACTION: float = 0.15
const POP_SCALE: Vector2 = Vector2(1.24, 1.24)
const POP_UP_DURATION_SEC: float = 0.07
const POP_DOWN_DURATION_SEC: float = 0.11

@export var critical_alarm_stream: AudioStream = null

var _last_biomass_display: String = ""
var _last_scrap_display: String = ""
var _initialized_counters: bool = false
var _is_paused: bool = false
var _is_retreating_or_ended: bool = false
var _is_antimatter_warning: bool = false
var _warning_blink_phase: float = 0.0
var _critical_percent_100: float = 100.0
var _alarm_elapsed_sec: float = 0.0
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
@onready var _critical_alarm_sfx: AudioStreamPlayer = %CriticalAlarmSfx


func _ready() -> void:
	_apply_scifi_theme()
	_zone_label.text = DEFAULT_ZONE_TEXT
	_fuel_critical_label.text = CRITICAL_TEXT
	_setup_critical_alarm_audio()
	_connect_session_signals()
	var active: IncursionSession = GameSession.get_active_incursion()
	sync_from_session(active)
	_update_biomass(GameSession.get_incursion_biomass_display(), false)
	_update_scrap(_resolve_scrap_display(active), false)
	_update_streak(GameSession.get_incursion_manual_streak())
	_initialized_counters = true


func _exit_tree() -> void:
	_stop_critical_alert_outputs()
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
		_critical_percent_100 = 0.0
		_antimatter_label.text = "Antimateria: 20.0 s"
		_antimatter_bar.value = 0.0
		_fuel_critical_label.visible = false
		_integrity_label.text = "Integridad: 100%"
		_set_antimatter_warning(false)
		return
	var pct_100: float = clampf(incursion.antimatter.percent_100(), 0.0, 100.0)
	_critical_percent_100 = pct_100
	_antimatter_label.text = "Antimateria: %.1f s" % _antimatter_seconds(incursion)
	_antimatter_bar.value = pct_100
	var is_crit: bool = (
		incursion.antimatter.is_critical()
		and not incursion.is_retreating
		and not incursion.is_finished
		and not _is_retreating_or_ended
	)
	_fuel_critical_label.visible = is_crit
	_set_antimatter_warning(is_crit)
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
		_stop_critical_alert_outputs()
	else:
		_warning_blink_phase = 0.0
		_alarm_elapsed_sec = 0.0
		_apply_bar_alert_color(BioUiPalette.DANGER_RED)
		if not _is_paused:
			_play_critical_alarm_beep()


func _update_warning_blink(delta: float) -> void:
	if not _is_antimatter_warning or _is_paused or _is_retreating_or_ended:
		return
	var safe_dt: float = maxf(delta, 0.0)
	_warning_blink_phase = fmod(_warning_blink_phase + (safe_dt * WARNING_BLINK_SPEED_RAD), TAU)
	var use_red: bool = sin(_warning_blink_phase) >= 0.0
	var bar_color: Color = BioUiPalette.DANGER_RED if use_red else CRITICAL_VIOLET
	_apply_bar_alert_color(bar_color)
	_antimatter_label.modulate = bar_color
	_antimatter_bar.pivot_offset = _antimatter_bar.size * 0.5
	_antimatter_bar.rotation_degrees = sin(_warning_blink_phase * 2.0) * 3.8
	var stretch: float = 1.0 + sin(_warning_blink_phase) * 0.06
	_antimatter_bar.scale = Vector2(stretch, 2.0 - stretch)
	_antimatter_bar.modulate = Color.WHITE
	_fuel_critical_label.modulate = Color(1.0, 1.0, 1.0, 1.0 if use_red else 0.45)

	_alarm_elapsed_sec += safe_dt
	var interval_sec: float = AntimatterReserve.critical_alarm_interval_sec(_critical_percent_100)
	if _alarm_elapsed_sec >= interval_sec:
		_alarm_elapsed_sec = fmod(_alarm_elapsed_sec, interval_sec)
		_play_critical_alarm_beep()


func _apply_bar_alert_color(fill_color: Color) -> void:
	var fill_box: StyleBox = _antimatter_bar.get_theme_stylebox(&"fill")
	if fill_box is StyleBoxFlat:
		(fill_box as StyleBoxFlat).bg_color = fill_color
	else:
		BioUiPalette.apply_progress_bar_style(_antimatter_bar, fill_color)


func _stop_critical_alert_outputs() -> void:
	_warning_blink_phase = 0.0
	_alarm_elapsed_sec = 0.0
	if _critical_alarm_sfx != null:
		_critical_alarm_sfx.stop()
	if _antimatter_label != null:
		_antimatter_label.modulate = Color.WHITE
	if _antimatter_bar != null:
		_antimatter_bar.modulate = Color.WHITE
		_antimatter_bar.rotation_degrees = 0.0
		_antimatter_bar.scale = Vector2.ONE
		BioUiPalette.apply_progress_bar_style(_antimatter_bar, BioUiPalette.CYAN_PRIMARY)
	if _fuel_critical_label != null:
		_fuel_critical_label.modulate = Color.WHITE


func _setup_critical_alarm_audio() -> void:
	if _critical_alarm_sfx == null:
		return
	_critical_alarm_sfx.bus = GameSession.BUS_SFX
	_critical_alarm_sfx.stream = (
		critical_alarm_stream if critical_alarm_stream != null else _create_critical_alarm_stream()
	)


func _play_critical_alarm_beep() -> void:
	if _critical_alarm_sfx == null or _is_paused or _is_retreating_or_ended:
		return
	if _critical_alarm_sfx.stream == null:
		_setup_critical_alarm_audio()
	if _critical_alarm_sfx.playing:
		_critical_alarm_sfx.stop()
	_critical_alarm_sfx.play()


static func _create_critical_alarm_stream() -> AudioStreamWAV:
	var sample_count: int = int(roundf(float(ALARM_SFX_SAMPLE_RATE) * ALARM_SFX_DURATION_SEC))
	var pcm_data: PackedByteArray = PackedByteArray()
	var resize_err: int = pcm_data.resize(sample_count * 2)
	if resize_err != OK:
		return AudioStreamWAV.new()
	var fade_samples: int = maxi(int(roundf(float(sample_count) * ALARM_SFX_FADE_FRACTION)), 1)
	var phase: float = 0.0
	for i: int in range(sample_count):
		phase += TAU * ALARM_SFX_FREQ_HZ / float(ALARM_SFX_SAMPLE_RATE)
		var env: float = 1.0
		if i < fade_samples:
			env = float(i) / float(fade_samples)
		elif i >= sample_count - fade_samples:
			env = float(sample_count - 1 - i) / float(fade_samples)
		var sample_val: float = sin(phase) * ALARM_SFX_AMPLITUDE * clampf(env, 0.0, 1.0)
		var pcm_i16: int = clampi(int(roundf(sample_val * 32767.0)), -32768, 32767)
		pcm_data[i * 2] = pcm_i16 & 0xFF
		pcm_data[i * 2 + 1] = (pcm_i16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = ALARM_SFX_SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = pcm_data
	return wav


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
	if not GameSession.incursion_ended.is_connected(_on_incursion_ended):
		var err_ended: Error = GameSession.incursion_ended.connect(_on_incursion_ended)
		assert(err_ended == OK)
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
	if GameSession.incursion_ended.is_connected(_on_incursion_ended):
		GameSession.incursion_ended.disconnect(_on_incursion_ended)
	if GameSession.ufo_threat_hit.is_connected(_on_ufo_threat_hit):
		GameSession.ufo_threat_hit.disconnect(_on_ufo_threat_hit)


func _on_incursion_started(session: IncursionSession) -> void:
	_is_paused = false
	_is_retreating_or_ended = false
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
		if _critical_alarm_sfx != null:
			_critical_alarm_sfx.stop()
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
		if _is_antimatter_warning and not _is_retreating_or_ended:
			_alarm_elapsed_sec = 0.0
			_play_critical_alarm_beep()


func _on_incursion_antimatter_changed(
	remaining_seconds: float, _max_seconds: float, percent: float
) -> void:
	var pct_100: float = clampf(percent * 100.0, 0.0, 100.0)
	_critical_percent_100 = pct_100
	_antimatter_label.text = "Antimateria: %.1f s" % maxf(remaining_seconds, 0.0)
	_antimatter_bar.value = pct_100
	var is_crit: bool = (
		pct_100 > 0.0
		and pct_100 < AntimatterReserve.FUEL_CRITICAL_THRESHOLD_PERCENT
		and not _is_retreating_or_ended
	)
	_fuel_critical_label.visible = is_crit
	_set_antimatter_warning(is_crit)


func _on_incursion_fuel_critical_changed(is_critical: bool) -> void:
	var active_crit: bool = is_critical and not _is_retreating_or_ended
	_fuel_critical_label.visible = active_crit
	_set_antimatter_warning(active_crit)


func _on_incursion_retreat_started(_reason: int) -> void:
	_is_retreating_or_ended = true
	_fuel_critical_label.visible = false
	_set_antimatter_warning(false)
	_stop_critical_alert_outputs()


func _on_incursion_ended(_was_aborted: bool) -> void:
	_is_retreating_or_ended = true
	_fuel_critical_label.visible = false
	_set_antimatter_warning(false)
	_stop_critical_alert_outputs()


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
