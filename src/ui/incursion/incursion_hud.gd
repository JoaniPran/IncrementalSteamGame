extends MarginContainer

const DEFAULT_ZONE_TEXT: String = "Zona 1: Micro / Jardín (1x)"

@onready var _zone_label: Label = %ZoneLabel
@onready var _antimatter_label: Label = %AntimatterLabel
@onready var _antimatter_bar: ProgressBar = %AntimatterBar
@onready var _fuel_critical_label: Label = %FuelCriticalLabel
@onready var _integrity_label: Label = %IntegrityLabel
@onready var _biomass_label: Label = %BiomassLabel
@onready var _streak_label: Label = %StreakLabel


func _ready() -> void:
	_zone_label.text = DEFAULT_ZONE_TEXT
	_connect_session_signals()
	sync_from_session(GameSession.get_active_incursion())
	_update_biomass(GameSession.get_incursion_biomass_display())
	_update_streak(GameSession.get_incursion_manual_streak())


func _exit_tree() -> void:
	_disconnect_session_signals()


func _process(_delta: float) -> void:
	sync_from_session(GameSession.get_active_incursion())


func sync_from_session(incursion: IncursionSession) -> void:
	if incursion == null:
		_antimatter_label.text = "Antimateria: 20.0 s"
		_antimatter_bar.value = 0.0
		_fuel_critical_label.visible = false
		_integrity_label.text = "Integridad: 100%"
		return
	_antimatter_label.text = "Antimateria: %.1f s" % _antimatter_seconds(incursion)
	_antimatter_bar.value = clampf(incursion.antimatter.percent_100(), 0.0, 100.0)
	_fuel_critical_label.visible = incursion.antimatter.is_critical()
	_integrity_label.text = (
		"Integridad: %d%%" % int(roundf(clampf(incursion.ufo_integrity_percent, 0.0, 100.0)))
	)


func _antimatter_seconds(incursion: IncursionSession) -> float:
	var remaining: BigNumber = incursion.antimatter.remaining_seconds
	return maxf(remaining.mantissa() * pow(10.0, float(remaining.exponent())), 0.0)


func _connect_session_signals() -> void:
	if not GameSession.incursion_started.is_connected(_on_incursion_started):
		var err_started: Error = GameSession.incursion_started.connect(_on_incursion_started)
		assert(err_started == OK)
	if not GameSession.incursion_biomass_changed.is_connected(_on_incursion_biomass_changed):
		var err_bio: Error = GameSession.incursion_biomass_changed.connect(
			_on_incursion_biomass_changed
		)
		assert(err_bio == OK)
	if not GameSession.incursion_streak_changed.is_connected(_on_incursion_streak_changed):
		var err_streak: Error = GameSession.incursion_streak_changed.connect(
			_on_incursion_streak_changed
		)
		assert(err_streak == OK)
	if not GameSession.incursion_pause_changed.is_connected(_on_incursion_pause_changed):
		var err_pause: Error = GameSession.incursion_pause_changed.connect(
			_on_incursion_pause_changed
		)
		assert(err_pause == OK)
	if not GameSession.incursion_antimatter_changed.is_connected(
		_on_incursion_antimatter_changed
	):
		var err_am: Error = GameSession.incursion_antimatter_changed.connect(
			_on_incursion_antimatter_changed
		)
		assert(err_am == OK)
	if not GameSession.incursion_fuel_critical_changed.is_connected(
		_on_incursion_fuel_critical_changed
	):
		var err_crit: Error = GameSession.incursion_fuel_critical_changed.connect(
			_on_incursion_fuel_critical_changed
		)
		assert(err_crit == OK)
	if not GameSession.incursion_retreat_started.is_connected(_on_incursion_retreat_started):
		var err_retreat: Error = GameSession.incursion_retreat_started.connect(
			_on_incursion_retreat_started
		)
		assert(err_retreat == OK)


func _disconnect_session_signals() -> void:
	if GameSession.incursion_started.is_connected(_on_incursion_started):
		GameSession.incursion_started.disconnect(_on_incursion_started)
	if GameSession.incursion_biomass_changed.is_connected(_on_incursion_biomass_changed):
		GameSession.incursion_biomass_changed.disconnect(_on_incursion_biomass_changed)
	if GameSession.incursion_streak_changed.is_connected(_on_incursion_streak_changed):
		GameSession.incursion_streak_changed.disconnect(_on_incursion_streak_changed)
	if GameSession.incursion_pause_changed.is_connected(_on_incursion_pause_changed):
		GameSession.incursion_pause_changed.disconnect(_on_incursion_pause_changed)
	if GameSession.incursion_antimatter_changed.is_connected(
		_on_incursion_antimatter_changed
	):
		GameSession.incursion_antimatter_changed.disconnect(_on_incursion_antimatter_changed)
	if GameSession.incursion_fuel_critical_changed.is_connected(
		_on_incursion_fuel_critical_changed
	):
		GameSession.incursion_fuel_critical_changed.disconnect(
			_on_incursion_fuel_critical_changed
		)
	if GameSession.incursion_retreat_started.is_connected(_on_incursion_retreat_started):
		GameSession.incursion_retreat_started.disconnect(_on_incursion_retreat_started)


func _on_incursion_started(session: IncursionSession) -> void:
	sync_from_session(session)
	_update_biomass(GameSession.get_incursion_biomass_display())
	_update_streak(GameSession.get_incursion_manual_streak())


func _on_incursion_biomass_changed(_pending_biomass: BigNumber, formatted_display: String) -> void:
	_update_biomass(formatted_display)


func _on_incursion_streak_changed(manual_streak: int) -> void:
	_update_streak(manual_streak)


func _on_incursion_pause_changed(_is_paused: bool) -> void:
	sync_from_session(GameSession.get_active_incursion())


func _on_incursion_antimatter_changed(
	remaining_seconds: float, _max_seconds: float, percent: float
) -> void:
	_antimatter_label.text = "Antimateria: %.1f s" % maxf(remaining_seconds, 0.0)
	_antimatter_bar.value = clampf(percent * 100.0, 0.0, 100.0)


func _on_incursion_fuel_critical_changed(is_critical: bool) -> void:
	_fuel_critical_label.visible = is_critical


func _on_incursion_retreat_started(_reason: int) -> void:
	_fuel_critical_label.visible = false


func _update_biomass(formatted_display: String) -> void:
	_biomass_label.text = "Biomasa: %s" % formatted_display


func _update_streak(manual_streak: int) -> void:
	var clamped_streak: int = maxi(manual_streak, 0)
	_streak_label.visible = clamped_streak >= 1
	_streak_label.text = "Racha: x%d" % clamped_streak
