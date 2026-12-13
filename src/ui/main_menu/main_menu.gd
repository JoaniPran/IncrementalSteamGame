extends Control

const BioUiPalette = preload("res://src/ui/shared/bio_ui_palette.gd")
const UiButtonFx = preload("res://src/ui/shared/ui_button_fx.gd")

const DEFAULT_OVERWRITE_MESSAGE: String = (
	"Ya existe una partida activa. " + "¿Confirmas sobrescribirla y empezar desde cero?"
)
const NEWER_VERSION_OVERWRITE_MESSAGE: String = (
	"Existe un archivo de guardado de una versión más reciente. "
	+ "¿Confirmas sobrescribirlo y empezar desde cero?"
)
const UFO_BASE_POS: Vector2 = Vector2(1420.0, 260.0)
const AMBIENT_MOTE_COUNT: int = 16

var _backdrop_time: float = 0.0
var _ambient_motes: Array[ColorRect] = []
var _ambient_speeds: Array[float] = []
var _button_fx: Node = null

@onready var _menu_panel: PanelContainer = %MenuPanel
@onready var _title_label: Label = %TitleLabel
@onready var _subtitle_label: Label = %SubtitleLabel
@onready var _continue_button: Button = %ContinueButton
@onready var _continue_summary_label: Label = %ContinueSummaryLabel
@onready var _new_game_button: Button = %NewGameButton
@onready var _options_button: Button = %OptionsButton
@onready var _quit_button: Button = %QuitButton
@onready var _overwrite_modal: PanelContainer = %OverwriteModal
@onready var _modal_message_label: Label = %ModalMessageLabel
@onready var _confirm_overwrite_button: Button = %ConfirmOverwriteButton
@onready var _cancel_overwrite_button: Button = %CancelOverwriteButton
@onready var _options_modal: PanelContainer = %OptionsModal
@onready var _options_title_label: Label = %OptionsTitleLabel
@onready var _master_slider: HSlider = %MasterSlider
@onready var _music_slider: HSlider = %MusicSlider
@onready var _sfx_slider: HSlider = %SfxSlider
@onready var _fullscreen_checkbox: CheckBox = %FullscreenCheckBox
@onready var _gore_checkbox: CheckBox = %GoreCheckBox
@onready var _close_options_button: Button = %CloseOptionsButton
@onready var _backdrop_ufo: Node2D = %BackdropUfo
@onready var _backdrop_beam: Polygon2D = %BackdropBeam
@onready var _ambient_drift_layer: Node2D = %AmbientDriftLayer


func _ready() -> void:
	_overwrite_modal.visible = false
	_options_modal.visible = false
	_apply_scifi_theme()
	_setup_live_backdrop()
	var fx: UiButtonFx = UiButtonFx.new()
	fx.name = "UiButtonFx"
	fx.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(fx)
	fx.register_button(_new_game_button, UiButtonFx.SoundRole.CONFIRM)
	fx.register_button(_continue_button, UiButtonFx.SoundRole.CONFIRM)
	fx.register_button(_options_button, UiButtonFx.SoundRole.CONFIRM)
	fx.register_button(_quit_button, UiButtonFx.SoundRole.CANCEL)
	fx.register_button(_confirm_overwrite_button, UiButtonFx.SoundRole.CONFIRM)
	fx.register_button(_cancel_overwrite_button, UiButtonFx.SoundRole.CANCEL)
	fx.register_button(_close_options_button, UiButtonFx.SoundRole.CONFIRM)
	fx.register_button(_fullscreen_checkbox, UiButtonFx.SoundRole.CONFIRM)
	fx.register_button(_gore_checkbox, UiButtonFx.SoundRole.CONFIRM)
	fx.register_slider(_master_slider)
	fx.register_slider(_music_slider)
	fx.register_slider(_sfx_slider)
	_button_fx = fx
	var err_continue: Error = _continue_button.pressed.connect(_on_continue_pressed)
	var err_new: Error = _new_game_button.pressed.connect(_on_new_game_pressed)
	var err_opt: Error = _options_button.pressed.connect(_on_options_pressed)
	var err_quit: Error = _quit_button.pressed.connect(_on_quit_pressed)
	var err_confirm: Error = _confirm_overwrite_button.pressed.connect(
		_on_confirm_overwrite_pressed
	)
	var err_cancel: Error = _cancel_overwrite_button.pressed.connect(_on_cancel_overwrite_pressed)
	var err_close_opt: Error = _close_options_button.pressed.connect(_on_close_options_pressed)
	if (
		err_continue != OK
		or err_new != OK
		or err_opt != OK
		or err_quit != OK
		or err_confirm != OK
		or err_cancel != OK
		or err_close_opt != OK
	):
		push_warning("MainMenu failed to connect one or more button signals.")
	if not GameSession.state_changed.is_connected(_on_state_changed):
		if GameSession.state_changed.connect(_on_state_changed) != OK:
			push_warning("MainMenu failed to connect GameSession.state_changed.")
	_refresh_menu_state()
	_new_game_button.grab_focus()


