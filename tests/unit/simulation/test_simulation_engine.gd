extends GutTest


func test_clock_provider_mock_and_system_callable_injection() -> void:
	var mock_clock: ClockProvider.MockClockProvider = ClockProvider.MockClockProvider.new(
		1700000000
	)
	assert_eq(mock_clock.now_utc(), 1700000000)

	mock_clock.advance_utc(120)
	assert_eq(mock_clock.now_utc(), 1700000120)

	mock_clock.set_utc(-50)
	assert_eq(mock_clock.now_utc(), 0, "Negative UTC timestamp must clamp to 0")

	var sys_clock: ClockProvider.SystemClockProvider = ClockProvider.SystemClockProvider.new(
		func() -> int: return 1796683200
	)
	assert_eq(sys_clock.now_utc(), 1796683200)


func test_fixed_tick_accumulator_fps_equivalence_and_max_delta_cap() -> void:
	var engine_30fps: SimulationEngine = SimulationEngine.new()
	var engine_120fps: SimulationEngine = SimulationEngine.new()

	var ticks_30: int = 0
	for i: int in range(30):
		ticks_30 += engine_30fps.advance_frame(1.0 / 30.0)

	var ticks_120: int = 0
	for i: int in range(120):
		ticks_120 += engine_120fps.advance_frame(1.0 / 120.0)

	assert_eq(ticks_30, 20, "1.0s at 30 FPS must produce 20 fixed ticks of 0.05s")
	assert_eq(ticks_120, 20, "1.0s at 120 FPS must produce identical 20 fixed ticks")

	var spike_engine: SimulationEngine = SimulationEngine.new()
	var spike_ticks: int = spike_engine.advance_frame(5.0)
	assert_eq(spike_ticks, 5, "Frame spike of 5.0s must cap at MAX_FRAME_DELTA=0.25s (5 ticks)")
	assert_eq(spike_engine.advance_frame(-1.0), 0, "Negative frame delta must produce 0 ticks")

	var rem_ticks: int = spike_engine.advance_frame(0.03)
	assert_eq(rem_ticks, 0)
	assert_almost_eq(spike_engine.get_accumulator(), 0.03, 1e-6)
	spike_engine.reset_accumulator()
	assert_eq(spike_engine.get_accumulator(), 0.0)


func test_step_antimatter_and_offline_utc_rollback_clamping() -> void:
	var rem: float = SimulationEngine.step_antimatter(20.0, 10, 20.0)
	assert_almost_eq(rem, 19.5, 1e-6, "10 ticks at 0.05s must deduct 0.5s of Antimatter")
	assert_eq(SimulationEngine.step_antimatter(0.1, 50, 20.0), 0.0, "Antimatter clamps to 0.0")

	assert_eq(
		SimulationEngine.clamp_offline_elapsed(1000, 2500),
		0,
		"Clock rollback (now_utc < last_saved_utc) must clamp elapsed to 0"
	)
	assert_eq(SimulationEngine.clamp_offline_elapsed(2620, 2500), 120)
	assert_eq(
		SimulationEngine.clamp_offline_elapsed(9999999, 1000, 3600),
		3600,
		"Elapsed seconds above max_offline must cap at max_offline"
	)
