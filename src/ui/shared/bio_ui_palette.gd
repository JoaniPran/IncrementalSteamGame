class_name BioUiPalette
extends RefCounted

# Castle Crashers-inspired vibrant flat cartoon palette
const CYAN_PRIMARY: Color = Color("#2EC4B6")
const CYAN_DIM: Color = Color(0.1804, 0.7686, 0.7137, 0.55)
const CYAN_GLOW: Color = Color("#48E5D6")
const BIOMASS_NEON: Color = Color("#5CE62E")
const SCRAP_AMBER: Color = Color("#FF9F1C")
const DANGER_RED: Color = Color("#E71D36")
const INK_BLACK: Color = Color("#0D0D0F")
const COMIC_YELLOW: Color = Color("#FFE14D")

# Flat cel-shaded panel backgrounds (no soft blur)
const PANEL_BG: Color = Color("#1E2942")
const PANEL_BG_DEEP: Color = Color("#161F33")
const PANEL_BG_HUD: Color = Color("#1B253B")

const TEXT_PRIMARY: Color = Color("#FFFFFF")
const TEXT_MUTED: Color = Color("#D6E4F0")
const TEXT_DARK: Color = Color("#0D0D0F")


static func create_panel_style(
	bg_color: Color = PANEL_BG,
	_accent_color: Color = CYAN_PRIMARY,
	border_width: int = 4,
	corner_radius: int = 14
) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = bg_color
	box.border_color = INK_BLACK
	box.border_width_left = border_width
	box.border_width_top = border_width
	box.border_width_right = border_width
	box.border_width_bottom = border_width + 2
	box.corner_radius_top_left = corner_radius
	box.corner_radius_top_right = corner_radius
	box.corner_radius_bottom_right = corner_radius
	box.corner_radius_bottom_left = corner_radius
	# Hard unblurred comic drop shadow
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.92)
	box.shadow_size = 0
	box.shadow_offset = Vector2(5, 6)
	return box


static func create_plaque_style(
	fill_color: Color, border_width: int = 3, corner_radius: int = 12
) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill_color
	box.border_color = INK_BLACK
	box.border_width_left = border_width
	box.border_width_top = border_width
	box.border_width_right = border_width
	box.border_width_bottom = border_width + 2
	box.corner_radius_top_left = corner_radius
	box.corner_radius_top_right = corner_radius
	box.corner_radius_bottom_right = corner_radius
	box.corner_radius_bottom_left = corner_radius
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.92)
	box.shadow_size = 0
	box.shadow_offset = Vector2(3, 4)
	box.content_margin_left = 12.0
	box.content_margin_right = 12.0
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	return box


static func apply_comic_label_style(
	label: Label,
	font_color: Color = TEXT_PRIMARY,
	font_size: int = 18,
	outline_size: int = 5
) -> void:
	label.add_theme_color_override(&"font_color", font_color)
	label.add_theme_color_override(&"font_outline_color", INK_BLACK)
	label.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	label.add_theme_constant_override(&"outline_size", outline_size)
	label.add_theme_constant_override(&"shadow_offset_x", 3)
	label.add_theme_constant_override(&"shadow_offset_y", 3)
	label.add_theme_constant_override(&"shadow_outline_size", 0)
	label.add_theme_font_size_override(&"font_size", font_size)


static func apply_primary_button_style(button: Button, accent: Color = CYAN_PRIMARY) -> void:
	var normal: StyleBoxFlat = create_plaque_style(accent, 4, 14)
	normal.shadow_offset = Vector2(4, 6)
	var hover: StyleBoxFlat = create_plaque_style(accent.lightened(0.16), 4, 14)
	hover.shadow_offset = Vector2(5, 7)
	var pressed: StyleBoxFlat = create_plaque_style(accent.darkened(0.16), 4, 14)
	pressed.shadow_offset = Vector2(1, 2)
	var disabled: StyleBoxFlat = create_plaque_style(Color("#465066"), 3, 14)
	disabled.shadow_offset = Vector2(2, 3)

	button.add_theme_stylebox_override(&"normal", normal)
	button.add_theme_stylebox_override(&"hover", hover)
	button.add_theme_stylebox_override(&"focus", hover)
	button.add_theme_stylebox_override(&"pressed", pressed)
	button.add_theme_stylebox_override(&"disabled", disabled)
	button.add_theme_color_override(&"font_color", TEXT_PRIMARY)
	button.add_theme_color_override(&"font_hover_color", COMIC_YELLOW)
	button.add_theme_color_override(&"font_focus_color", COMIC_YELLOW)
	button.add_theme_color_override(&"font_pressed_color", TEXT_PRIMARY)
	button.add_theme_color_override(&"font_disabled_color", Color("#9AA6B8"))
	button.add_theme_color_override(&"font_outline_color", INK_BLACK)
	button.add_theme_constant_override(&"outline_size", 6)
	button.add_theme_font_size_override(&"font_size", 22)