func _process(delta: float) -> void:
	_backdrop_time += delta
	_backdrop_ufo.position = Vector2(
		UFO_BASE_POS.x + sin(_backdrop_time * 0.65) * 84.0,
		UFO_BASE_POS.y + sin(_backdrop_time * 1.45) * 18.0
	)
	_backdrop_ufo.rotation = cos(_backdrop_time * 0.65) * 0.065
	_title_label.pivot_offset = _title_label.size * 0.5
	var logo_bob: float = sin(_backdrop_time * 3.0) * 0.03
	_title_label.scale = Vector2(1.0 + logo_bob, 1.0 - logo_bob)
	_title_label.rotation_degrees = sin(_backdrop_time * 1.8) * 1.4
	for i: int in range(_ambient_motes.size()):
		var mote: ColorRect = _ambient_motes[i]
		mote.position.x += _ambient_speeds[i] * delta
		if mote.position.x > 1940.0:
			mote.position.x = -20.0


func _exit_tree() -> void:
	if _overwrite_modal != null:
		_set_overwrite_modal_visible(false)
	if _options_modal != null:
		_set_options_modal_visible(false)


func _apply_scifi_theme() -> void:
	_menu_panel.add_theme_stylebox_override(
		&"panel",
		BioUiPalette.create_panel_style(BioUiPalette.PANEL_BG, BioUiPalette.CYAN_PRIMARY, 2, 14)
	)
	_overwrite_modal.add_theme_stylebox_override(
		&"panel",
		BioUiPalette.create_panel_style(BioUiPalette.PANEL_BG_DEEP, BioUiPalette.DANGER_RED, 2, 12)
	)
	_options_modal.add_theme_stylebox_override(
		&"panel",
		BioUiPalette.create_panel_style(
			BioUiPalette.PANEL_BG_DEEP, BioUiPalette.CYAN_PRIMARY, 2, 12
		)
	)
	BioUiPalette.apply_comic_label_style(_title_label, BioUiPalette.COMIC_YELLOW, 46, 10)
	BioUiPalette.apply_comic_label_style(_subtitle_label, BioUiPalette.CYAN_GLOW, 14, 4)
	BioUiPalette.apply_comic_label_style(_continue_summary_label, BioUiPalette.BIOMASS_NEON, 14, 4)
	BioUiPalette.apply_comic_label_style(_options_title_label, BioUiPalette.COMIC_YELLOW, 24, 6)
	BioUiPalette.apply_comic_label_style(_modal_message_label, BioUiPalette.TEXT_PRIMARY, 17, 4)

	BioUiPalette.apply_primary_button_style(_new_game_button)
	BioUiPalette.apply_secondary_button_style(_continue_button, BioUiPalette.BIOMASS_NEON)
	BioUiPalette.apply_secondary_button_style(_options_button, BioUiPalette.CYAN_PRIMARY)
	BioUiPalette.apply_secondary_button_style(_quit_button, BioUiPalette.DANGER_RED)
	BioUiPalette.apply_destructive_button_style(_confirm_overwrite_button)
	BioUiPalette.apply_secondary_button_style(_cancel_overwrite_button, BioUiPalette.CYAN_PRIMARY)
	BioUiPalette.apply_primary_button_style(_close_options_button)
	BioUiPalette.apply_slider_style(_master_slider, BioUiPalette.CYAN_PRIMARY)
	BioUiPalette.apply_slider_style(_music_slider, BioUiPalette.CYAN_PRIMARY)
	BioUiPalette.apply_slider_style(_sfx_slider, BioUiPalette.CYAN_PRIMARY)
	BioUiPalette.apply_checkbox_style(_fullscreen_checkbox, BioUiPalette.CYAN_PRIMARY)
	BioUiPalette.apply_checkbox_style(_gore_checkbox, BioUiPalette.BIOMASS_NEON)


