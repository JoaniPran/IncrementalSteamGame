extends Control

enum BranchFilter {
	ALL = -1,
	BIOLOGICAL = 0,
	ENGINEERING = 1,
	MUTATIONS = 2,
}

const BioUiPalette = preload("res://src/ui/shared/bio_ui_palette.gd")
const UiButtonFx = preload("res://src/ui/shared/ui_button_fx.gd")

const ACTIVE_UPGRADE_IDS: Array[StringName] = [&"suction_force", &"metabolism", &"beam_width"]

var _current_filter: int = BranchFilter.ALL
var _button_fx: UiButtonFx = null
var _last_biomass: String = ""
var _last_scrap: String = ""
var _initialized: bool = false

@onready var _header_panel: PanelContainer = %HeaderPanel
@onready var _header_label: Label = %HeaderLabel
@onready var _biomass_title: Label = %BiomassTitle
@onready var _biomass_value_label: Label = %BiomassValueLabel
@onready var _scrap_title: Label = %ScrapTitle
@onready var _scrap_value_label: Label = %ScrapValueLabel
@onready var _chromosomes_title: Label = %ChromosomesTitle
@onready var _chromosomes_value_label: Label = %ChromosomesValueLabel
@onready var _round_summary_panel: PanelContainer = %RoundSummaryPanel
@onready var _round_summary_label: Label = %RoundSummaryLabel
@onready var _tab_all_button: Button = %TabAllButton
@onready var _tab_bio_button: Button = %TabBioButton
@onready var _tab_eng_button: Button = %TabEngButton
@onready var _tab_mut_button: Button = %TabMutButton
@onready var _upgrades_panel: PanelContainer = %UpgradesPanel
@onready var _no_active_upgrades_label: Label = %NoActiveUpgradesLabel
@onready var _upgrades_container: VBoxContainer = %UpgradesContainer
@onready var _zone_selector_panel: PanelContainer = %ZoneSelectorPanel
@onready var _zone_selector_title: Label = %ZoneSelectorTitle
@onready var _zone_1_button: Button = %Zone1Button
@onready var _zone_2_button: Button = %Zone2Button
@onready var _zone_status_label: Label = %ZoneStatusLabel
@onready var _launch_incursion_button: Button = %LaunchIncursionButton
@onready var _prestige_button: Button = %PrestigeButton
@onready var _settings_button: Button = %SettingsButton
@onready var _settings_panel: PanelContainer = %SettingsPanel
@onready var _settings_title: Label = %SettingsTitle
@onready var _master_slider: HSlider = %MasterSlider
@onready var _music_slider: HSlider = %MusicSlider
@onready var _sfx_slider: HSlider = %SfxSlider
@onready var _fullscreen_check_box: CheckBox = %FullscreenCheckBox
@onready var _gore_check_box: CheckBox = %GoreCheckBox
@onready var _save_settings_button: Button = %SaveSettingsButton


func _ready() -> void:
	_settings_panel.visible = false
	_apply_scifi_theme()
	_setup_fx()
	if _launch_incursion_button.pressed.connect(_on_launch_incursion_pressed) != OK:
		push_warning("Could not connect LaunchIncursionButton.pressed")
	if _prestige_button.pressed.connect(_on_prestige_pressed) != OK:
		push_warning("Could not connect PrestigeButton.pressed")
	if _settings_button.pressed.connect(_on_settings_pressed) != OK:
		push_warning("Could not connect SettingsButton.pressed")
	if _save_settings_button.pressed.connect(_on_save_settings_pressed) != OK:
		push_warning("Could not connect SaveSettingsButton.pressed")
	if _tab_all_button.pressed.connect(_on_filter_selected.bind(BranchFilter.ALL)) != OK:
		push_warning("Could not connect TabAllButton")
	if _tab_bio_button.pressed.connect(_on_filter_selected.bind(BranchFilter.BIOLOGICAL)) != OK:
		push_warning("Could not connect TabBioButton")
	if _tab_eng_button.pressed.connect(_on_filter_selected.bind(BranchFilter.ENGINEERING)) != OK:
		push_warning("Could not connect TabEngButton")
	if _tab_mut_button.pressed.connect(_on_filter_selected.bind(BranchFilter.MUTATIONS)) != OK:
		push_warning("Could not connect TabMutButton")
	if _zone_1_button.pressed.connect(_on_zone_selected.bind(GameState.ZONE_1_MICRO_GARDEN)) != OK:
		push_warning("Could not connect Zone1Button")
	if _zone_2_button.pressed.connect(_on_zone_selected.bind(GameState.ZONE_2_FARM)) != OK:
		push_warning("Could not connect Zone2Button")

	if not GameSession.state_changed.is_connected(_on_state_changed):
		if GameSession.state_changed.connect(_on_state_changed) != OK:
			push_warning("Could not connect GameSession.state_changed")
	if not GameSession.settings_changed.is_connected(_on_settings_changed):
		if GameSession.settings_changed.connect(_on_settings_changed) != OK:
			push_warning("Could not connect GameSession.settings_changed")
	if not GameSession.zone_selection_changed.is_connected(_on_zone_selection_changed):
		if GameSession.zone_selection_changed.connect(_on_zone_selection_changed) != OK:
			push_warning("Could not connect GameSession.zone_selection_changed")

	_preselect_highest_unlocked_zone()
	_refresh_tab_styles()
	_refresh_state(GameSession.get_game_state())
	_refresh_settings(GameSession.get_settings())
	_initialized = true


