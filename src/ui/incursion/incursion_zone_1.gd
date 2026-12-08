extends Node2D

const INITIAL_ANT_POSITIONS: Array[Vector2] = [
	Vector2(280.0, 880.0),
	Vector2(540.0, 910.0),
	Vector2(860.0, 890.0),
	Vector2(1240.0, 920.0),
	Vector2(1580.0, 885.0),
]

const INITIAL_SCRAP_POSITIONS: Array[Vector2] = [
	Vector2(390.0, 950.0),
	Vector2(720.0, 965.0),
	Vector2(1090.0, 945.0),
	Vector2(1420.0, 970.0),
]

const BEAM_BASE_COLOR: Color = Color(0.35, 0.95, 0.65, 0.32)
const RING_BASE_COLOR: Color = Color(0.45, 1.0, 0.72, 0.55)
const BEAM_SFX_SAMPLE_RATE: int = 22050
const BEAM_SFX_DURATION_SEC: float = 0.25
const BEAM_SFX_FREQ_HZ: float = 132.0

@onready var _zone_camera: Camera2D = %ZoneCamera
@onready var _ufo_node: Node2D = %UfoNode
@onready var _tractor_beam: Polygon2D = %TractorBeam
@onready var _beam_ground_ring: Polygon2D = %BeamGroundRing
@onready var _tractor_beam_sfx: AudioStreamPlayer = %TractorBeamSfx
@onready var _integrity_bar: ProgressBar = %IntegrityBar
@onready var _antimatter_label: Label = %AntimatterLabel
@onready var _ground_entities: Node2D = %GroundEntities


func _ready() -> void:
	_tractor_beam.visible = false
	_beam_ground_ring.visible = false
	_tractor_beam_sfx.bus = GameSession.BUS_SFX
	if _tractor_beam_sfx.stream == null:
		_tractor_beam_sfx.stream = _create_beam_loop_stream()
	_integrity_bar.value = 100.0
	_antimatter_label.text = "Antimateria: 20.0 s"
	_sync_from_session()
	_spawn_initial_ground_entities()


func _process(delta: float) -> void:
	var mouse_world_pos: Vector2 = get_global_mouse_position()
	var keyboard_dir: Vector2 = Input.get_vector(
		&"move_left", &"move_right", &"move_up", &"move_down"
	)
	var beam_held: bool = Input.is_action_pressed(&"tractor_beam")
	GameSession.step_incursion_controls(delta, mouse_world_pos, keyboard_dir, beam_held)
	_sync_from_session()


func _sync_from_session() -> void:
	var incursion: IncursionSession = GameSession.get_active_incursion()
	if incursion == null:
		_tractor_beam.visible = false
		_beam_ground_ring.visible = false
		if _tractor_beam_sfx.playing:
			_tractor_beam_sfx.stop()
		return
	var scale_val: float = maxf(incursion.framing_scale, 0.1)
	_zone_camera.zoom = Vector2(scale_val, scale_val)
	if incursion.flight_state != null:
		_ufo_node.position = incursion.flight_state.position
		_ufo_node.rotation = incursion.flight_state.tilt_angle_rad
	else:
		_ufo_node.position = incursion.ufo_spawn_anchor
		_ufo_node.rotation = 0.0
	_integrity_bar.value = incursion.ufo_integrity_percent
	_antimatter_label.text = "Antimateria: %.1f s" % incursion.antimatter_seconds
	_sync_tractor_beam(incursion.beam_state)


func _sync_tractor_beam(beam: TractorBeamState) -> void:
	if beam == null:
		_tractor_beam.visible = false
		_beam_ground_ring.visible = false
		if _tractor_beam_sfx.playing:
			_tractor_beam_sfx.stop()
		return

	var progress: float = clampf(beam.phase_progress, 0.0, 1.0)
	var show_beam: bool = beam.phase != TractorBeamState.BeamPhase.OFF and progress > 0.0
	_tractor_beam.visible = show_beam
	if show_beam:
		var local_origin: Vector2 = beam.hatch_local_offset
		var local_end: Vector2 = _ufo_node.to_local(beam.ground_contact_point)
		var delta_vec: Vector2 = local_end - local_origin
		var dir: Vector2 = (
			delta_vec.normalized() if delta_vec.length_squared() > 0.0 else Vector2.DOWN
		)
		var half_width: float = maxf(beam.effective_width, 0.0) * 0.5
		var perp: Vector2 = Vector2(-dir.y, dir.x) * half_width
		var current_end: Vector2 = local_origin.lerp(local_end, progress)
		_tractor_beam.polygon = PackedVector2Array(
			[
				local_origin - perp,
				local_origin + perp,
				current_end + perp,
				current_end - perp,
			]
		)
		_tractor_beam.color = Color(
			BEAM_BASE_COLOR.r, BEAM_BASE_COLOR.g, BEAM_BASE_COLOR.b, BEAM_BASE_COLOR.a * progress
		)

	var suction_active: bool = beam.is_suction_enabled()
	_beam_ground_ring.visible = suction_active
	if suction_active:
		_beam_ground_ring.position = beam.ground_contact_point
		_beam_ground_ring.scale = Vector2(maxf(beam.effective_width, 0.0), 1.0)
		_beam_ground_ring.color = Color(
			RING_BASE_COLOR.r, RING_BASE_COLOR.g, RING_BASE_COLOR.b, RING_BASE_COLOR.a * progress
		)
		if not _tractor_beam_sfx.playing and _tractor_beam_sfx.stream != null:
			_tractor_beam_sfx.play()
	elif _tractor_beam_sfx.playing:
		_tractor_beam_sfx.stop()


func _create_beam_loop_stream() -> AudioStreamWAV:
	var sample_count: int = int(roundf(float(BEAM_SFX_SAMPLE_RATE) * BEAM_SFX_DURATION_SEC))
	var pcm_data: PackedByteArray = PackedByteArray()
	var resize_err: int = pcm_data.resize(sample_count * 2)
	if resize_err != OK:
		return AudioStreamWAV.new()
	for i: int in range(sample_count):
		var t: float = float(i) / float(BEAM_SFX_SAMPLE_RATE)
		var sample_val: float = sin(TAU * BEAM_SFX_FREQ_HZ * t) * 0.18
		var pcm_i16: int = clampi(int(roundf(sample_val * 32767.0)), -32768, 32767)
		pcm_data[i * 2] = pcm_i16 & 0xFF
		pcm_data[i * 2 + 1] = (pcm_i16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = BEAM_SFX_SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = sample_count
	wav.data = pcm_data
	return wav


func _spawn_initial_ground_entities() -> void:
	for idx: int in range(INITIAL_ANT_POSITIONS.size()):
		var ant: ColorRect = ColorRect.new()
		ant.name = "Ant_%d" % idx
		ant.size = Vector2(18.0, 10.0)
		ant.position = INITIAL_ANT_POSITIONS[idx]
		ant.color = Color(0.28, 0.12, 0.08, 1.0)
		_ground_entities.add_child(ant)

	for idx: int in range(INITIAL_SCRAP_POSITIONS.size()):
		var scrap: ColorRect = ColorRect.new()
		scrap.name = "PebbleNut_%d" % idx
		scrap.size = Vector2(16.0, 14.0)
		scrap.position = INITIAL_SCRAP_POSITIONS[idx]
		scrap.color = Color(0.55, 0.58, 0.62, 1.0)
		_ground_entities.add_child(scrap)
