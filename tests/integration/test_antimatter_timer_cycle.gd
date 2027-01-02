extends GutTest

const HUD_SCENE: PackedScene = preload("res://src/ui/incursion/IncursionHud.tscn")
const GameSessionScript = preload("res://src/services/game_session.gd")
const IncursionHudScript = preload("res://src/ui/incursion/incursion_hud.gd")
const BioUiPalette = preload("res://src/ui/shared/bio_ui_palette.gd")

var _harness: CycleHarness = null
var _session: GameSessionScript = null
var _hud: IncursionHudScript = null


func before_each() -> void:
	_harness = CycleHarness.new()
	_session = _harness.attach(self)
	_hud = HUD_SCENE.instantiate() as IncursionHudScript
	add_child(_hud)
	_hud.set_process(false)
	assert_eq(
		_session.incursion_antimatter_changed.connect(_hud._on_incursion_antimatter_changed), OK
	)
	assert_eq(
		_session.incursion_fuel_critical_changed.connect(_hud._on_incursion_fuel_critical_changed),
		OK
	)
	assert_eq(_session.incursion_pause_changed.connect(_hud._on_incursion_pause_changed), OK)
	assert_eq(_session.incursion_retreat_started.connect(_hud._on_incursion_retreat_started), OK)
	assert_eq(_session.incursion_ended.connect(_hud._on_incursion_ended), OK)
	assert_eq(_session.incursion_started.connect(_hud._on_incursion_started), OK)


func after_each() -> void:
	if _hud != null:
		remove_child(_hud)
		_hud.free()
		_hud = null
	_harness.cleanup()
	_harness = null
	_session = null


func _bar() -> ProgressBar:
	return _hud.get_node("%AntimatterBar") as ProgressBar


func _critical_label() -> Label:
	return _hud.get_node("%FuelCriticalLabel") as Label


func _start_cycle() -> void:
	assert_true(_session.start_new_game(false), "Harness must start a clean cycle")
	_hud.sync_from_session(_session.get_active_incursion())


func test_us1_incursion_starts_with_full_bar_and_drains_linearly() -> void:
	_start_cycle()

	assert_almost_eq(_bar().max_value, 100.0, 1e-6)
	assert_almost_eq(_bar().value, 100.0, 1e-6, "Bar must start at 100%")
	assert_false(_critical_label().visible, "Critical label must stay hidden at full tank")

	_harness.advance(10, 0.05)
	assert_almost_eq(_session.get_tracked_antimatter_seconds(), 19.5, 1e-5)
	assert_almost_eq(_bar().value, 97.5, 1e-4, "Bar must follow percent_100()")
	assert_true(_bar().value >= 0.0 and _bar().value <= 100.0)


func test_us1_30fps_and_144fps_drain_equivalently_and_spikes_are_clamped() -> void:
	_start_cycle()
	_harness.advance(30, 1.0 / 30.0)
	var at_30_fps: float = _session.get_tracked_antimatter_seconds()
	_hud.sync_from_session(_session.get_active_incursion())
	var bar_30_fps: float = _bar().value

	assert_true(_session.start_incursion(), "Second cycle must start")
	assert_almost_eq(_session.get_tracked_antimatter_seconds(), 20.0, 1e-5)
	_harness.advance(144, 1.0 / 144.0)
	var at_144_fps: float = _session.get_tracked_antimatter_seconds()
	_hud.sync_from_session(_session.get_active_incursion())
	var bar_144_fps: float = _bar().value

	assert_almost_eq(
		at_30_fps, at_144_fps, SimulationEngine.FIXED_TICK_SECONDS, "FPS must not alter drain"
	)
	assert_almost_eq(bar_30_fps, bar_144_fps, 1.0, "HUD bar must be FPS independent")

	assert_true(_session.start_incursion(), "Third cycle must start")
	_harness.advance(1, 0.25)
	assert_almost_eq(
		_session.get_tracked_antimatter_seconds(),
		19.75,
		1e-5,
		"A 0.25 s spike must drain exactly five fixed ticks"
	)
	_harness.advance(1, 2.0)
	assert_almost_eq(
		_session.get_tracked_antimatter_seconds(),
		19.5,
		1e-5,
		"Large deltas must be clamped by MAX_FRAME_DELTA"
	)


func test_us1_pause_freezes_bar_and_resume_does_not_accumulate_time() -> void:
	_start_cycle()
	_harness.advance(20, 0.05)
	var before_pause: float = _session.get_tracked_antimatter_seconds()
	_hud.sync_from_session(_session.get_active_incursion())
	var bar_before_pause: float = _bar().value

	_session.set_incursion_paused(true)
	_harness.advance(60, 1.0 / 30.0)

	assert_almost_eq(
		_session.get_tracked_antimatter_seconds(), before_pause, 1e-6, "Pause must freeze reserve"
	)
	assert_almost_eq(_bar().value, bar_before_pause, 1e-5, "Pause must freeze the HUD bar")

	_session.set_incursion_paused(false)
	_harness.advance(5, 0.05)
	assert_almost_eq(
		_session.get_tracked_antimatter_seconds(),
		before_pause - 0.25,
		1e-5,
		"Resume must not apply paused delta"
	)


func test_us1_reserve_floors_at_zero_without_negative_values() -> void:
	_start_cycle()
	_harness.advance(100, 1.0)

	assert_almost_eq(_session.get_tracked_antimatter_seconds(), 0.0, 1e-6)
	assert_almost_eq(_bar().value, 0.0, 1e-6, "Bar must hit exact zero")
	assert_true(_bar().value >= 0.0, "Bar must never go negative")

	_harness.advance(20, 1.0)
	assert_almost_eq(
		_session.get_tracked_antimatter_seconds(), 0.0, 1e-6, "Reserve must stay floored at zero"
	)
	assert_true(_bar().value >= 0.0)