func _setup_live_backdrop() -> void:
	_ambient_motes.clear()
	_ambient_speeds.clear()
	for i: int in range(AMBIENT_MOTE_COUNT):
		var mote: ColorRect = ColorRect.new()
		mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var is_ground: bool = i >= AMBIENT_MOTE_COUNT - 5
		if is_ground:
			mote.size = Vector2(22.0, 14.0)
			mote.position = Vector2(float(i * 190 % 1840), 806.0)
			mote.color = (
				Color(
					BioUiPalette.SCRAP_AMBER.r,
					BioUiPalette.SCRAP_AMBER.g,
					BioUiPalette.SCRAP_AMBER.b,
					0.55
				)
				if i % 2 == 0
				else Color(
					BioUiPalette.BIOMASS_NEON.r,
					BioUiPalette.BIOMASS_NEON.g,
					BioUiPalette.BIOMASS_NEON.b,
					0.45
				)
			)
			_ambient_speeds.append(18.0 + float(i % 3) * 10.0)
		else:
			var side: float = 3.0 + float(i % 4)
			mote.size = Vector2(side, side)
			mote.position = Vector2(float((i * 173) % 1900), 60.0 + float((i * 89) % 680))
			mote.color = Color(
				BioUiPalette.CYAN_PRIMARY.r,
				BioUiPalette.CYAN_PRIMARY.g,
				BioUiPalette.CYAN_PRIMARY.b,
				0.28 + float(i % 3) * 0.12
			)
			_ambient_speeds.append(10.0 + float(i % 5) * 6.0)
		_ambient_drift_layer.add_child(mote)
		_ambient_motes.append(mote)


func _set_overwrite_modal_visible(is_visible: bool) -> void:
	if _overwrite_modal.visible == is_visible:
		return
	@warning_ignore("return_value_discarded")
	BioUiPalette.fade_control(_overwrite_modal, is_visible, 0.25)
	GameSession.set_modal_active(is_visible)


func _set_options_modal_visible(is_visible: bool) -> void:
	if _options_modal.visible == is_visible:
		return
	@warning_ignore("return_value_discarded")
	BioUiPalette.fade_control(_options_modal, is_visible, 0.25)
	GameSession.set_modal_active(is_visible)


func _refresh_menu_state() -> void:
	var can_cont: bool = GameSession.can_continue()
	_continue_button.disabled = not can_cont
	if can_cont:
		var summary: Dictionary = GameSession.get_continue_summary()
		var scale_label: String = str(summary.get("scale_label", ""))
		var zone_label: String = str(summary.get("zone_label", ""))
		var chromosomes_display: String = str(summary.get("chromosomes_display", "0"))
		_continue_summary_label.text = (
			"%s — %s | Cromosomas: %s" % [scale_label, zone_label, chromosomes_display]
		)
		_continue_summary_label.visible = true
	else:
		_continue_summary_label.text = ""
		_continue_summary_label.visible = false


func _on_state_changed(_current_state: GameState) -> void:
	_refresh_menu_state()


func _on_continue_pressed() -> void:
	if not GameSession.continue_game():
		_refresh_menu_state()


func _on_new_game_pressed() -> void:
	if GameSession.requires_new_game_confirmation():
		if (
			GameSession.get_startup_save_status()
			== SaveEnvelope.StartupSaveStatus.NEWER_VERSION_BLOCKED
		):
			_modal_message_label.text = NEWER_VERSION_OVERWRITE_MESSAGE
		else:
			_modal_message_label.text = DEFAULT_OVERWRITE_MESSAGE
		_set_overwrite_modal_visible(true)
		return
	if not GameSession.start_new_game(false):
		_refresh_menu_state()


func _on_options_pressed() -> void:
	var current: SettingsState = GameSession.get_settings()
	if current != null:
		_master_slider.value = float(current.master_volume_percent)
		_music_slider.value = float(current.music_volume_percent)
		_sfx_slider.value = float(current.sfx_volume_percent)
		_gore_checkbox.button_pressed = current.satirical_gore_enabled
	_fullscreen_checkbox.button_pressed = (
		DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	)
	_set_options_modal_visible(true)
	_close_options_button.grab_focus()


func _on_close_options_pressed() -> void:
	DisplayServer.window_set_mode(
		(
			DisplayServer.WINDOW_MODE_FULLSCREEN
			if _fullscreen_checkbox.button_pressed
			else DisplayServer.WINDOW_MODE_WINDOWED
		)
	)
	@warning_ignore("return_value_discarded")
	GameSession.save_user_settings(
		int(roundf(_master_slider.value)),
		int(roundf(_music_slider.value)),
		int(roundf(_sfx_slider.value)),
		_gore_checkbox.button_pressed
	)
	_set_options_modal_visible(false)
	_options_button.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_confirm_overwrite_pressed() -> void:
	_set_overwrite_modal_visible(false)
	if not GameSession.start_new_game(true):
		_refresh_menu_state()


func _on_cancel_overwrite_pressed() -> void:
	_set_overwrite_modal_visible(false)
