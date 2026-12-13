extends Control

const BioUiPalette = preload("res://src/ui/shared/bio_ui_palette.gd")
const UiButtonFx = preload("res://src/ui/shared/ui_button_fx.gd")

var _is_open: bool = false
var _fade_tween: Tween = null
var _button_fx: Node = null

@onready var _pause_panel: PanelContainer = %PausePanel
@onready var _pause_title_label: Label = %PauseTitleLabel
@onready var _pause_subtitle_label: Label = %PauseSubtitleLabel
@onready var _resume_button: Button = %ResumeButton
@onready var _return_menu_button: Button = %ReturnMenuButton


func _ready() -> void:
	visible = false
	modulate.a = 0.0
	_apply_scifi_theme()
	var fx: UiButtonFx = UiButtonFx.new()
	fx.name = "UiButtonFx"
	fx.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(fx)
	fx.register_button(_resume_button, UiButtonFx.SoundRole.CONFIRM)
	fx.register_button(_return_menu_button, UiButtonFx.SoundRole.CANCEL)
	_button_fx = fx
	var err_res: Error = _resume_button.pressed.connect(_on_resume_pressed)
	var err_menu: Error = _return_menu_button.pressed.connect(_on_return_menu_pressed)
	if err_res != OK or err_menu != OK:
		push_warning("PauseMenu failed to connect button signals.")


func _exit_tree() -> void:
	if _is_open:
		_is_open = false
		if get_tree() != null:
			get_tree().paused = false
		GameSession.set_incursion_paused(false)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	var active: IncursionSession = GameSession.get_active_incursion()
	if active == null or active.is_finished or active.is_retreating:
		return
	set_pause_open(not _is_open)
	get_viewport().set_input_as_handled()


func set_pause_open(open: bool) -> void:
	if _is_open == open:
		return
	_is_open = open
	if _is_open:
		GameSession.set_incursion_paused(true)
		get_tree().paused = true
		visible = true
		_animate_fade(1.0)
		_resume_button.grab_focus()
	else:
		get_tree().paused = false
		GameSession.set_incursion_paused(false)
		visible = false
		modulate.a = 0.0
		if get_viewport() != null:
			get_viewport().gui_release_focus()


func _animate_fade(target_alpha: float) -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	@warning_ignore("return_value_discarded")
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	@warning_ignore("return_value_discarded")
	_fade_tween.set_trans(Tween.TRANS_SINE)
	@warning_ignore("return_value_discarded")
	_fade_tween.set_ease(Tween.EASE_OUT)
	@warning_ignore("return_value_discarded")
	_fade_tween.tween_property(self, "modulate:a", target_alpha, 0.25)


func _apply_scifi_theme() -> void:
	_pause_panel.add_theme_stylebox_override(
		&"panel",
		BioUiPalette.create_panel_style(
			BioUiPalette.PANEL_BG_DEEP, BioUiPalette.CYAN_PRIMARY, 4, 14
		)
	)
	BioUiPalette.apply_comic_label_style(_pause_title_label, BioUiPalette.COMIC_YELLOW, 30, 8)
	BioUiPalette.apply_comic_label_style(_pause_subtitle_label, BioUiPalette.TEXT_MUTED, 14, 4)
	BioUiPalette.apply_primary_button_style(_resume_button, BioUiPalette.CYAN_PRIMARY)
	BioUiPalette.apply_destructive_button_style(_return_menu_button)


func _on_resume_pressed() -> void:
	set_pause_open(false)


func _on_return_menu_pressed() -> void:
	set_pause_open(false)
	GameSession.stop_antimatter_countdown()
	GameSession.screen_requested.emit(GameSession.Screen.MAIN_MENU)