func _exit_tree() -> void:
	if GameSession.state_changed.is_connected(_on_state_changed):
		GameSession.state_changed.disconnect(_on_state_changed)
	if GameSession.settings_changed.is_connected(_on_settings_changed):
		GameSession.settings_changed.disconnect(_on_settings_changed)
	if GameSession.zone_selection_changed.is_connected(_on_zone_selection_changed):
		GameSession.zone_selection_changed.disconnect(_on_zone_selection_changed)


func _setup_fx() -> void:
	_button_fx = UiButtonFx.new()
	_button_fx.name = "UiButtonFx"
	_button_fx.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_button_fx)
	_button_fx.register_button(_launch_incursion_button, UiButtonFx.SoundRole.CONFIRM)
	_button_fx.register_button(_prestige_button, UiButtonFx.SoundRole.CANCEL)
	_button_fx.register_button(_settings_button, UiButtonFx.SoundRole.CONFIRM)
	_button_fx.register_button(_save_settings_button, UiButtonFx.SoundRole.CONFIRM)
	_button_fx.register_button(_tab_all_button, UiButtonFx.SoundRole.CONFIRM)
	_button_fx.register_button(_tab_bio_button, UiButtonFx.SoundRole.CONFIRM)
	_button_fx.register_button(_tab_eng_button, UiButtonFx.SoundRole.CONFIRM)
	_button_fx.register_button(_tab_mut_button, UiButtonFx.SoundRole.CONFIRM)
	_button_fx.register_button(_zone_1_button, UiButtonFx.SoundRole.CONFIRM)
	_button_fx.register_button(_zone_2_button, UiButtonFx.SoundRole.CONFIRM)
	_button_fx.register_button(_fullscreen_check_box, UiButtonFx.SoundRole.CONFIRM)
	_button_fx.register_button(_gore_check_box, UiButtonFx.SoundRole.CONFIRM)
	_button_fx.register_slider(_master_slider)
	_button_fx.register_slider(_music_slider)
	_button_fx.register_slider(_sfx_slider)


