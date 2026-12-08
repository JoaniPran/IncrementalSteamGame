extends Control

@onready var _new_game_button: Button = %NewGameButton
@onready var _overwrite_modal: PanelContainer = %OverwriteModal
@onready var _confirm_overwrite_button: Button = %ConfirmOverwriteButton
@onready var _cancel_overwrite_button: Button = %CancelOverwriteButton


func _ready() -> void:
	_overwrite_modal.visible = false
	var err_new: Error = _new_game_button.pressed.connect(_on_new_game_pressed)
	var err_confirm: Error = _confirm_overwrite_button.pressed.connect(_on_confirm_overwrite_pressed)
	var err_cancel: Error = _cancel_overwrite_button.pressed.connect(_on_cancel_overwrite_pressed)
	if err_new != OK or err_confirm != OK or err_cancel != OK:
		push_warning("MainMenu failed to connect one or more button signals.")


func _on_new_game_pressed() -> void:
	if GameSession.requires_new_game_confirmation():
		_overwrite_modal.visible = true
		return
	var _started: bool = GameSession.start_new_game(false)


func _on_confirm_overwrite_pressed() -> void:
	_overwrite_modal.visible = false
	var _started: bool = GameSession.start_new_game(true)


func _on_cancel_overwrite_pressed() -> void:
	_overwrite_modal.visible = false
