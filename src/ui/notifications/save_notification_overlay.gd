extends Control

const BioUiPalette = preload("res://src/ui/shared/bio_ui_palette.gd")
const UiButtonFx = preload("res://src/ui/shared/ui_button_fx.gd")

const TOAST_DURATION_SECONDS: float = 1.5

var _button_fx: UiButtonFx = null

@onready var _saved_toast_panel: PanelContainer = %SavedToastPanel
@onready var _saved_toast_label: Label = %SavedToastLabel
@onready var _toast_timer: Timer = %ToastTimer
@onready var _warning_banner: PanelContainer = %WarningBanner
@onready var _warning_label: Label = %WarningLabel
@onready var _dismiss_warning_button: Button = %DismissWarningButton


func _ready() -> void:
	_saved_toast_panel.visible = false
	_warning_banner.visible = false
	_apply_scifi_theme()
	_button_fx = UiButtonFx.new()
	_button_fx.name = "UiButtonFx"
	_button_fx.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_button_fx)
	_button_fx.register_button(_dismiss_warning_button, UiButtonFx.SoundRole.CANCEL)
	_saved_toast_label.text = "Guardado"
	_toast_timer.one_shot = true
	_toast_timer.wait_time = TOAST_DURATION_SECONDS
	if _toast_timer.timeout.connect(_on_toast_timer_timeout) != OK:
		push_warning("Could not connect ToastTimer.timeout")
	if _dismiss_warning_button.pressed.connect(_on_dismiss_warning_pressed) != OK:
		push_warning("Could not connect DismissWarningButton.pressed")

	if not GameSession.save_completed.is_connected(_on_save_completed):
		if GameSession.save_completed.connect(_on_save_completed) != OK:
			push_warning("Could not connect GameSession.save_completed")
	if not GameSession.save_failed.is_connected(_on_save_failed):
		if GameSession.save_failed.connect(_on_save_failed) != OK:
			push_warning("Could not connect GameSession.save_failed")
	if not GameSession.notice_emitted.is_connected(_on_notice_emitted):
		if GameSession.notice_emitted.connect(_on_notice_emitted) != OK:
			push_warning("Could not connect GameSession.notice_emitted")
	_sync_startup_notice()


func _sync_startup_notice() -> void:
	match GameSession.get_startup_save_status():
		SaveEnvelope.StartupSaveStatus.RECOVERED_FROM_BACKUP:
			show_warning_banner("Se recuperó la partida desde el respaldo automático.")
		SaveEnvelope.StartupSaveStatus.CORRUPT_UNRECOVERABLE:
			show_warning_banner("Archivo de guardado dañado.")
		SaveEnvelope.StartupSaveStatus.NEWER_VERSION_BLOCKED:
			show_warning_banner(
				"El archivo de guardado pertenece a una versión más reciente. Actualiza el juego."
			)
		_:
			pass


func _apply_scifi_theme() -> void:
	_saved_toast_panel.add_theme_stylebox_override(
		&"panel",
		BioUiPalette.create_plaque_style(BioUiPalette.BIOMASS_NEON, 3, 12)
	)
	BioUiPalette.apply_comic_label_style(_saved_toast_label, BioUiPalette.TEXT_PRIMARY, 17, 5)
	_warning_banner.add_theme_stylebox_override(
		&"panel",
		BioUiPalette.create_panel_style(BioUiPalette.PANEL_BG_DEEP, BioUiPalette.DANGER_RED, 4, 12)
	)
	BioUiPalette.apply_comic_label_style(_warning_label, BioUiPalette.TEXT_PRIMARY, 16, 4)
	BioUiPalette.apply_destructive_button_style(_dismiss_warning_button)


func show_saved_toast() -> void:
	_saved_toast_label.text = "Guardado"
	@warning_ignore("return_value_discarded")
	BioUiPalette.fade_control(_saved_toast_panel, true, 0.25)
	_toast_timer.stop()
	_toast_timer.start(TOAST_DURATION_SECONDS)


func show_warning_banner(message: String) -> void:
	_warning_label.text = message if not message.is_empty() else "Error al guardar el progreso."
	@warning_ignore("return_value_discarded")
	BioUiPalette.fade_control(_warning_banner, true, 0.25)


func hide_warning_banner() -> void:
	@warning_ignore("return_value_discarded")
	BioUiPalette.fade_control(_warning_banner, false, 0.25)


func _on_save_completed(_saved_utc: int) -> void:
	show_saved_toast()


func _on_save_failed(_error_code: Error, user_message: String) -> void:
	show_warning_banner(user_message)


func _on_notice_emitted(kind: GameSession.NoticeKind, user_message: String) -> void:
	if (
		kind == GameSession.NoticeKind.SAVE_WRITE_FAILED
		or kind == GameSession.NoticeKind.RECOVERED_FROM_BACKUP
		or kind == GameSession.NoticeKind.CORRUPT_SAVE_UNRECOVERABLE
		or kind == GameSession.NoticeKind.NEWER_SCHEMA_VERSION_BLOCKED
	):
		show_warning_banner(user_message)


func _on_toast_timer_timeout() -> void:
	@warning_ignore("return_value_discarded")
	BioUiPalette.fade_control(_saved_toast_panel, false, 0.25)


func _on_dismiss_warning_pressed() -> void:
	hide_warning_banner()