func _apply_scifi_theme() -> void:
	_header_panel.add_theme_stylebox_override(
		&"panel",
		BioUiPalette.create_panel_style(BioUiPalette.PANEL_BG, BioUiPalette.CYAN_PRIMARY, 2, 12)
	)
	_round_summary_panel.add_theme_stylebox_override(
		&"panel",
		BioUiPalette.create_panel_style(BioUiPalette.PANEL_BG, BioUiPalette.BIOMASS_NEON, 1, 10)
	)
	_upgrades_panel.add_theme_stylebox_override(
		&"panel",
		BioUiPalette.create_panel_style(BioUiPalette.PANEL_BG, BioUiPalette.CYAN_PRIMARY, 2, 12)
	)
	_zone_selector_panel.add_theme_stylebox_override(
		&"panel",
		BioUiPalette.create_panel_style(BioUiPalette.PANEL_BG, BioUiPalette.SCRAP_AMBER, 1, 10)
	)
	_settings_panel.add_theme_stylebox_override(
		&"panel",
		BioUiPalette.create_panel_style(
			BioUiPalette.PANEL_BG_DEEP, BioUiPalette.CYAN_PRIMARY, 2, 14
		)
	)

	BioUiPalette.apply_comic_label_style(_header_label, BioUiPalette.COMIC_YELLOW, 30, 8)
	BioUiPalette.apply_comic_label_style(_biomass_title, BioUiPalette.TEXT_MUTED, 18, 4)
	BioUiPalette.apply_comic_label_style(_biomass_value_label, BioUiPalette.BIOMASS_NEON, 22, 6)
	BioUiPalette.apply_comic_label_style(_scrap_title, BioUiPalette.TEXT_MUTED, 18, 4)
	BioUiPalette.apply_comic_label_style(_scrap_value_label, BioUiPalette.SCRAP_AMBER, 22, 6)
	BioUiPalette.apply_comic_label_style(_chromosomes_title, BioUiPalette.TEXT_MUTED, 18, 4)
	BioUiPalette.apply_comic_label_style(_chromosomes_value_label, BioUiPalette.CYAN_PRIMARY, 22, 6)
	BioUiPalette.apply_comic_label_style(_round_summary_label, BioUiPalette.TEXT_PRIMARY, 16, 4)
	BioUiPalette.apply_comic_label_style(_no_active_upgrades_label, BioUiPalette.TEXT_MUTED, 16, 4)
	BioUiPalette.apply_comic_label_style(_zone_selector_title, BioUiPalette.SCRAP_AMBER, 16, 4)
	BioUiPalette.apply_comic_label_style(_zone_status_label, BioUiPalette.TEXT_MUTED, 15, 4)
	BioUiPalette.apply_comic_label_style(_settings_title, BioUiPalette.COMIC_YELLOW, 24, 6)

	BioUiPalette.apply_primary_button_style(_launch_incursion_button, BioUiPalette.CYAN_PRIMARY)
	BioUiPalette.apply_destructive_button_style(_prestige_button)
	BioUiPalette.apply_secondary_button_style(_settings_button, BioUiPalette.CYAN_PRIMARY)
	BioUiPalette.apply_primary_button_style(_save_settings_button, BioUiPalette.CYAN_PRIMARY)
	BioUiPalette.apply_slider_style(_master_slider, BioUiPalette.CYAN_PRIMARY)
	BioUiPalette.apply_slider_style(_music_slider, BioUiPalette.CYAN_PRIMARY)
	BioUiPalette.apply_slider_style(_sfx_slider, BioUiPalette.CYAN_PRIMARY)
	BioUiPalette.apply_checkbox_style(_fullscreen_check_box, BioUiPalette.CYAN_PRIMARY)
	BioUiPalette.apply_checkbox_style(_gore_check_box, BioUiPalette.BIOMASS_NEON)


func _refresh_tab_styles() -> void:
	BioUiPalette.apply_tab_button_style(
		_tab_all_button, BioUiPalette.CYAN_PRIMARY, _current_filter == BranchFilter.ALL
	)
	BioUiPalette.apply_tab_button_style(
		_tab_bio_button, BioUiPalette.BIOMASS_NEON, _current_filter == BranchFilter.BIOLOGICAL
	)
	BioUiPalette.apply_tab_button_style(
		_tab_eng_button, BioUiPalette.SCRAP_AMBER, _current_filter == BranchFilter.ENGINEERING
	)
	BioUiPalette.apply_tab_button_style(
		_tab_mut_button, BioUiPalette.CYAN_PRIMARY, _current_filter == BranchFilter.MUTATIONS
	)


func _on_filter_selected(branch_filter: int) -> void:
	_current_filter = branch_filter
	_refresh_tab_styles()
	_rebuild_upgrade_cards(GameSession.get_game_state())


func _refresh_state(state: GameState) -> void:
	var bio_str: String = "0"
	var scrap_str: String = "0"
	var chromo_str: String = "0"
	if state != null:
		bio_str = state.biomass.format_display()
		scrap_str = state.scrap.format_display()
		chromo_str = state.mutant_chromosomes.format_display()
		var active_scale: int = GameSession.get_current_scale_level()
		var active_factors: ScaleEvolutionTransition.ScaleFactors = (
			GameSession.get_active_scale_factors()
		)
		var summary_fmt: String = (
			"LIQUIDACIÓN DE RONDA // Escala %d (%.2fx) | Reservas activas: "
			+ "%s Biomasa · %s Chatarra · %s Cromosomas"
		)
		_round_summary_label.text = (
			summary_fmt
			% [active_scale, active_factors.framing_scale, bio_str, scrap_str, chromo_str]
		)
	_biomass_value_label.text = bio_str
	_scrap_value_label.text = scrap_str
	_chromosomes_value_label.text = chromo_str
	if _initialized and bio_str != _last_biomass:
		_pop_label(_biomass_value_label)
	if _initialized and scrap_str != _last_scrap:
		_pop_label(_scrap_value_label)
	_last_biomass = bio_str
	_last_scrap = scrap_str
	_refresh_zone_selector(state)
	_rebuild_upgrade_cards(state)


