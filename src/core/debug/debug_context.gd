class_name DebugContext
extends RefCounted

enum ScreenState {
	MAIN_MENU = 0,
	MOTHERSHIP = 1,
	INCURSION = 2,
	PAUSED = 3,
	MODAL_OPEN = 4,
}

const _ACTION_NONE: int = 0
const _ACTION_REFILL_ANTIMATTER: int = 4

var screen: ScreenState = ScreenState.MAIN_MENU
var is_paused: bool = false
var modal_open: bool = false
var panel_visible: bool = false
var has_active_incursion: bool = false


func resolve_effective_state() -> ScreenState:
	if modal_open:
		return ScreenState.MODAL_OPEN
	if is_paused:
		return ScreenState.PAUSED
	return screen


func can_toggle_panel(debug_tools_enabled: bool) -> bool:
	return debug_tools_enabled


func can_execute_action(debug_tools_enabled: bool, action: int) -> bool:
	if not debug_tools_enabled:
		return false
	if not panel_visible:
		return false
	if action == _ACTION_NONE:
		return false
	if modal_open or is_paused:
		return false
	if screen == ScreenState.MAIN_MENU:
		return false
	if action == _ACTION_REFILL_ANTIMATTER:
		return has_active_incursion and screen == ScreenState.INCURSION
	return true
