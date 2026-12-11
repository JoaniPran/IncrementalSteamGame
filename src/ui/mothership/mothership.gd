extends Control

const ACTIVE_UPGRADE_IDS: Array[StringName] = [&"suction_force", &"metabolism"]

@onready var _biomass_value_label: Label = %BiomassValueLabel
@onready var _scrap_value_label: Label = %ScrapValueLabel
@onready var _chromosomes_value_label: Label = %ChromosomesValueLabel
@onready var _no_active_upgrades_label: Label = %NoActiveUpgradesLabel
@onready var _upgrades_container: VBoxContainer = %UpgradesContainer
@onready var _launch_incursion_button: Button = %LaunchIncursionButton
@onready var _prestige_button: Button = %PrestigeButton
@onready var _settings_button: Button = %SettingsButton
@onready var _settings_panel: PanelContainer = %SettingsPanel
@onready var _master_slider: HSlider = %MasterSlider
@onready var _music_slider: HSlider = %MusicSlider
@onready var _sfx_slider: HSlider = %SfxSlider
@onready var _gore_check_box: CheckBox = %GoreCheckBox
@onready var _save_settings_button: Button = %SaveSettingsButton


func _ready() -> void:
	_settings_panel.visible = false
	if _launch_incursion_button.pressed.connect(_on_launch_incursion_pressed) != OK:
		push_warning("Could not connect LaunchIncursionButton.pressed")
	if _prestige_button.pressed.connect(_on_prestige_pressed) != OK:
		push_warning("Could not connect PrestigeButton.pressed")
	if _settings_button.pressed.connect(_on_settings_pressed) != OK:
		push_warning("Could not connect SettingsButton.pressed")
	if _save_settings_button.pressed.connect(_on_save_settings_pressed) != OK:
		push_warning("Could not connect SaveSettingsButton.pressed")

	if not GameSession.state_changed.is_connected(_on_state_changed):
		if GameSession.state_changed.connect(_on_state_changed) != OK:
			push_warning("Could not connect GameSession.state_changed")
	if not GameSession.settings_changed.is_connected(_on_settings_changed):
		if GameSession.settings_changed.connect(_on_settings_changed) != OK:
			push_warning("Could not connect GameSession.settings_changed")

	_refresh_state(GameSession.get_game_state())
	_refresh_settings(GameSession.get_settings())


func _exit_tree() -> void:
	if GameSession.state_changed.is_connected(_on_state_changed):
		GameSession.state_changed.disconnect(_on_state_changed)
	if GameSession.settings_changed.is_connected(_on_settings_changed):
		GameSession.settings_changed.disconnect(_on_settings_changed)


func _refresh_state(state: GameState) -> void:
	if state == null:
		_biomass_value_label.text = "0"
		_scrap_value_label.text = "0"
		_chromosomes_value_label.text = "0"
	else:
		_biomass_value_label.text = state.biomass.format_display()
		_scrap_value_label.text = state.scrap.format_display()
		_chromosomes_value_label.text = state.mutant_chromosomes.format_display()
	_rebuild_upgrade_cards(state)


func _rebuild_upgrade_cards(state: GameState) -> void:
	for child: Node in _upgrades_container.get_children():
		_upgrades_container.remove_child(child)
		child.queue_free()

	var definitions: Array[UpgradeDefinition] = GameSession.get_upgrade_definitions()
	var active_count: int = 0
	for def: UpgradeDefinition in definitions:
		if not ACTIVE_UPGRADE_IDS.has(def.id):
			continue
		active_count += 1

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)

		var level: int = state.get_upgrade_level(def.id) if state != null else 0
		var next_cost: BigNumber = UpgradeCalculator.calculate_cost(def, level)
		var cost_text: String = next_cost.format_display()
		var info_label: Label = Label.new()
		info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_label.text = (
			"%s (Nivel %d/%d) — Coste: %s — %s"
			% [def.display_name, level + 1, def.max_level, cost_text, def.description]
		)
		row.add_child(info_label)

		var buy_button: Button = Button.new()
		buy_button.text = "Comprar"
		buy_button.disabled = (
			state == null
			or UpgradeCalculator.is_max_level(def, level)
			or not UpgradeCalculator.can_afford(state, def)
		)
		var upgrade_id: StringName = def.id
		if buy_button.pressed.connect(func() -> void: _on_buy_upgrade_pressed(upgrade_id)) != OK:
			push_warning("Could not connect upgrade button for %s" % String(upgrade_id))
		row.add_child(buy_button)

		_upgrades_container.add_child(row)

	_no_active_upgrades_label.visible = active_count == 0


func _refresh_settings(settings: SettingsState) -> void:
	if settings == null:
		return
	_master_slider.value = float(settings.master_volume_percent)
	_music_slider.value = float(settings.music_volume_percent)
	_sfx_slider.value = float(settings.sfx_volume_percent)
	_gore_check_box.button_pressed = settings.satirical_gore_enabled


func _on_state_changed(current_state: GameState) -> void:
	_refresh_state(current_state)


func _on_settings_changed(current_settings: SettingsState) -> void:
	_refresh_settings(current_settings)


func _on_buy_upgrade_pressed(upgrade_id: StringName) -> void:
	if not GameSession.purchase_upgrade(upgrade_id):
		return


func _on_launch_incursion_pressed() -> void:
	if not GameSession.start_incursion():
		return


func _on_prestige_pressed() -> void:
	if not GameSession.perform_prestige(BigNumber.try_parse(1.0, 0)):
		return


func _on_settings_pressed() -> void:
	_settings_panel.visible = not _settings_panel.visible


func _on_save_settings_pressed() -> void:
	var saved: bool = GameSession.save_user_settings(
		int(_master_slider.value),
		int(_music_slider.value),
		int(_sfx_slider.value),
		_gore_check_box.button_pressed
	)
	if saved or not saved:
		_settings_panel.visible = false