static func apply_secondary_button_style(
	button: Button, accent_color: Color = CYAN_PRIMARY
) -> void:
	var normal: StyleBoxFlat = create_plaque_style(accent_color.darkened(0.12), 3, 12)
	normal.shadow_offset = Vector2(3, 5)
	var hover: StyleBoxFlat = create_plaque_style(accent_color.lightened(0.12), 4, 12)
	hover.shadow_offset = Vector2(4, 6)
	var pressed: StyleBoxFlat = create_plaque_style(accent_color.darkened(0.24), 3, 12)
	pressed.shadow_offset = Vector2(1, 2)
	var disabled: StyleBoxFlat = create_plaque_style(Color("#3C465A"), 3, 12)
	disabled.shadow_offset = Vector2(2, 2)

	button.add_theme_stylebox_override(&"normal", normal)
	button.add_theme_stylebox_override(&"hover", hover)
	button.add_theme_stylebox_override(&"focus", hover)
	button.add_theme_stylebox_override(&"pressed", pressed)
	button.add_theme_stylebox_override(&"disabled", disabled)
	button.add_theme_color_override(&"font_color", TEXT_PRIMARY)
	button.add_theme_color_override(&"font_hover_color", COMIC_YELLOW)
	button.add_theme_color_override(&"font_focus_color", COMIC_YELLOW)
	button.add_theme_color_override(&"font_pressed_color", TEXT_PRIMARY)
	button.add_theme_color_override(&"font_disabled_color", Color("#8C98AB"))
	button.add_theme_color_override(&"font_outline_color", INK_BLACK)
	button.add_theme_constant_override(&"outline_size", 5)
	button.add_theme_font_size_override(&"font_size", 18)


static func apply_destructive_button_style(button: Button) -> void:
	apply_primary_button_style(button, DANGER_RED)
	button.add_theme_font_size_override(&"font_size", 19)


static func apply_tab_button_style(
	button: Button, accent_color: Color, is_active: bool
) -> void:
	if is_active:
		apply_primary_button_style(button, accent_color)
		button.add_theme_font_size_override(&"font_size", 16)
	else:
		apply_secondary_button_style(button, Color("#2E3B59"))
		button.add_theme_font_size_override(&"font_size", 16)


static func apply_slider_style(slider: HSlider, accent_color: Color = CYAN_PRIMARY) -> void:
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = Color("#121826")
	track.border_color = INK_BLACK
	track.border_width_left = 3
	track.border_width_top = 3
	track.border_width_right = 3
	track.border_width_bottom = 3
	track.corner_radius_top_left = 8
	track.corner_radius_top_right = 8
	track.corner_radius_bottom_right = 8
	track.corner_radius_bottom_left = 8
	track.content_margin_top = 6.0
	track.content_margin_bottom = 6.0

	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = accent_color
	fill.border_color = INK_BLACK
	fill.border_width_left = 2
	fill.border_width_top = 2
	fill.border_width_bottom = 2
	fill.corner_radius_top_left = 6
	fill.corner_radius_top_right = 6
	fill.corner_radius_bottom_right = 6
	fill.corner_radius_bottom_left = 6

	var fill_hi: StyleBoxFlat = fill.duplicate() as StyleBoxFlat
	fill_hi.bg_color = accent_color.lightened(0.18)

	slider.add_theme_stylebox_override(&"slider", track)
	slider.add_theme_stylebox_override(&"grabber_area", fill)
	slider.add_theme_stylebox_override(&"grabber_area_highlight", fill_hi)


