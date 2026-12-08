extends Control

const TOAST_DURATION_SECONDS: float = 1.5

@onready var _saved_toast_panel: PanelContainer = %SavedToastPanel
@onready var _saved_toast_label: Label = %SavedToastLabel
@onready var _toast_timer: Timer = %ToastTimer
@onready var _warning_banner: PanelContainer = %WarningBanner
@onready var _warning_label: Label = %WarningLabel
@onready var _dismiss_warning_button: Button = %DismissWarningButton


func _ready() -> void:
	_saved_toast_panel.visible = false
	_warning_banner.visible = false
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


func show_saved_toast() -> void:
	_saved_toast_label.text = "Guardado"
	_saved_toast_panel.visible = true
	_toast_timer.stop()
	_toast_timer.start(TOAST_DURATION_SECONDS)


func show_warning_banner(message: String) -> void:
	_warning_label.text = message if not message.is_empty() else "Error al guardar el progreso."
	_warning_banner.visible = true


func hide_warning_banner() -> void:
	_warning_banner.visible = false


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
	_saved_toast_panel.visible = false


func _on_dismiss_warning_pressed() -> void:
	hide_warning_banner()