func test_us1_critical_signal_fires_when_crossing_twenty_five_percent() -> void:
	_start_cycle()
	watch_signals(_session)

	var remaining: float = _session.get_tracked_antimatter_seconds()
	var guard: int = 0
	while remaining > 5.0 and guard < 100:
		_harness.advance(1, 1.0)
		remaining = _session.get_tracked_antimatter_seconds()
		guard += 1

	assert_signal_emitted_with_parameters(_session, "incursion_fuel_critical_changed", [true])
	assert_true(_critical_label().visible, "Critical label must show after crossing 25%")
	assert_eq(_critical_label().text, "Antimateria Crítica")
	assert_between(_bar().value, 0.0, 25.0, "Critical bar must stay under the threshold")


func _alarm_sfx() -> AudioStreamPlayer:
	return _hud.get_node("%CriticalAlarmSfx") as AudioStreamPlayer


func _bar_fill_color() -> Color:
	var fill_box: StyleBox = _bar().get_theme_stylebox(&"fill")
	if fill_box is StyleBoxFlat:
		return (fill_box as StyleBoxFlat).bg_color
	return Color.TRANSPARENT


func _drain_to_critical() -> void:
	var guard: int = 0
	while _session.get_tracked_antimatter_seconds() > 4.0 and guard < 100:
		_harness.advance(1, 0.25)
		guard += 1
	_hud.sync_from_session(_session.get_active_incursion())


func test_us413_hud_critical_blink_red_violet_sfx_bus_and_recovery_to_cyan() -> void:
	_start_cycle()
	var sfx: AudioStreamPlayer = _alarm_sfx()
	assert_not_null(sfx, "HUD must provide %CriticalAlarmSfx AudioStreamPlayer")
	assert_eq(sfx.bus, &"SFX", "Critical alarm must route to SFX bus")
	assert_true(
		sfx.stream is AudioStreamWAV,
		"Null @export critical_alarm_stream must generate procedural AudioStreamWAV"
	)
	assert_eq(_bar_fill_color(), BioUiPalette.CYAN_PRIMARY, "Base bar color must be cyan")

	# Drain to < 25% (e.g. 4.0s / 20.0s = 20%)
	_drain_to_critical()
	assert_true(_critical_label().visible)
	assert_eq(_critical_label().text, "Antimateria Crítica")
	assert_true(sfx.playing, "Entering critical state must trigger immediate alarm beep")
	assert_eq(_bar_fill_color(), BioUiPalette.DANGER_RED, "Initial critical color must be red")

	# Advance blink phase into violet half-cycle
	_hud._update_warning_blink(0.30)
	assert_eq(
		_bar_fill_color(),
		IncursionHudScript.CRITICAL_VIOLET,
		"Critical blink must alternate between DANGER_RED and CRITICAL_VIOLET"
	)

	# Recover >= 25% (e.g. refill to 10.0s = 50%)
	_session.get_active_incursion().antimatter.remaining_seconds = BigNumber.from_non_negative(10.0)
	_hud.sync_from_session(_session.get_active_incursion())
	assert_false(_critical_label().visible, "Label must hide on recovery >= 25%")
	assert_false(sfx.playing, "Audio must stop immediately on recovery >= 25%")
	assert_eq(_bar_fill_color(), BioUiPalette.CYAN_PRIMARY, "Bar must restore cyan on recovery")


func test_us413_hud_stops_on_pause_resumes_if_critical_and_cleans_on_retreat_abort_exit() -> void:
	_start_cycle()
	var sfx: AudioStreamPlayer = _alarm_sfx()

	# Enter critical state
	_drain_to_critical()
	assert_true(sfx.playing)

	# Pause: must stop audio and freeze blink
	_session.set_incursion_paused(true)
	assert_false(sfx.playing, "Pause must stop critical alarm audio immediately")
	var phase_before_pause: float = _hud._warning_blink_phase
	_hud._update_warning_blink(0.25)
	assert_almost_eq(
		_hud._warning_blink_phase, phase_before_pause, 1e-6, "Blink phase must freeze during pause"
	)

	# Unpause while still < 25% and > 0%: must resume
	_session.set_incursion_paused(false)
	_hud.sync_from_session(_session.get_active_incursion())
	assert_true(_critical_label().visible)
	assert_true(sfx.playing, "Unpausing while still critical must resume alarm")

	# Orbital withdrawal (retreat started): must stop and clean up
	_session.incursion_retreat_started.emit(IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA)
	assert_false(_critical_label().visible, "Retreat must hide critical label")
	assert_false(sfx.playing, "Retreat must stop alarm audio")
	assert_eq(_bar_fill_color(), BioUiPalette.CYAN_PRIMARY)

	# New incursion -> Emergency abort (Integrity 0): must stop and clean up
	assert_true(_session.start_incursion())
	_drain_to_critical()
	assert_true(sfx.playing)
	_session.abort_incursion_emergency()
	assert_false(_critical_label().visible, "Emergency abort must hide critical label")
	assert_false(sfx.playing, "Emergency abort must stop alarm audio")
	assert_eq(_bar_fill_color(), BioUiPalette.CYAN_PRIMARY)

	# Tree exit: must stop audio cleanly
	assert_true(_session.start_incursion())
	_drain_to_critical()
	assert_true(sfx.playing)
	remove_child(_hud)
	assert_false(sfx.playing, "_exit_tree must stop alarm audio")
	add_child(_hud)