static func apply_checkbox_style(checkbox: CheckBox, accent_color: Color = CYAN_PRIMARY) -> void:
	var normal: StyleBoxFlat = create_plaque_style(Color("#25324E"), 3, 10)
	var hover: StyleBoxFlat = create_plaque_style(accent_color.darkened(0.15), 3, 10)
	checkbox.add_theme_stylebox_override(&"normal", normal)
	checkbox.add_theme_stylebox_override(&"hover", hover)
	checkbox.add_theme_stylebox_override(&"focus", hover)
	checkbox.add_theme_stylebox_override(&"pressed", hover)
	checkbox.add_theme_stylebox_override(&"hover_pressed", hover)
	checkbox.add_theme_color_override(&"font_color", TEXT_PRIMARY)
	checkbox.add_theme_color_override(&"font_hover_color", COMIC_YELLOW)
	checkbox.add_theme_color_override(&"font_focus_color", COMIC_YELLOW)
	checkbox.add_theme_color_override(&"font_pressed_color", COMIC_YELLOW)
	checkbox.add_theme_color_override(&"font_outline_color", INK_BLACK)
	checkbox.add_theme_constant_override(&"outline_size", 4)
	checkbox.add_theme_font_size_override(&"font_size", 16)


static func apply_progress_bar_style(
	bar: ProgressBar, fill_color: Color = CYAN_PRIMARY
) -> void:
	var bg: StyleBoxFlat = create_plaque_style(Color("#121826"), 3, 10)
	bg.content_margin_left = 0.0
	bg.content_margin_right = 0.0
	bg.content_margin_top = 0.0
	bg.content_margin_bottom = 0.0
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.border_color = INK_BLACK
	fill.border_width_left = 2
	fill.border_width_top = 2
	fill.border_width_right = 2
	fill.border_width_bottom = 2
	fill.corner_radius_top_left = 8
	fill.corner_radius_top_right = 8
	fill.corner_radius_bottom_right = 8
	fill.corner_radius_bottom_left = 8
	bar.add_theme_stylebox_override(&"background", bg)
	bar.add_theme_stylebox_override(&"fill", fill)
	bar.add_theme_color_override(&"font_color", TEXT_PRIMARY)
	bar.add_theme_color_override(&"font_outline_color", INK_BLACK)
	bar.add_theme_constant_override(&"outline_size", 4)


static func fade_control(
	ctrl: Control, show_ctrl: bool, duration_sec: float = 0.20
) -> Tween:
	if ctrl == null:
		return null
	ctrl.pivot_offset = ctrl.size * 0.5
	var tween: Tween = ctrl.create_tween()
	@warning_ignore("return_value_discarded")
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	@warning_ignore("return_value_discarded")
	tween.set_parallel(true)
	if show_ctrl:
		ctrl.visible = true
		ctrl.modulate.a = 0.0
		ctrl.scale = Vector2(0.86, 1.12)
		@warning_ignore("return_value_discarded")
		tween.set_trans(Tween.TRANS_BACK)
		@warning_ignore("return_value_discarded")
		tween.set_ease(Tween.EASE_OUT)
		@warning_ignore("return_value_discarded")
		tween.tween_property(ctrl, "modulate:a", 1.0, duration_sec * 0.7)
		@warning_ignore("return_value_discarded")
		tween.tween_property(ctrl, "scale", Vector2.ONE, duration_sec)
	else:
		@warning_ignore("return_value_discarded")
		tween.set_trans(Tween.TRANS_CUBIC)
		@warning_ignore("return_value_discarded")
		tween.set_ease(Tween.EASE_IN)
		@warning_ignore("return_value_discarded")
		tween.tween_property(ctrl, "modulate:a", 0.0, duration_sec * 0.75)
		@warning_ignore("return_value_discarded")
		tween.tween_property(ctrl, "scale", Vector2(0.92, 0.92), duration_sec * 0.75)
		@warning_ignore("return_value_discarded")
		tween.chain().tween_callback(func() -> void: ctrl.visible = false)
	return tween