func _preselect_highest_unlocked_zone() -> void:
	var state: GameState = GameSession.get_game_state()
	if state == null:
		return
	var highest_zone: StringName = GameSession.get_highest_unlocked_zone()
	if state.scale_level >= 2 and state.active_zone != highest_zone:
		@warning_ignore("return_value_discarded")
		GameSession.select_incursion_zone(highest_zone)


func _refresh_zone_selector(state: GameState) -> void:
	var zone_2_unlocked: bool = state != null and state.is_zone_unlocked(GameState.ZONE_2_FARM)
	var active_zone: StringName = (
		state.active_zone if state != null else GameState.ZONE_1_MICRO_GARDEN
	)
	_zone_2_button.disabled = not zone_2_unlocked
	_zone_2_button.text = (
		"Zona 2: Granja (Pequeño)" if zone_2_unlocked else "Zona 2: Granja [Bloqueada]"
	)
	BioUiPalette.apply_tab_button_style(
		_zone_1_button, BioUiPalette.BIOMASS_NEON, active_zone == GameState.ZONE_1_MICRO_GARDEN
	)
	BioUiPalette.apply_tab_button_style(
		_zone_2_button,
		BioUiPalette.SCRAP_AMBER,
		zone_2_unlocked and active_zone == GameState.ZONE_2_FARM
	)
	if not zone_2_unlocked:
		_zone_status_label.text = "Requiere Escala 2 (400 M.I.) para desbloquear Zona 2"
	elif active_zone == GameState.ZONE_2_FARM:
		_zone_status_label.text = "Objetivo activo: Zona 2 (Granja · Escala 2)"
	else:
		_zone_status_label.text = "Objetivo activo: Zona 1 (Jardín · Escala 1)"


func _on_zone_selected(zone_id: StringName) -> void:
	if not GameSession.select_incursion_zone(zone_id):
		if _button_fx != null:
			_button_fx.play_cancel_sfx()
		return
	_refresh_zone_selector(GameSession.get_game_state())


func _on_zone_selection_changed(_zone_id: StringName, _is_unlocked: bool) -> void:
	_refresh_zone_selector(GameSession.get_game_state())


func _pop_label(label: Label) -> void:
	label.pivot_offset = label.size * 0.5
	var tween: Tween = label.create_tween()
	@warning_ignore("return_value_discarded")
	tween.set_trans(Tween.TRANS_QUAD)
	@warning_ignore("return_value_discarded")
	tween.set_ease(Tween.EASE_OUT)
	@warning_ignore("return_value_discarded")
	tween.tween_property(label, "scale", Vector2(1.26, 0.82), 0.05)
	@warning_ignore("return_value_discarded")
	tween.set_trans(Tween.TRANS_BACK)
	@warning_ignore("return_value_discarded")
	tween.tween_property(label, "scale", Vector2(0.94, 1.15), 0.06)
	@warning_ignore("return_value_discarded")
	tween.tween_property(label, "scale", Vector2.ONE, 0.09)


func _branch_accent(branch: int) -> Color:
	match branch:
		UpgradeDefinition.Branch.BIOLOGICAL:
			return BioUiPalette.BIOMASS_NEON
		UpgradeDefinition.Branch.ENGINEERING:
			return BioUiPalette.SCRAP_AMBER
		_:
			return BioUiPalette.CYAN_PRIMARY


