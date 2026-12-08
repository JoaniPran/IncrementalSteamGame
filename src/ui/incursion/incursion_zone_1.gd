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

@onready var _zone_camera: Camera2D = %ZoneCamera
@onready var _ufo_node: Node2D = %UfoNode
@onready var _tractor_beam: Polygon2D = %TractorBeam
@onready var _integrity_bar: ProgressBar = %IntegrityBar
@onready var _antimatter_label: Label = %AntimatterLabel
@onready var _ground_entities: Node2D = %GroundEntities


func _ready() -> void:
	_tractor_beam.visible = false
	_integrity_bar.value = 100.0
	_antimatter_label.text = "Antimateria: 20.0 s"
	_sync_from_session()
	_spawn_initial_ground_entities()


func _process(_delta: float) -> void:
	_sync_from_session()


func _sync_from_session() -> void:
	var incursion: IncursionSession = GameSession.get_active_incursion()
	if incursion == null:
		return
	var scale_val: float = maxf(incursion.framing_scale, 0.1)
	_zone_camera.zoom = Vector2(scale_val, scale_val)
	_ufo_node.position = incursion.ufo_spawn_anchor
	_integrity_bar.value = incursion.ufo_integrity_percent
	_tractor_beam.visible = incursion.tractor_beam_active
	_antimatter_label.text = "Antimateria: %.1f s" % incursion.antimatter_seconds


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
