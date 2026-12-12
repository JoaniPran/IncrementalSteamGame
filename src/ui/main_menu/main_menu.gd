extends Control

const DEFAULT_OVERWRITE_MESSAGE: String = (
	"Ya existe una partida activa. " + "¿Confirmas sobrescribirla y empezar desde cero?"
)
const NEWER_VERSION_OVERWRITE_MESSAGE: String = (
	"Existe un archivo de guardado de una versión más reciente. "
	+ "¿Confirmas sobrescribirlo y empezar desde cero?"
)

@onready var _continue_button: Button = %ContinueButton
@onready var _continue_summary_label: Label = %ContinueSummaryLabel
@onready var _new_game_button: Button = %NewGameButton
@onready var _overwrite_modal: PanelContainer = %OverwriteModal
@onready var _modal_message_label: Label = %ModalMessageLabel
@onready var _confirm_overwrite_button: Button = %ConfirmOverwriteButton
@onready var _cancel_overwrite_button: Button = %CancelOverwriteButton


func _ready() -> void:
	_overwrite_modal.visible = false
	var err_continue: Error = _continue_button.pressed.connect(_on_continue_pressed)
	var err_new: Error = _new_game_button.pressed.connect(_on_new_game_pressed)
	var err_confirm: Error = _confirm_overwrite_button.pressed.connect(
		_on_confirm_overwrite_pressed
	)
	var err_cancel: Error = _cancel_overwrite_button.pressed.connect(_on_cancel_overwrite_pressed)
	if err_continue != OK or err_new != OK or err_confirm != OK or err_cancel != OK:
		push_warning("MainMenu failed to connect one or more button signals.")
	if not GameSession.state_changed.is_connected(_on_state_changed):
		if GameSession.state_changed.connect(_on_state_changed) != OK:
			push_warning("MainMenu failed to connect GameSession.state_changed.")
	_refresh_menu_state()


func _exit_tree() -> void:
	if _overwrite_modal != null:
		_set_overwrite_modal_visible(false)


func _set_overwrite_modal_visible(is_visible: bool) -> void:
	if _overwrite_modal.visible == is_visible:
		return
	_overwrite_modal.visible = is_visible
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


func _on_confirm_overwrite_pressed() -> void:
	_set_overwrite_modal_visible(false)
	if not GameSession.start_new_game(true):
		_refresh_menu_state()


func _on_cancel_overwrite_pressed() -> void:
	_set_overwrite_modal_visible(false)