func _rebuild_upgrade_cards(state: GameState) -> void:
	for child: Node in _upgrades_container.get_children():
		_upgrades_container.remove_child(child)
		child.queue_free()

	var definitions: Array[UpgradeDefinition] = GameSession.get_upgrade_definitions()
	var active_count: int = 0
	for def: UpgradeDefinition in definitions:
		if not ACTIVE_UPGRADE_IDS.has(def.id):
			continue
		if _current_filter != BranchFilter.ALL and int(def.branch) != _current_filter:
			continue
		active_count += 1

		var accent: Color = _branch_accent(int(def.branch))
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override(
			&"panel", BioUiPalette.create_panel_style(BioUiPalette.PANEL_BG_DEEP, accent, 1, 8)
		)
		var margin: MarginContainer = MarginContainer.new()
		margin.add_theme_constant_override(&"margin_left", 16)
		margin.add_theme_constant_override(&"margin_top", 12)
		margin.add_theme_constant_override(&"margin_right", 16)
		margin.add_theme_constant_override(&"margin_bottom", 12)
		card.add_child(margin)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		margin.add_child(row)

		var level: int = state.get_upgrade_level(def.id) if state != null else 0
		var is_max: bool = state != null and UpgradeCalculator.is_max_level(def, level)
		var next_cost: BigNumber = UpgradeCalculator.calculate_cost(def, level)
		var cost_text: String = "MAX" if is_max else next_cost.format_display()
		var max_display_level: int = def.max_level + 1 if def.max_level > 0 else level + 1
		var extra_info: String = ""
		if def.id == &"beam_width":
			var cur_cap: int = MothershipUpgradeEffects.beam_max_simultaneous_targets(level)
			if is_max:
				extra_info = " — Presas simultáneas: %d (MAX)" % cur_cap
			else:
				var next_cap: int = MothershipUpgradeEffects.beam_max_simultaneous_targets(
					level + 1
				)
				extra_info = " — Presas simultáneas: %d → %d" % [cur_cap, next_cap]
		var info_label: Label = Label.new()
		info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		BioUiPalette.apply_comic_label_style(info_label, BioUiPalette.TEXT_PRIMARY, 17, 4)
		info_label.text = (
			"%s (Nivel %d/%d) — Coste: %s%s — %s"
			% [
				def.display_name,
				level + 1,
				max_display_level,
				cost_text,
				extra_info,
				def.description
			]
		)
		row.add_child(info_label)

		var buy_button: Button = Button.new()
		buy_button.custom_minimum_size = Vector2(140, 42)
		buy_button.text = "MAX" if is_max else "Comprar"
		buy_button.disabled = (
			state == null or is_max or not UpgradeCalculator.can_afford(state, def)
		)
		BioUiPalette.apply_secondary_button_style(buy_button, accent)
		if _button_fx != null:
			_button_fx.register_button(buy_button, UiButtonFx.SoundRole.CONFIRM)
		var upgrade_id: StringName = def.id
		if buy_button.pressed.connect(func() -> void: _on_buy_upgrade_pressed(upgrade_id)) != OK:
			push_warning("Could not connect upgrade button for %s" % String(upgrade_id))
		row.add_child(buy_button)

		_upgrades_container.add_child(card)

	_no_active_upgrades_label.visible = active_count == 0


func _refresh_settings(settings: SettingsState) -> void:
	if settings == null:
		return
	_master_slider.value = float(settings.master_volume_percent)
	_music_slider.value = float(settings.music_volume_percent)
	_sfx_slider.value = float(settings.sfx_volume_percent)
	_gore_check_box.button_pressed = settings.satirical_gore_enabled
	_fullscreen_check_box.button_pressed = (
		DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	)


func _on_state_changed(current_state: GameState) -> void:
	_refresh_state(current_state)


func _on_settings_changed(current_settings: SettingsState) -> void:
	_refresh_settings(current_settings)


func _on_buy_upgrade_pressed(upgrade_id: StringName) -> void:
	if not GameSession.purchase_upgrade(upgrade_id):
		if _button_fx != null:
			_button_fx.play_cancel_sfx()
		return


func _on_launch_incursion_pressed() -> void:
	if not GameSession.start_incursion():
		return


func _on_prestige_pressed() -> void:
	if not GameSession.perform_prestige(BigNumber.try_parse(1.0, 0)):
		if _button_fx != null:
			_button_fx.play_cancel_sfx()
		return


func _on_settings_pressed() -> void:
	var open_next: bool = not _settings_panel.visible
	if open_next:
		_refresh_settings(GameSession.get_settings())
	@warning_ignore("return_value_discarded")
	BioUiPalette.fade_control(_settings_panel, open_next, 0.25)


func _on_save_settings_pressed() -> void:
	DisplayServer.window_set_mode(
		(
			DisplayServer.WINDOW_MODE_FULLSCREEN
			if _fullscreen_check_box.button_pressed
			else DisplayServer.WINDOW_MODE_WINDOWED
		)
	)
	var saved: bool = GameSession.save_user_settings(
		int(_master_slider.value),
		int(_music_slider.value),
		int(_sfx_slider.value),
		_gore_check_box.button_pressed
	)
	if saved or not saved:
		@warning_ignore("return_value_discarded")
		BioUiPalette.fade_control(_settings_panel, false, 0.25)
