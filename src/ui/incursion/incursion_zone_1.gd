# gdlint:disable=max-file-lines
extends Node2D

const BioUiPalette = preload("res://src/ui/shared/bio_ui_palette.gd")
const EntityShadowHelper = preload("res://src/ui/incursion/entity_shadow_helper.gd")

const GROUND_Y: float = 820.0
const GROUND_Z_MIN: float = 560.0
const GROUND_Z_MAX: float = 960.0
const BASE_HOVER_ALTITUDE: float = 220.0
const DEPTH_LANES_Z: Array[float] = [600.0, 680.0, 760.0, 840.0, 920.0]
const Y_SORT_BASE_Z_INDEX: int = 100
const ABDUCTION_HULL_Z_OFFSET: int = 1
const PATROL_HALF_SPAN: float = 160.0
const PLAYFIELD_MIN_X: float = 80.0
const PLAYFIELD_MAX_X: float = 3760.0
const WORLD_MIN_X: float = 0.0
const WORLD_MAX_X: float = 3840.0
const CAMERA_VIEWPORT_HALF_WIDTH: float = 960.0
const CAMERA_FOLLOW_SMOOTHNESS: float = 11.0

const ZONE_1_DEFINITION: ZoneDefinition = preload("res://src/data/zones/zone_1_micro_garden.tres")
const ZONE_2_DEFINITION: ZoneDefinition = preload("res://src/data/zones/zone_2_farm.tres")
const INITIAL_THREAT_X: Array[float] = [920.0, 2180.0, 3260.0]
const ORGANIC_SPAWN_COUNT_PER_SPECIES: int = 4
const INORGANIC_SPAWN_COUNT_PER_SPECIES: int = 2

const ANT_SPECIES: EntitySpeciesDefinition = preload("res://src/data/entities/ant_standard.tres")
const BEETLE_SPECIES: EntitySpeciesDefinition = preload(
	"res://src/data/entities/beetle_garden.tres"
)
const WORM_SPECIES: EntitySpeciesDefinition = preload("res://src/data/entities/worm_garden.tres")
const CAT_SPECIES: EntitySpeciesDefinition = preload("res://src/data/entities/cat_garden.tres")
const CHICKEN_SPECIES: EntitySpeciesDefinition = preload(
	"res://src/data/entities/chicken_farm.tres"
)
const SHEEP_SPECIES: EntitySpeciesDefinition = preload("res://src/data/entities/sheep_farm.tres")
const CAT_PASSIVE_SPECIES: EntitySpeciesDefinition = preload(
	"res://src/data/entities/cat_passive.tres"
)
const FARMER_SPECIES: EntitySpeciesDefinition = preload(
	"res://src/data/entities/farmer_shotgun.tres"
)
const COW_SPECIES: EntitySpeciesDefinition = preload("res://src/data/entities/cow_large.tres")
const BOULDER_SPECIES: EntitySpeciesDefinition = preload(
	"res://src/data/entities/boulder_beast_heavy.tres"
)
const SCRAP_SPECIES: EntitySpeciesDefinition = preload("res://src/data/entities/scrap_pebble.tres")

const UFO_CLOSED_TEXTURE: Texture2D = preload(
	"res://assets/sprites/bio-harvest-2.5D/ufo_closed.png"
)
const UFO_OPEN_TEXTURE: Texture2D = preload("res://assets/sprites/bio-harvest-2.5D/ufo_open.png")
const UFO_BASE_WIDTH_PX: float = 200.0
const ANT_TEXTURE: Texture2D = preload("res://assets/sprites/bio-harvest-2.5D/ant.png")
const ANT_BODY_TEXTURE: Texture2D = preload("res://assets/sprites/bio-harvest-2.5D/ant_body.png")
const ANT_LEG_0_TEXTURE: Texture2D = preload("res://assets/sprites/bio-harvest-2.5D/ant_leg_0.png")
const ANT_LEG_1_TEXTURE: Texture2D = preload("res://assets/sprites/bio-harvest-2.5D/ant_leg_1.png")
const ANT_LEG_2_TEXTURE: Texture2D = preload("res://assets/sprites/bio-harvest-2.5D/ant_leg_2.png")
const ANT_LEG_3_TEXTURE: Texture2D = preload("res://assets/sprites/bio-harvest-2.5D/ant_leg_3.png")
const ANT_RIG_SCALE: float = 0.085
const ANT_WALK_SPEED_MULT: float = 1.9
const ANT_WALK_SWING_RAD: float = 0.48
const ANT_PANIC_SWING_RAD: float = 0.95
const COW_TEXTURE: Texture2D = preload("res://assets/sprites/bio-harvest-2.5D/cow.png")
const COW_BODY_TEXTURE: Texture2D = preload("res://assets/sprites/bio-harvest-2.5D/cow_body.png")
const COW_BODY_PANIC_TEXTURE: Texture2D = preload(
	"res://assets/sprites/bio-harvest-2.5D/cow_body_panic.png"
)
const COW_PANIC_BODY_SCALE: float = 0.83
const COW_LEG_BACK_NEAR_TEXTURE: Texture2D = preload(
	"res://assets/sprites/bio-harvest-2.5D/cow_leg_back_near.png"
)
const COW_LEG_BACK_FAR_TEXTURE: Texture2D = preload(
	"res://assets/sprites/bio-harvest-2.5D/cow_leg_back_far.png"
)
const COW_LEG_FRONT_NEAR_TEXTURE: Texture2D = preload(
	"res://assets/sprites/bio-harvest-2.5D/cow_leg_front_near.png"
)
const COW_LEG_FRONT_FAR_TEXTURE: Texture2D = preload(
	"res://assets/sprites/bio-harvest-2.5D/cow_leg_front_far.png"
)
const COW_RIG_SCALE: float = 0.18
const COW_WALK_SPEED_RAD: float = 8.5
const COW_WALK_SWING_RAD: float = 0.42
const COW_PANIC_SWING_RAD: float = 0.85
const BOULDER_TEXTURE: Texture2D = preload(
	"res://assets/sprites/bio-harvest-2.5D/boulder_beast.png"
)
const SCRAP_TEXTURE: Texture2D = preload("res://assets/sprites/bio-harvest-2.5D/scrap_pebble.png")
const SCRAP_SCREW_TEXTURE: Texture2D = preload(
	"res://assets/sprites/bio-harvest-2.5D/scrap_screw.png"
)
const SCRAP_TARGET_HEIGHT_PX: float = 52.0
const CAT_TEXTURE: Texture2D = preload("res://assets/sprites/bio-harvest-2.5D/cat_placeholder.png")
const CHICKEN_TEXTURE: Texture2D = preload("res://assets/sprites/bio-harvest-2.5D/chicken_farm.png")
const CHICKEN_MIN_BASE_SCALE: float = 0.24
const BEETLE_TEXTURE: Texture2D = preload("res://assets/sprites/bio-harvest-2.5D/beetle_garden.png")
const BEETLE_MIN_BASE_SCALE: float = 0.11
const WORM_TEXTURE: Texture2D = preload("res://assets/sprites/bio-harvest-2.5D/worm_garden.png")
const WORM_MIN_BASE_SCALE: float = 0.10
const CAT_ANIM_FPS: float = 10.0
const CAT_MIN_BASE_SCALE: float = (
	SpriteScaleConfig2D.ANT_BASE_SCALE * SpriteScaleConfig2D.CAT_MIN_BASE_SCALE_FACTOR
)
const CAT_ZONE_REDUCTION_PCT: float = 10.0

const PARALLAX_SUN_SCROLL_FACTOR: float = 0.015
const SUN_BASE_POSITION: Vector2 = Vector2(1560.0, 190.0)
const PARALLAX_FAR_SCROLL_FACTOR: float = 0.85
const PARALLAX_MID_SCROLL_FACTOR: float = 0.70
const PARALLAX_NEAR_SCROLL_FACTOR: float = 0.50
const PARALLAX_TRANSITION_SCROLL_FACTOR: float = 0.0
const PARALLAX_Z_SKY: int = -30
const PARALLAX_Z_FAR: int = -20
const PARALLAX_Z_MID: int = -10
const PARALLAX_Z_NEAR: int = -5
const PARALLAX_Z_GROUND: int = 0
const PARALLAX_CENTER_X: float = 960.0
const TILE_WIDTH: float = 3840.0
const TILE_COPY_COUNT: int = 8
const SHADOW_ALTITUDE_SPAN: float = 700.0
const SHADOW_MIN_SCALE: float = 0.52
const SHADOW_MAX_SCALE: float = 1.15
const SHADOW_MIN_ALPHA: float = 0.42
const SHADOW_MAX_ALPHA: float = 0.90

const INITIAL_ANT_X: Array[float] = [320.0, 920.0, 1680.0, 2480.0, 3260.0]
const INITIAL_CHICKEN_X: Array[float] = [360.0, 1080.0, 1820.0, 2640.0, 3320.0]
const INITIAL_SHEEP_X: Array[float] = [620.0, 1520.0, 2420.0, 3180.0]
const INITIAL_PASSIVE_CAT_X: Array[float] = [880.0, 2240.0]
const INITIAL_COW_X: Array[float] = [740.0, 1980.0, 3040.0]
const INITIAL_BOULDER_X: Array[float] = [1320.0, 2740.0]
const INITIAL_SCRAP_X: Array[float] = [480.0, 1180.0, 2180.0, 3440.0]

const TRACTOR_BEAM_SHADER: Shader = preload(
	"res://src/ui/incursion/shaders/tractor_beam_light.gdshader"
)
const BEAM_GROUND_RING_SHADER: Shader = preload(
	"res://src/ui/incursion/shaders/beam_ground_ring_light.gdshader"
)
const BEAM_BASE_COLOR: Color = Color(0.35, 0.95, 0.65, 1.0)
const RING_BASE_COLOR: Color = Color(0.45, 1.0, 0.72, 1.0)
const BEAM_OVERLOAD_COLOR: Color = Color(1.0, 0.25, 0.18, 1.0)
const RING_OVERLOAD_COLOR: Color = Color(1.0, 0.25, 0.18, 1.0)
const BEAM_ELLIPSE_SEGMENTS: int = 48
const BEAM_FRONT_ARC_SEGMENTS: int = 24
const CONE_EDGE_FADE_END_T_BY_LEVEL: Array[float] = [0.04, 0.10, 0.30, 0.45, 0.60]
const OVERLOAD_SHAKE_AMPLITUDE_PX: float = 4.0
const OVERLOAD_PULSE_SPEED_RAD: float = 16.0
const GORE_RED_COLOR: Color = Color(0.88, 0.12, 0.14, 1.0)
const NON_GORE_GREEN_COLOR: Color = Color("#39FF14")

const BEAM_SFX_SAMPLE_RATE: int = 22050
const BEAM_SFX_DURATION_SEC: float = 0.25
const BEAM_SFX_FREQ_HZ: float = 132.0
const BLENDER_SFX_DURATION_SEC: float = 0.16
const BLENDER_SFX_FREQ_HZ: float = 210.0
const VOCAL_SFX_DURATION_SEC: float = 0.30
const VOCAL_FREQ_INSECT_HZ: float = 640.0
const VOCAL_FREQ_BIRD_HZ: float = 820.0
const VOCAL_FREQ_LIVESTOCK_HZ: float = 175.0
const VOCAL_FREQ_HUMAN_HZ: float = 340.0

const IMPULSE_DURATION_SEC: float = 0.10
const IMPULSE_SCALE_SMALL: float = 1.07
const IMPULSE_SCALE_LARGE: float = 1.15
const LARGE_PREY_SIZE_THRESHOLD: float = 2.0
const POPUP_RISE_PX: float = 48.0
const POPUP_DURATION_SEC: float = 0.65
const RETREAT_OFFSCREEN_Y: float = -320.0
const INVULNERABLE_COLOR: Color = Color(0.62, 0.95, 1.0, 1.0)
const INVULNERABLE_PULSE_SPEED_RAD: float = 9.0


class CowRig:
	var rig: Node2D
	var body: Sprite2D
	var leg_back_near: Sprite2D
	var leg_back_far: Sprite2D
	var leg_front_near: Sprite2D
	var leg_front_far: Sprite2D
	var phase_offset: float = 0.0


class CatVisual:
	var sprite: Sprite2D
	var blend_sprite: Sprite2D
	var scale_config: SpriteScaleConfig2D = SpriteScaleConfig2D.new()
	var phase_offset: float = 0.0
	var last_row: int = -1
	var landing_row: int = CatSpriteSheet.Row.WALK
	var landing_elapsed: float = 0.0
	var landing_active: bool = false


class TiledLayer:
	var layer: Node2D
	var factor: float = 0.0
	var tile_template: Node2D
	var copies: Array[Node2D] = []


var _entity_nodes: Dictionary = {}
var _entity_shadows: Dictionary = {}
var _threat_nodes: Dictionary = {}
var _threat_shadows: Dictionary = {}
var _projectile_nodes: Dictionary = {}
var _active_inorganic_catalog: InorganicZoneCatalog = null
var _dynamic_inorganic_seq: int = 0
var _inorganic_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _cow_rigs: Dictionary[StringName, CowRig] = {}
var _ant_rigs: Dictionary[StringName, CowRig] = {}
var _cat_entity_visuals: Dictionary[StringName, CatVisual] = {}
var _chicken_entity_visuals: Dictionary[StringName, CatVisual] = {}
var _beetle_entity_visuals: Dictionary[StringName, CatVisual] = {}
var _worm_entity_visuals: Dictionary[StringName, CatVisual] = {}
var _cat_threat_visuals: Dictionary[StringName, CatVisual] = {}
var _cow_walk_phase: float = 0.0
var _cat_anim_phase: float = 0.0
var _blender_players: Array[AudioStreamPlayer] = []
var _panic_voice_players: Array[AudioStreamPlayer] = []
var _tension_players: Array[AudioStreamPlayer] = []
var _landing_players: Array[AudioStreamPlayer] = []
var _vocal_streams: Dictionary = {}
var _tension_stream: AudioStreamWAV = null
var _landing_stream: AudioStreamWAV = null
var _blender_cursor: int = 0
var _landing_cursor: int = 0
var _impulse_tween: Tween = null
var _beam_overloaded: bool = false
var _overload_pulse_phase: float = 0.0
var _retreating: bool = false
var _invulnerable: bool = false
var _invulnerable_pulse_phase: float = 0.0
var _camera_follow: CameraHorizontalFollow = null
var _camera_framing_policy: CameraFramingPolicy = null
var _horizontal_tiler: HorizontalTiler = null
var _tiled_layers: Array[TiledLayer] = []
var _parallax_slot_layers: Dictionary = {}
var _mouse_guide_active: bool = false
var _last_screen_mouse_pos: Vector2 = Vector2.ZERO
var _active_framing_scale: float = 1.0
var _active_ufo_visual_scale: float = 1.0
var _active_beam_width_mult: float = 1.0
var _scale_flash_active: bool = false
var _scale_flash_elapsed: float = 0.0
var _scale_evolution_sfx: AudioStreamPlayer = null
var _beam_light_material: ShaderMaterial = null
var _ring_light_material: ShaderMaterial = null
var _beam_unit_white_tex: ImageTexture = null
var _beam_anim_time: float = 0.0
var _custom_backdrop_instance: Node = null

@onready var _zone_camera: Camera2D = %ZoneCamera
@onready var _orbital_sky_layer: Node2D = %OrbitalSkyLayer
@onready var _sun_pivot: Node2D = %SunPivot
@onready var _far_horizon_parallax: Node2D = %FarHorizonParallax
@onready var _midground_parallax: Node2D = %MidgroundParallax
@onready var _foreground_parallax: Node2D = %ForegroundParallax
@onready var _horizon_transition_parallax: Node2D = %HorizonTransitionParallax
@onready var _ground_layer: Node2D = %Ground25DLayer
@onready var _ufo_ground_shadow: Sprite2D = %UfoGroundShadow
@onready var _ufo_node: Node2D = %UfoNode
@onready var _ufo_hull_sprite: Sprite2D = %UfoHullSprite
@onready var _tractor_beam: Polygon2D = %TractorBeam
@onready var _beam_ground_ring: Polygon2D = %BeamGroundRing
@onready var _overload_sparks: CPUParticles2D = %OverloadSparks
@onready var _prey_spawner: PreySpawner = %PreySpawner
@onready var _tractor_beam_sfx: AudioStreamPlayer = %TractorBeamSfx
@onready var _integrity_bar: ProgressBar = %IntegrityBar
@onready var _ground_entities: Node2D = %GroundEntities
@onready var _threat_layer: Node2D = %ThreatLayer
@onready var _projectile_layer: Node2D = %ProjectileLayer
@onready var _cat_hiss_sfx: AudioStreamPlayer = %CatHissSfx
@onready var _farmer_cock_sfx: AudioStreamPlayer = %FarmerCockSfx
@onready var _farmer_shot_sfx: AudioStreamPlayer = %FarmerShotSfx
@onready var _cow_moo_sfx: AudioStreamPlayer = %CowMooSfx
@onready var _floating_popup_layer: Node2D = %FloatingPopupLayer
@onready var _hatch_particles: CPUParticles2D = %HatchParticles
@onready var _audio_pool: Node = %AudioPool


func _ready() -> void:
	_camera_follow = CameraHorizontalFollow.new(
		CAMERA_VIEWPORT_HALF_WIDTH, CAMERA_FOLLOW_SMOOTHNESS, WORLD_MIN_X, WORLD_MAX_X, false
	)
	_camera_framing_policy = (
		CameraFramingPolicy
		. new(
			Vector2(CAMERA_VIEWPORT_HALF_WIDTH * 2.0, 1080.0),
			GROUND_Y,
			WORLD_MIN_X,
			WORLD_MAX_X,
			-1600.0,
			1080.0,
			false,
		)
	)
	_camera_framing_policy.smoothness = CAMERA_FOLLOW_SMOOTHNESS
	_horizontal_tiler = HorizontalTiler.new(TILE_WIDTH)
	_apply_zone_background_textures()
	_setup_tiled_layers()
	_setup_beam_visuals()
	_hide_beam_visuals()
	_tractor_beam_sfx.bus = GameSession.BUS_SFX
	if _tractor_beam_sfx.stream == null:
		_tractor_beam_sfx.stream = _create_beam_loop_stream()
	_scale_evolution_sfx = AudioStreamPlayer.new()
	_scale_evolution_sfx.name = "ScaleEvolutionSfx"
	_scale_evolution_sfx.bus = GameSession.BUS_SFX
	_scale_evolution_sfx.stream = _create_scale_evolution_stream()
	add_child(_scale_evolution_sfx)
	_setup_audio_pool()
	_apply_zone_visual_profile()
	BioUiPalette.apply_progress_bar_style(_integrity_bar, BioUiPalette.BIOMASS_NEON)
	_integrity_bar.value = 100.0
	_configure_belt_scroller_session()
	_connect_session_signals()
	_spawn_initial_ground_entities()
	_sync_from_session()
	if get_viewport() != null:
		get_viewport().gui_release_focus()
		_last_screen_mouse_pos = get_viewport().get_mouse_position()
	_mouse_guide_active = false


func _get_active_zone_definition() -> ZoneDefinition:
	var state: GameState = GameSession.get_game_state()
	var active_zone_id: StringName = (
		state.active_zone if state != null else GameState.ZONE_1_MICRO_GARDEN
	)
	if active_zone_id == ZONE_2_DEFINITION.zone_id:
		return ZONE_2_DEFINITION
	return ZONE_1_DEFINITION


func _apply_zone_background_textures() -> void:
	var zone_def: ZoneDefinition = _get_active_zone_definition()
	if _custom_backdrop_instance != null and is_instance_valid(_custom_backdrop_instance):
		_custom_backdrop_instance.queue_free()
		_custom_backdrop_instance = null

	var has_custom_backdrop: bool = zone_def.backdrop_scene != null
	_orbital_sky_layer.visible = not has_custom_backdrop
	_far_horizon_parallax.visible = not has_custom_backdrop
	_midground_parallax.visible = not has_custom_backdrop
	_ground_layer.visible = not has_custom_backdrop
	_horizon_transition_parallax.visible = (
		not has_custom_backdrop and zone_def.horizon_texture != null
	)
	if _foreground_parallax != null:
		_foreground_parallax.visible = not has_custom_backdrop

	if has_custom_backdrop:
		_custom_backdrop_instance = zone_def.backdrop_scene.instantiate()
		if _custom_backdrop_instance != null:
			add_child(_custom_backdrop_instance)
			move_child(_custom_backdrop_instance, 0)
		return

	var far_sprite: Sprite2D = (
		_far_horizon_parallax.get_node_or_null("FarMountainsSprite") as Sprite2D
	)
	if far_sprite != null and zone_def.far_texture != null:
		far_sprite.texture = zone_def.far_texture
	var mid_sprite: Sprite2D = _midground_parallax.get_node_or_null("MidgroundHills") as Sprite2D
	if mid_sprite != null and zone_def.mid_texture != null:
		mid_sprite.texture = zone_def.mid_texture
	var ground_sprite: Sprite2D = _ground_layer.get_node_or_null("GroundDepthBand") as Sprite2D
	if ground_sprite != null and zone_def.ground_texture != null:
		ground_sprite.texture = zone_def.ground_texture
	var transition_sprite: Sprite2D = (
		_horizon_transition_parallax.get_node_or_null("HorizonTransitionStrip") as Sprite2D
	)
	if transition_sprite != null:
		transition_sprite.texture = zone_def.horizon_texture
	if _foreground_parallax != null:
		var foreground_sprite: Sprite2D = (
			_foreground_parallax.get_node_or_null("ForegroundStrip") as Sprite2D
		)
		if foreground_sprite != null:
			foreground_sprite.texture = null
			foreground_sprite.visible = false


func _apply_zone_visual_profile() -> void:
	var zone_def: ZoneDefinition = _get_active_zone_definition()
	_orbital_sky_layer.modulate = zone_def.sky_modulate
	_far_horizon_parallax.modulate = zone_def.far_modulate
	_midground_parallax.modulate = zone_def.mid_modulate
	if _foreground_parallax != null:
		_foreground_parallax.modulate = zone_def.horizon_modulate
	_ground_layer.modulate = zone_def.ground_modulate
	_horizon_transition_parallax.modulate = zone_def.horizon_modulate
	_zone_camera.zoom = Vector2(0.85, 0.85) if zone_def.framing_scale > 1.0 else Vector2.ONE


func _configure_belt_scroller_session() -> void:
	var incursion: IncursionSession = GameSession.get_active_incursion()
	if incursion == null:
		return
	var state: GameState = GameSession.get_game_state()
	var scale_level: int = clampi(state.scale_level if state != null else 1, 1, 4)
	var alt_offset: float = (
		incursion.flight_state.current_altitude_offset_y if incursion.flight_state != null else 0.0
	)
	var hover_alt: float = BASE_HOVER_ALTITUDE - alt_offset
	incursion.belt_scroller_hover_altitude = hover_alt
	incursion.ground_z_min = GROUND_Z_MIN
	incursion.ground_z_max = GROUND_Z_MAX
	incursion.airspace_bounds = SafeAirspaceBounds.new(
		PLAYFIELD_MIN_X,
		PLAYFIELD_MAX_X,
		GROUND_Z_MIN - hover_alt,
		GROUND_Z_MAX - hover_alt,
		GROUND_Z_MAX,
		false
	)
	if incursion.flight_state != null:
		incursion.flight_state.position = Vector2(960.0, 760.0 - hover_alt)
	_zone_camera.position = Vector2(960.0, 540.0)


func _exit_tree() -> void:
	_disconnect_session_signals()


func _process(delta: float) -> void:
	_update_invulnerability_visual(delta)
	if _retreating:
		# Input is ignored during retreat, but the frame must still reach the domain so
		# in-transit prey keeps transitioning ABDUCTING -> FREE_FALL.
		GameSession.step_incursion_controls(delta, _ufo_node.position, Vector2.ZERO, false)
		_sync_from_session()
		return
	var incursion: IncursionSession = GameSession.get_active_incursion()
	var hover_alt: float = (
		incursion.belt_scroller_hover_altitude
		if incursion != null and incursion.belt_scroller_hover_altitude > 0.0
		else 0.0
	)
	var keyboard_dir: Vector2 = Input.get_vector(
		&"move_left", &"move_right", &"move_up", &"move_down"
	)
	var screen_mouse: Vector2 = (
		get_viewport().get_mouse_position() if get_viewport() != null else _last_screen_mouse_pos
	)
	if keyboard_dir.length_squared() > 0.0:
		_mouse_guide_active = false
		_last_screen_mouse_pos = screen_mouse
	elif (
		screen_mouse.distance_to(_last_screen_mouse_pos) > UfoFlightState.MOUSE_RETAKE_THRESHOLD_PX
	):
		_mouse_guide_active = true
		_last_screen_mouse_pos = screen_mouse
	var ufo_pos: Vector2 = _ufo_node.position
	if incursion != null and incursion.flight_state != null:
		ufo_pos = incursion.flight_state.position
		if not _mouse_guide_active:
			incursion.flight_state.keyboard_entry_mouse_pos = ufo_pos
	var projected_mouse: Vector2 = (
		_camera_framing_policy.screen_to_world(
			screen_mouse, _zone_camera.position, _active_framing_scale
		)
		if _camera_framing_policy != null
		else get_global_mouse_position()
	)
	var mouse_world_pos: Vector2 = (
		projected_mouse - Vector2(0.0, hover_alt) if _mouse_guide_active else ufo_pos
	)
	GameSession.step_incursion_controls(
		delta, mouse_world_pos, keyboard_dir, Input.is_action_pressed(&"tractor_beam")
	)
	if _beam_overloaded:
		_overload_pulse_phase += delta * OVERLOAD_PULSE_SPEED_RAD
	else:
		_overload_pulse_phase = 0.0
	if incursion == null or not incursion.is_paused:
		_cow_walk_phase = fmod(_cow_walk_phase + (delta * COW_WALK_SPEED_RAD), TAU * 100.0)
		_cat_anim_phase = fmod(_cat_anim_phase + (delta * CAT_ANIM_FPS), 1000000.0)
		_update_scale_flash(delta)
	_update_camera_follow(delta)
	if _prey_spawner != null and incursion != null:
		var player_dir_x: float = (
			incursion.flight_state.velocity.x if incursion.flight_state != null else 0.0
		)
		var cam_rect: Vector2 = _get_camera_visible_x_and_half_width()
		@warning_ignore("return_value_discarded")
		_prey_spawner.step(incursion, cam_rect.x, cam_rect.y, player_dir_x, delta)
	_sync_from_session(delta)
	_update_tiled_layers()


func _update_camera_follow(delta: float) -> void:
	var incursion: IncursionSession = GameSession.get_active_incursion()
	if incursion == null or incursion.is_paused:
		return
	var target_x: float = (
		incursion.beam_state.ground_contact_point.x
		if incursion.beam_state != null
		else _ufo_node.position.x
	)
	if _camera_framing_policy != null:
		var framing: CameraFramingPolicy.FramingResult = _camera_framing_policy.compute_framing(
			target_x, _zone_camera.position.x, _active_framing_scale, delta
		)
		_zone_camera.position = framing.camera_position
		_zone_camera.zoom = framing.zoom
		if incursion.belt_scroller_hover_altitude > 0.0:
			var hover_alt: float = incursion.belt_scroller_hover_altitude
			incursion.airspace_bounds = SafeAirspaceBounds.new(
				PLAYFIELD_MIN_X,
				PLAYFIELD_MAX_X,
				GROUND_Z_MIN - hover_alt,
				GROUND_Z_MAX - hover_alt,
				GROUND_Z_MAX,
				false
			)
		else:
			var ufo_scale: float = (
				incursion.scale_transition.current_factors.ufo_visual_scale
				if (
					incursion.scale_transition != null
					and incursion.scale_transition.current_factors != null
				)
				else 1.0
			)
			incursion.airspace_bounds = (
				SafeAirspaceBounds
				. from_viewport(
					_camera_framing_policy.viewport_size,
					_active_framing_scale,
					GROUND_Z_MAX,
					SafeAirspaceBounds.DEFAULT_HORIZONTAL_MARGIN,
					SafeAirspaceBounds.DEFAULT_TOP_MARGIN,
					SafeAirspaceBounds.DEFAULT_MIN_ALTITUDE_ABOVE_GROUND,
					false,
					ufo_scale,
					_zone_camera.position.x,
				)
			)
		return
	var zoom_x: float = maxf(_zone_camera.zoom.x, 0.1)
	_camera_follow.viewport_half_width = CAMERA_VIEWPORT_HALF_WIDTH / zoom_x
	var result: CameraHorizontalFollow.StepResult = _camera_follow.step(
		target_x, _zone_camera.position.x, delta
	)
	_zone_camera.position.x = result.camera_x


func _trigger_scale_evolution_feedback() -> void:
	_scale_flash_active = true
	_scale_flash_elapsed = 0.0
	if _scale_evolution_sfx != null and _scale_evolution_sfx.stream != null:
		if _scale_evolution_sfx.playing:
			_scale_evolution_sfx.stop()
		_scale_evolution_sfx.play()


func _update_scale_flash(delta: float) -> void:
	if not _scale_flash_active or _ufo_hull_sprite == null:
		return
	const PEAK_SEC: float = 0.15
	const TOTAL_SEC: float = 0.60
	const FLASH_COLOR: Color = Color(1.8, 2.0, 2.2, 1.0)
	_scale_flash_elapsed += maxf(delta, 0.0)
	if _scale_flash_elapsed <= PEAK_SEC:
		var t_in: float = clampf(_scale_flash_elapsed / PEAK_SEC, 0.0, 1.0)
		_ufo_hull_sprite.modulate = Color.WHITE.lerp(FLASH_COLOR, t_in)
	elif _scale_flash_elapsed < TOTAL_SEC:
		var t_out: float = clampf(
			(_scale_flash_elapsed - PEAK_SEC) / (TOTAL_SEC - PEAK_SEC), 0.0, 1.0
		)
		_ufo_hull_sprite.modulate = FLASH_COLOR.lerp(Color.WHITE, t_out)
	else:
		_scale_flash_active = false
		_ufo_hull_sprite.modulate = Color.WHITE


func _on_scale_evolution_started(_from_scale: int, to_scale: int) -> void:
	_trigger_scale_evolution_feedback()
	if to_scale == 2 and _prey_spawner != null:
		var incursion: IncursionSession = GameSession.get_active_incursion()
		if incursion != null:
			var cam_rect: Vector2 = _get_camera_visible_x_and_half_width()
			@warning_ignore("return_value_discarded")
			_prey_spawner.ensure_scale_transition_cat(incursion, cam_rect.x, cam_rect.y)


func _get_camera_visible_x_and_half_width() -> Vector2:
	var cam_x: float = (
		_zone_camera.get_screen_center_position().x if _zone_camera != null else 960.0
	)
	var zoom_x: float = maxf(_zone_camera.zoom.x, 0.1) if _zone_camera != null else 1.0
	var vp_width: float = (
		get_viewport_rect().size.x if get_viewport() != null else CAMERA_VIEWPORT_HALF_WIDTH * 2.0
	)
	if vp_width <= 1.0:
		vp_width = CAMERA_VIEWPORT_HALF_WIDTH * 2.0
	return Vector2(cam_x, (vp_width * 0.5) / zoom_x)


func _on_scale_evolution_reanchored(_from_scale: int, _to_scale: int) -> void:
	_trigger_scale_evolution_feedback()


func _on_scale_evolution_progressed(
	_progress: float, visual_scale: float, beam_width_mult: float, framing_scale: float
) -> void:
	if visual_scale > 0.0:
		_active_ufo_visual_scale = visual_scale
	if beam_width_mult > 0.0:
		_active_beam_width_mult = beam_width_mult
	if _tractor_beam != null:
		_tractor_beam.scale = Vector2.ONE
	if framing_scale > 0.0:
		_active_framing_scale = framing_scale
		_zone_camera.zoom = Vector2.ONE * (1.0 / framing_scale)


func _on_scale_evolution_completed(_new_scale: int) -> void:
	_scale_flash_active = false
	if _ufo_hull_sprite != null:
		_ufo_hull_sprite.modulate = Color.WHITE


func _connect_session_signals() -> void:
	if not GameSession.entity_abducted_feedback.is_connected(_on_entity_abducted_feedback):
		var err_fb: Error = GameSession.entity_abducted_feedback.connect(
			_on_entity_abducted_feedback
		)
		assert(err_fb == OK)
	if not GameSession.blender_sfx_triggered.is_connected(_on_blender_sfx_triggered):
		var err_sfx: Error = GameSession.blender_sfx_triggered.connect(_on_blender_sfx_triggered)
		assert(err_sfx == OK)
	if not GameSession.abduction_vocal_started.is_connected(_on_abduction_vocal_started):
		var err_vs: Error = GameSession.abduction_vocal_started.connect(_on_abduction_vocal_started)
		assert(err_vs == OK)
	if not GameSession.abduction_vocal_stopped.is_connected(_on_abduction_vocal_stopped):
		var err_vp: Error = GameSession.abduction_vocal_stopped.connect(_on_abduction_vocal_stopped)
		assert(err_vp == OK)
	if not GameSession.incursion_pause_changed.is_connected(_on_incursion_pause_changed):
		var err_ps: Error = GameSession.incursion_pause_changed.connect(_on_incursion_pause_changed)
		assert(err_ps == OK)
	if not GameSession.tractor_beam_overload_changed.is_connected(
		_on_tractor_beam_overload_changed
	):
		var err_ov: Error = GameSession.tractor_beam_overload_changed.connect(
			_on_tractor_beam_overload_changed
		)
		assert(err_ov == OK)
	if not GameSession.incursion_retreat_started.is_connected(_on_incursion_retreat_started):
		var err_ret: Error = GameSession.incursion_retreat_started.connect(
			_on_incursion_retreat_started
		)
		assert(err_ret == OK)
	if not GameSession.scale_evolution_started.is_connected(_on_scale_evolution_started):
		var err_ss: Error = GameSession.scale_evolution_started.connect(_on_scale_evolution_started)
		assert(err_ss == OK)
	if not GameSession.scale_evolution_reanchored.is_connected(_on_scale_evolution_reanchored):
		var err_sr: Error = GameSession.scale_evolution_reanchored.connect(
			_on_scale_evolution_reanchored
		)
		assert(err_sr == OK)
	if not GameSession.scale_evolution_progressed.is_connected(_on_scale_evolution_progressed):
		var err_sp: Error = GameSession.scale_evolution_progressed.connect(
			_on_scale_evolution_progressed
		)
		assert(err_sp == OK)
	if not GameSession.scale_evolution_completed.is_connected(_on_scale_evolution_completed):
		var err_sc: Error = GameSession.scale_evolution_completed.connect(
			_on_scale_evolution_completed
		)
		assert(err_sc == OK)
	if not GameSession.incursion_invulnerability_changed.is_connected(
		_on_incursion_invulnerability_changed
	):
		var err_inv: Error = GameSession.incursion_invulnerability_changed.connect(
			_on_incursion_invulnerability_changed
		)
		assert(err_inv == OK)
	if not GameSession.threat_telegraph_started.is_connected(_on_threat_telegraph_started):
		var err_tt: Error = GameSession.threat_telegraph_started.connect(
			_on_threat_telegraph_started
		)
		assert(err_tt == OK)
	if not GameSession.threat_attack_launched.is_connected(_on_threat_attack_launched):
		var err_ta: Error = GameSession.threat_attack_launched.connect(_on_threat_attack_launched)
		assert(err_ta == OK)
	if not GameSession.threat_reclassified_passive.is_connected(_on_threat_reclassified_passive):
		var err_tr: Error = GameSession.threat_reclassified_passive.connect(
			_on_threat_reclassified_passive
		)
		assert(err_tr == OK)
	if not GameSession.incursion_ended.is_connected(_on_incursion_ended):
		var err_ie: Error = GameSession.incursion_ended.connect(_on_incursion_ended)
		assert(err_ie == OK)
	if not GameSession.parallax_hierarchy_changed.is_connected(_on_parallax_hierarchy_changed):
		var err_ph: Error = GameSession.parallax_hierarchy_changed.connect(
			_on_parallax_hierarchy_changed
		)
		assert(err_ph == OK)


func _disconnect_session_signals() -> void:
	if GameSession.entity_abducted_feedback.is_connected(_on_entity_abducted_feedback):
		GameSession.entity_abducted_feedback.disconnect(_on_entity_abducted_feedback)
	if GameSession.blender_sfx_triggered.is_connected(_on_blender_sfx_triggered):
		GameSession.blender_sfx_triggered.disconnect(_on_blender_sfx_triggered)
	if GameSession.abduction_vocal_started.is_connected(_on_abduction_vocal_started):
		GameSession.abduction_vocal_started.disconnect(_on_abduction_vocal_started)
	if GameSession.abduction_vocal_stopped.is_connected(_on_abduction_vocal_stopped):
		GameSession.abduction_vocal_stopped.disconnect(_on_abduction_vocal_stopped)
	if GameSession.incursion_pause_changed.is_connected(_on_incursion_pause_changed):
		GameSession.incursion_pause_changed.disconnect(_on_incursion_pause_changed)
	if GameSession.tractor_beam_overload_changed.is_connected(_on_tractor_beam_overload_changed):
		GameSession.tractor_beam_overload_changed.disconnect(_on_tractor_beam_overload_changed)
	if GameSession.incursion_retreat_started.is_connected(_on_incursion_retreat_started):
		GameSession.incursion_retreat_started.disconnect(_on_incursion_retreat_started)
	if GameSession.scale_evolution_started.is_connected(_on_scale_evolution_started):
		GameSession.scale_evolution_started.disconnect(_on_scale_evolution_started)
	if GameSession.scale_evolution_reanchored.is_connected(_on_scale_evolution_reanchored):
		GameSession.scale_evolution_reanchored.disconnect(_on_scale_evolution_reanchored)
	if GameSession.scale_evolution_progressed.is_connected(_on_scale_evolution_progressed):
		GameSession.scale_evolution_progressed.disconnect(_on_scale_evolution_progressed)
	if GameSession.scale_evolution_completed.is_connected(_on_scale_evolution_completed):
		GameSession.scale_evolution_completed.disconnect(_on_scale_evolution_completed)
	if GameSession.incursion_invulnerability_changed.is_connected(
		_on_incursion_invulnerability_changed
	):
		GameSession.incursion_invulnerability_changed.disconnect(
			_on_incursion_invulnerability_changed
		)
	if GameSession.threat_telegraph_started.is_connected(_on_threat_telegraph_started):
		GameSession.threat_telegraph_started.disconnect(_on_threat_telegraph_started)
	if GameSession.threat_attack_launched.is_connected(_on_threat_attack_launched):
		GameSession.threat_attack_launched.disconnect(_on_threat_attack_launched)
	if GameSession.threat_reclassified_passive.is_connected(_on_threat_reclassified_passive):
		GameSession.threat_reclassified_passive.disconnect(_on_threat_reclassified_passive)
	if GameSession.incursion_ended.is_connected(_on_incursion_ended):
		GameSession.incursion_ended.disconnect(_on_incursion_ended)
	if GameSession.parallax_hierarchy_changed.is_connected(_on_parallax_hierarchy_changed):
		GameSession.parallax_hierarchy_changed.disconnect(_on_parallax_hierarchy_changed)


func _on_tractor_beam_overload_changed(is_overloaded: bool) -> void:
	_beam_overloaded = is_overloaded
	if _overload_sparks != null:
		_overload_sparks.position = _beam_ground_ring.position
		_overload_sparks.emitting = is_overloaded


func _on_incursion_retreat_started(_reason: int) -> void:
	_retreating = true
	_beam_overloaded = false
	_hide_beam_visuals()
	if _tractor_beam_sfx.playing:
		_tractor_beam_sfx.stop()
	for player: AudioStreamPlayer in _panic_voice_players:
		if player.playing:
			player.stop()
	if _impulse_tween != null and _impulse_tween.is_valid():
		_impulse_tween.kill()
		_impulse_tween = null
	_ufo_node.scale = Vector2.ONE


func _on_incursion_invulnerability_changed(is_invulnerable: bool) -> void:
	_invulnerable = is_invulnerable
	_invulnerable_pulse_phase = 0.0
	if not _invulnerable:
		_ufo_node.modulate = Color.WHITE


func _update_invulnerability_visual(delta: float) -> void:
	if not _invulnerable:
		return
	_invulnerable_pulse_phase = fmod(
		_invulnerable_pulse_phase + (delta * INVULNERABLE_PULSE_SPEED_RAD), TAU
	)
	var pulse: float = 0.55 + (0.45 * (0.5 + (0.5 * sin(_invulnerable_pulse_phase))))
	_ufo_node.modulate = Color(
		INVULNERABLE_COLOR.r, INVULNERABLE_COLOR.g, INVULNERABLE_COLOR.b, pulse
	)


func _setup_audio_pool() -> void:
	_blender_players.clear()
	_panic_voice_players.clear()
	_tension_players.clear()
	_landing_players.clear()
	_tension_stream = _create_vocal_stream(110.0)
	_landing_stream = _create_blender_burst_stream()
	if _cat_hiss_sfx != null and _cat_hiss_sfx.stream == null:
		_cat_hiss_sfx.stream = _create_vocal_stream(980.0, false)
	if _farmer_cock_sfx != null and _farmer_cock_sfx.stream == null:
		_farmer_cock_sfx.stream = _create_vocal_stream(420.0, false)
	if _farmer_shot_sfx != null and _farmer_shot_sfx.stream == null:
		_farmer_shot_sfx.stream = _create_blender_burst_stream()
	if _cow_moo_sfx != null and _cow_moo_sfx.stream == null:
		_cow_moo_sfx.stream = _create_vocal_stream(125.0, false)
	_vocal_streams = {
		int(EntitySpeciesConfig.SpeciesCategory.INSECT_RODENT):
		_create_vocal_stream(VOCAL_FREQ_INSECT_HZ),
		int(EntitySpeciesConfig.SpeciesCategory.BIRD): _create_vocal_stream(VOCAL_FREQ_BIRD_HZ),
		int(EntitySpeciesConfig.SpeciesCategory.LIVESTOCK):
		_create_vocal_stream(VOCAL_FREQ_LIVESTOCK_HZ),
		int(EntitySpeciesConfig.SpeciesCategory.HUMAN): _create_vocal_stream(VOCAL_FREQ_HUMAN_HZ),
	}
	var blender_stream: AudioStreamWAV = _create_blender_burst_stream()
	for child: Node in _audio_pool.get_children():
		if child is AudioStreamPlayer:
			var player: AudioStreamPlayer = child as AudioStreamPlayer
			player.bus = GameSession.BUS_SFX
			if player.name.begins_with("BlenderSfx"):
				if player.stream == null:
					player.stream = blender_stream
				_blender_players.append(player)
			elif player.name.begins_with("PanicVoice"):
				_panic_voice_players.append(player)
	for i: int in range(3):
		var tension_player: AudioStreamPlayer = AudioStreamPlayer.new()
		tension_player.name = "MagneticTension%d" % i
		tension_player.bus = GameSession.BUS_SFX
		tension_player.volume_db = -8.0
		_audio_pool.add_child(tension_player)
		_tension_players.append(tension_player)

		var landing_player: AudioStreamPlayer = AudioStreamPlayer.new()
		landing_player.name = "MetallicLanding%d" % i
		landing_player.bus = GameSession.BUS_SFX
		landing_player.volume_db = -6.0
		landing_player.pitch_scale = 0.72
		_audio_pool.add_child(landing_player)
		_landing_players.append(landing_player)


func _sync_from_session(delta: float = 0.0) -> void:
	var incursion: IncursionSession = GameSession.get_active_incursion()
	if incursion == null:
		_hide_beam_visuals()
		if _tractor_beam_sfx.playing:
			_tractor_beam_sfx.stop()
		return
	var scale_val: float = maxf(incursion.framing_scale, 0.1)
	if incursion.scale_transition != null:
		var factors: ScaleEvolutionTransition.ScaleFactors = (
			incursion.scale_transition.get_current_factors()
		)
		if factors != null:
			scale_val = maxf(factors.framing_scale, 0.1)
			_active_ufo_visual_scale = maxf(factors.ufo_visual_scale, 0.1)
			_active_beam_width_mult = maxf(factors.beam_width_mult, 0.1)
	_active_framing_scale = scale_val
	_zone_camera.zoom = Vector2.ONE * (1.0 / scale_val)
	if incursion.beam_state != null:
		var min_sky_y: float = (
			incursion.airspace_bounds.min_y if incursion.airspace_bounds != null else 80.0
		)
		var upgrade_width_mult: float = MothershipUpgradeEffects.beam_width_factor(
			incursion.beam_width_level
		)
		var vp_width: float = get_viewport_rect().size.x
		var visible_width: float = (
			vp_width / maxf(_zone_camera.zoom.x, 0.1)
			if (_zone_camera != null and vp_width > 0.0)
			else TractorBeamState.BASE_VIEWPORT_WIDTH_PX * _active_framing_scale
		)
		incursion.beam_state.apply_scale_factors(
			_active_ufo_visual_scale,
			_active_beam_width_mult,
			_active_framing_scale,
			upgrade_width_mult,
			TractorBeamState.DEFAULT_TOP_WIDTH,
			min_sky_y,
			GROUND_Z_MAX,
			visible_width,
			maxf(GROUND_Z_MAX - GROUND_Z_MIN, 0.0)
		)
	if incursion.flight_state != null:
		var flight_position: Vector2 = incursion.flight_state.position
		if incursion.is_retreating or _retreating:
			var target: Vector2 = Vector2(flight_position.x, RETREAT_OFFSCREEN_Y)
			_ufo_node.position = flight_position.lerp(
				target, clampf(incursion.retreat_progress, 0.0, 1.0)
			)
		else:
			_ufo_node.position = flight_position
		_ufo_node.rotation = incursion.flight_state.tilt_angle_rad
	else:
		_ufo_node.position = incursion.ufo_spawn_anchor
		_ufo_node.rotation = 0.0
	_integrity_bar.value = incursion.ufo_integrity_percent
	_sync_ufo_scale_sprite(incursion)
	_sync_hatch_particles(incursion.beam_state)
	_sync_ufo_shadow_and_parallax(incursion)
	_sync_tractor_beam(incursion.beam_state, delta, incursion.is_paused, incursion.beam_width_level)
	_consume_pending_inorganic_spawns(incursion)
	_sync_ground_entities(delta)
	_sync_threats(incursion, delta)


func _sync_ufo_scale_sprite(incursion: IncursionSession) -> void:
	var scale_mult: float = maxf(_active_ufo_visual_scale, 0.1)
	var hatch_open: bool = (
		incursion != null
		and incursion.beam_state != null
		and incursion.beam_state.is_suction_enabled()
	)
	var target_tex: Texture2D = UFO_OPEN_TEXTURE if hatch_open else UFO_CLOSED_TEXTURE
	if _ufo_hull_sprite.texture != target_tex:
		_ufo_hull_sprite.texture = target_tex
	var tex_w: float = target_tex.get_size().x if target_tex != null else UFO_BASE_WIDTH_PX
	if tex_w > 0.0:
		var s: float = (UFO_BASE_WIDTH_PX * scale_mult) / tex_w
		_ufo_hull_sprite.scale = Vector2(s, s)
	if _ufo_node != null:
		_ufo_node.scale = Vector2.ONE


func _sync_hatch_particles(beam: TractorBeamState) -> void:
	if _hatch_particles == null:
		return
	if beam == null:
		_hatch_particles.position = TractorBeamState.DEFAULT_HATCH_LOCAL_OFFSET
		return
	_hatch_particles.position = beam.hatch_local_offset


func _sync_ufo_shadow_and_parallax(incursion: IncursionSession) -> void:
	if incursion.is_paused:
		return
	var ufo_pos: Vector2 = _ufo_node.position
	var scale_mult: float = maxf(_active_ufo_visual_scale, 0.1)
	var ground_point: Vector2 = (
		incursion.beam_state.ground_contact_point
		if incursion.beam_state != null
		else Vector2(ufo_pos.x, GROUND_Y)
	)
	var altitude_norm: float = clampf((ground_point.y - ufo_pos.y) / SHADOW_ALTITUDE_SPAN, 0.0, 1.0)
	var shadow_scale: float = lerpf(SHADOW_MAX_SCALE, SHADOW_MIN_SCALE, altitude_norm) * scale_mult
	var shadow_alpha: float = lerpf(SHADOW_MAX_ALPHA, SHADOW_MIN_ALPHA, altitude_norm)
	_ufo_ground_shadow.position = ground_point
	_ufo_ground_shadow.scale = Vector2(shadow_scale, shadow_scale)
	_ufo_ground_shadow.modulate = Color(1.0, 1.0, 1.0, shadow_alpha)

	var shadow_z: int = Y_SORT_BASE_Z_INDEX + int(ground_point.y)
	_ufo_ground_shadow.z_index = shadow_z - 1
	_beam_ground_ring.z_index = shadow_z
	_tractor_beam.z_index = shadow_z + 1
	if _ufo_node != null:
		_ufo_node.z_index = shadow_z + 2


func _setup_tiled_layers() -> void:
	_tiled_layers.clear()
	_parallax_slot_layers.clear()
	_orbital_sky_layer.z_index = PARALLAX_Z_SKY
	_far_horizon_parallax.z_index = PARALLAX_Z_FAR
	_midground_parallax.z_index = PARALLAX_Z_MID
	if _foreground_parallax != null:
		_foreground_parallax.z_index = PARALLAX_Z_NEAR
	_ground_layer.z_index = PARALLAX_Z_GROUND
	_horizon_transition_parallax.z_index = 10
	var far_tiled: TiledLayer = _register_tiled_layer(
		_far_horizon_parallax, PARALLAX_FAR_SCROLL_FACTOR
	)
	var mid_tiled: TiledLayer = _register_tiled_layer(
		_midground_parallax, PARALLAX_MID_SCROLL_FACTOR
	)
	_parallax_slot_layers[0] = far_tiled
	_parallax_slot_layers[1] = mid_tiled
	if _foreground_parallax != null:
		var near_tiled: TiledLayer = _register_tiled_layer(
			_foreground_parallax, PARALLAX_NEAR_SCROLL_FACTOR
		)
		_parallax_slot_layers[2] = near_tiled
	var ground_tiled: TiledLayer = _register_tiled_layer(_ground_layer, 0.0)
	var transition_tiled: TiledLayer = _register_tiled_layer(
		_horizon_transition_parallax, PARALLAX_TRANSITION_SCROLL_FACTOR
	)
	if ground_tiled == null or transition_tiled == null:
		return
	var initial_layers: Array[ParallaxHierarchy.DepthLayerSnapshot] = (
		GameSession.get_active_parallax_layers()
	)
	if initial_layers.is_empty():
		var zone_def: ZoneDefinition = _get_active_zone_definition()
		if zone_def != null and zone_def.parallax_profile != null:
			var fallback_hierarchy: ParallaxHierarchy = ParallaxHierarchy.new()
			initial_layers = fallback_hierarchy.active_layers(
				maxi(zone_def.required_scale, 1), zone_def.parallax_profile
			)
	if not initial_layers.is_empty():
		_apply_parallax_hierarchy(initial_layers)


func _register_tiled_layer(layer: Node2D, factor: float) -> TiledLayer:
	var tiled: TiledLayer = TiledLayer.new()
	tiled.layer = layer
	tiled.factor = factor
	tiled.tile_template = Node2D.new()
	tiled.tile_template.name = "TileTemplate"
	for child: Node in layer.get_children():
		child.reparent(tiled.tile_template, false)
	layer.add_child(tiled.tile_template)
	tiled.copies.append(tiled.tile_template)
	for i: int in range(1, TILE_COPY_COUNT):
		var copy: Node2D = tiled.tile_template.duplicate() as Node2D
		copy.name = "TileCopy%d" % i
		layer.add_child(copy)
		tiled.copies.append(copy)
	_tiled_layers.append(tiled)
	return tiled


func _on_parallax_hierarchy_changed(
	_active_scale: int, layers: Array[ParallaxHierarchy.DepthLayerSnapshot]
) -> void:
	_apply_parallax_hierarchy(layers)


func _apply_parallax_hierarchy(layers: Array[ParallaxHierarchy.DepthLayerSnapshot]) -> void:
	_orbital_sky_layer.z_index = PARALLAX_Z_SKY
	_ground_layer.z_index = PARALLAX_Z_GROUND
	var slot_z_indices: Array[int] = [PARALLAX_Z_FAR, PARALLAX_Z_MID, PARALLAX_Z_NEAR]
	var assigned_slots: Dictionary = {}
	for snapshot: ParallaxHierarchy.DepthLayerSnapshot in layers:
		if snapshot == null or snapshot.retired:
			continue
		var slot_idx: int = snapshot.slot_index
		if not _parallax_slot_layers.has(slot_idx):
			continue
		var tiled_var: Variant = _parallax_slot_layers[slot_idx]
		if not (tiled_var is TiledLayer):
			continue
		var tiled: TiledLayer = tiled_var
		tiled.factor = clampf(1.0 - snapshot.factor, 0.0, 1.0)
		if tiled.layer != null:
			tiled.layer.visible = true
			if slot_idx >= 0 and slot_idx < slot_z_indices.size():
				tiled.layer.z_index = slot_z_indices[slot_idx]
		assigned_slots[slot_idx] = true
	for slot_idx_var: Variant in _parallax_slot_layers.keys():
		if not (slot_idx_var is int):
			continue
		var slot_idx: int = slot_idx_var
		if assigned_slots.has(slot_idx):
			continue
		var tiled_var: Variant = _parallax_slot_layers[slot_idx]
		if tiled_var is TiledLayer:
			var tiled: TiledLayer = tiled_var
			if tiled.layer != null and slot_idx >= 0 and slot_idx < slot_z_indices.size():
				tiled.layer.z_index = slot_z_indices[slot_idx]


func _update_tiled_layers() -> void:
	if _retreating:
		return
	var incursion: IncursionSession = GameSession.get_active_incursion()
	if incursion != null and (incursion.is_paused or incursion.is_retreating):
		return
	var camera_x: float = _zone_camera.position.x
	if _sun_pivot != null:
		_sun_pivot.position = Vector2(
			SUN_BASE_POSITION.x - ((camera_x - PARALLAX_CENTER_X) * PARALLAX_SUN_SCROLL_FACTOR),
			SUN_BASE_POSITION.y
		)
	var viewport_width: float = CAMERA_VIEWPORT_HALF_WIDTH * 2.0
	for tiled: TiledLayer in _tiled_layers:
		var positions: Array[float] = _horizontal_tiler.tile_positions_for_framing(
			tiled.factor, camera_x, PARALLAX_CENTER_X, viewport_width, _active_framing_scale
		)
		for i: int in range(positions.size()):
			if i >= tiled.copies.size():
				var extra: Node2D = tiled.tile_template.duplicate() as Node2D
				extra.name = "TileCopy%d" % tiled.copies.size()
				tiled.layer.add_child(extra)
				tiled.copies.append(extra)
			tiled.copies[i].position.x = positions[i]
			tiled.copies[i].visible = true
		for i: int in range(positions.size(), tiled.copies.size()):
			tiled.copies[i].visible = false


func _setup_beam_visuals() -> void:
	var white_img: Image = Image.create(1, 1, false, Image.FORMAT_RGBA8)
	white_img.set_pixel(0, 0, Color.WHITE)
	_beam_unit_white_tex = ImageTexture.create_from_image(white_img)

	_beam_light_material = ShaderMaterial.new()
	_beam_light_material.shader = TRACTOR_BEAM_SHADER
	_beam_light_material.set_shader_parameter(&"intensity", 0.0)
	_beam_light_material.set_shader_parameter(&"beam_anim_time", 0.0)
	_beam_light_material.set_shader_parameter(
		&"cone_edge_fade_end_t", CONE_EDGE_FADE_END_T_BY_LEVEL[0]
	)
	_tractor_beam.texture = _beam_unit_white_tex
	_tractor_beam.material = _beam_light_material
	_tractor_beam.color = Color.WHITE

	_ring_light_material = ShaderMaterial.new()
	_ring_light_material.shader = BEAM_GROUND_RING_SHADER
	_ring_light_material.set_shader_parameter(&"intensity", 0.0)
	_ring_light_material.set_shader_parameter(&"beam_anim_time", 0.0)
	var ellipse_pts: PackedVector2Array = _build_unit_ellipse_polygon(BEAM_ELLIPSE_SEGMENTS)
	var ellipse_uvs: PackedVector2Array = PackedVector2Array()
	if ellipse_uvs.resize(ellipse_pts.size()) == OK:
		for i: int in range(ellipse_pts.size()):
			ellipse_uvs[i] = ellipse_pts[i] + Vector2(0.5, 0.5)
	_beam_ground_ring.polygon = ellipse_pts
	_beam_ground_ring.uv = ellipse_uvs
	_beam_ground_ring.texture = _beam_unit_white_tex
	_beam_ground_ring.material = _ring_light_material
	_beam_ground_ring.color = Color.WHITE


func _hide_beam_visuals() -> void:
	_tractor_beam.visible = false
	_beam_ground_ring.visible = false
	if _beam_light_material != null:
		_beam_light_material.set_shader_parameter(&"intensity", 0.0)
	if _ring_light_material != null:
		_ring_light_material.set_shader_parameter(&"intensity", 0.0)


static func _build_unit_ellipse_polygon(segments: int) -> PackedVector2Array:
	var count: int = maxi(segments, 16)
	var pts: PackedVector2Array = PackedVector2Array()
	var resize_err: int = pts.resize(count)
	if resize_err != OK:
		return PackedVector2Array()
	for i: int in range(count):
		var angle: float = TAU * float(i) / float(count)
		pts[i] = Vector2(cos(angle) * 0.5, sin(angle) * 0.5)
	return pts


static func _cone_edge_fade_end_t(beam_width_level: int) -> float:
	var idx: int = clampi(beam_width_level, 0, CONE_EDGE_FADE_END_T_BY_LEVEL.size() - 1)
	return CONE_EDGE_FADE_END_T_BY_LEVEL[idx]


func _sync_tractor_beam(
	beam: TractorBeamState, delta: float = 0.0, is_paused: bool = false, beam_width_level: int = 0
) -> void:
	if beam == null:
		_hide_beam_visuals()
		if _tractor_beam_sfx.playing:
			_tractor_beam_sfx.stop()
		return

	var progress: float = clampf(beam.phase_progress, 0.0, 1.0)
	var show_beam: bool = beam.phase != TractorBeamState.BeamPhase.OFF and progress > 0.0
	var suction_active: bool = beam.is_suction_enabled()
	var is_ov: bool = beam.is_overloaded or _beam_overloaded
	var ring_w: float = maxf(beam.effective_width, 0.0)
	var ring_h: float = minf(
		maxf(beam.effective_depth, 0.0), maxf(GROUND_Z_MAX - GROUND_Z_MIN, 0.0)
	)
	var half_h: float = ring_h * 0.5
	var ring_pos: Vector2 = beam.beam_axis_ground_intersect
	ring_pos.y = clampf(ring_pos.y, GROUND_Z_MIN + half_h, GROUND_Z_MAX - half_h)

	if suction_active and not is_paused and delta > 0.0:
		_beam_anim_time += delta

	_tractor_beam.visible = show_beam
	if show_beam:
		var pulse: float = 0.78 + (0.22 * sin(_overload_pulse_phase)) if is_ov else 1.0
		var beam_col: Color = _beam_surface_color(beam, is_ov, BEAM_OVERLOAD_COLOR, BEAM_BASE_COLOR)
		var base_verts: PackedVector2Array = beam.get_beam_trapezoid_vertices()
		if base_verts.size() == 4:
			var top_left: Vector2 = base_verts[0]
			var top_right: Vector2 = base_verts[1]
			var top_center: Vector2 = (top_left + top_right) * 0.5
			var bot_center: Vector2 = top_center.lerp(ring_pos, progress)
			var bot_rx: float = (base_verts[2] - base_verts[3]).length() * 0.5
			var bot_ry: float = half_h * progress

			var arc_count: int = BEAM_FRONT_ARC_SEGMENTS + 1
			var curved_pts: PackedVector2Array = PackedVector2Array()
			var curved_uvs: PackedVector2Array = PackedVector2Array()
			var pts_err: int = curved_pts.resize(2 + arc_count)
			var uvs_err: int = curved_uvs.resize(2 + arc_count)
			if pts_err == OK and uvs_err == OK:
				curved_pts[0] = top_left
				curved_uvs[0] = Vector2(0.0, 1.0)
				curved_pts[1] = top_right
				curved_uvs[1] = Vector2(1.0, 1.0)
				for seg_i: int in range(arc_count):
					var angle: float = PI * float(seg_i) / float(BEAM_FRONT_ARC_SEGMENTS)
					var arc_pt: Vector2 = (
						bot_center + Vector2(cos(angle) * bot_rx, sin(angle) * bot_ry)
					)
					curved_pts[2 + seg_i] = arc_pt
					curved_uvs[2 + seg_i] = Vector2(0.5 + (0.5 * cos(angle)), 0.0)
			_tractor_beam.polygon = curved_pts
			_tractor_beam.uv = curved_uvs
			_tractor_beam.vertex_colors = PackedColorArray()
			_tractor_beam.color = Color.WHITE
		else:
			_tractor_beam.polygon = base_verts
			_tractor_beam.uv = PackedVector2Array()

		if _beam_light_material != null:
			_beam_light_material.set_shader_parameter(&"beam_color", beam_col)
			_beam_light_material.set_shader_parameter(&"intensity", progress * pulse)
			_beam_light_material.set_shader_parameter(&"beam_anim_time", _beam_anim_time)
			_beam_light_material.set_shader_parameter(
				&"cone_edge_fade_end_t", _cone_edge_fade_end_t(beam_width_level)
			)
	elif _beam_light_material != null:
		_beam_light_material.set_shader_parameter(&"intensity", 0.0)

	_beam_ground_ring.visible = suction_active
	if suction_active:
		var ring_pulse: float = 0.78 + (0.22 * sin(_overload_pulse_phase)) if is_ov else 1.0
		var ring_col: Color = _beam_surface_color(beam, is_ov, RING_OVERLOAD_COLOR, RING_BASE_COLOR)
		_beam_ground_ring.position = ring_pos
		_beam_ground_ring.scale = Vector2(ring_w, ring_h)
		_beam_ground_ring.color = Color.WHITE
		if _ring_light_material != null:
			_ring_light_material.set_shader_parameter(&"ring_color", ring_col)
			_ring_light_material.set_shader_parameter(&"intensity", progress * ring_pulse)
			_ring_light_material.set_shader_parameter(&"beam_anim_time", _beam_anim_time)
		if not _tractor_beam_sfx.playing and _tractor_beam_sfx.stream != null:
			_tractor_beam_sfx.play()
	else:
		if _ring_light_material != null:
			_ring_light_material.set_shader_parameter(&"intensity", 0.0)
		if _tractor_beam_sfx.playing:
			_tractor_beam_sfx.stop()


func _beam_surface_color(
	beam: TractorBeamState, is_ov: bool, overload_col: Color, rest_col: Color
) -> Color:
	if is_ov:
		return overload_col
	if beam.has_active_prey:
		var efficiency: float = (
			beam.heaviest_weight_efficiency if beam.heaviest_abducting_weight_ratio > 0.0 else 1.0
		)
		var gradient: Color = TractorBeamState.suction_color(efficiency)
		return Color(gradient.r, gradient.g, gradient.b, rest_col.a)
	return rest_col


func _sync_ground_entities(delta: float = 0.0) -> void:
	var entities: Array[TerrainEntityState] = GameSession.get_incursion_entities()
	var active_ids: Dictionary = {}
	for entity: TerrainEntityState in entities:
		if entity == null:
			continue
		active_ids[entity.entity_id] = true
		var visual: Node2D = _get_or_create_entity_visual(entity)
		EntityShadowHelper.sync_shadow(
			_entity_shadows, _ground_entities, entity, Y_SORT_BASE_Z_INDEX
		)
		visual.visible = entity.is_active
		if entity.is_active:
			var shake_x: float = (
				sin(entity.overload_shake_phase) * OVERLOAD_SHAKE_AMPLITUDE_PX
				if entity.is_overloaded
				else 0.0
			)
			visual.position = entity.position + Vector2(shake_x, 0.0)
			visual.rotation = entity.visual_rotation_rad
			var emergence_scale: Vector2 = entity.visual_scale
			if (
				entity.config != null
				and entity.config.emerges_from_terrain
				and entity.cycle_state == TerrainEntityState.CycleState.GROUND_PATROL
			):
				var emerge: float = 0.55 + (0.45 * absf(sin(entity.position.x * 0.025)))
				emergence_scale = Vector2(entity.visual_scale.x, entity.visual_scale.y * emerge)
			visual.scale = emergence_scale
			visual.z_index = _entity_z_index(entity)
			_animate_cow_rig(entity)
			_animate_ant_rig(entity)
			_animate_cat_entity(entity, delta)
			_animate_chicken_entity(entity)
			_animate_beetle_entity(entity)
			_animate_worm_entity(entity)
	for existing_id: Variant in _entity_nodes.keys():
		if not active_ids.has(existing_id) and existing_id is StringName:
			var id_sn: StringName = existing_id
			_release_entity_visual(id_sn)


func _entity_z_index(entity: TerrainEntityState) -> int:
	if entity == null:
		return Y_SORT_BASE_Z_INDEX
	var lane_z: int = Y_SORT_BASE_Z_INDEX + int(entity.ground_y)
	if _ufo_node != null:
		if entity.cycle_state == TerrainEntityState.CycleState.ABDUCTING:
			return _ufo_node.z_index - ABDUCTION_HULL_Z_OFFSET
		if (
			entity.cycle_state == TerrainEntityState.CycleState.FREE_FALL
			and entity.position.y < entity.ground_y - 1.0
		):
			return mini(lane_z, _ufo_node.z_index - ABDUCTION_HULL_Z_OFFSET)
	return lane_z


func _release_entity_visual(entity_id: StringName) -> void:
	if _entity_nodes.has(entity_id):
		var node_val: Variant = _entity_nodes[entity_id]
		if node_val is Node and is_instance_valid(node_val):
			var node_ref: Node = node_val
			node_ref.queue_free()
		var erased_node: bool = _entity_nodes.erase(entity_id)
		if not erased_node:
			return
	if _entity_shadows.has(entity_id):
		var shadow_val: Variant = _entity_shadows[entity_id]
		if shadow_val is Node and is_instance_valid(shadow_val):
			var shadow_ref: Node = shadow_val
			shadow_ref.queue_free()
		var erased_shadow: bool = _entity_shadows.erase(entity_id)
		if not erased_shadow:
			return
	var erased_cow: bool = _cow_rigs.erase(entity_id)
	var erased_ant: bool = _ant_rigs.erase(entity_id)
	var erased_cat: bool = _cat_entity_visuals.erase(entity_id)
	var erased_chicken: bool = _chicken_entity_visuals.erase(entity_id)
	var erased_beetle: bool = _beetle_entity_visuals.erase(entity_id)
	var erased_worm: bool = _worm_entity_visuals.erase(entity_id)
	if (
		erased_cow
		and erased_ant
		and erased_cat
		and erased_chicken
		and erased_beetle
		and erased_worm
	):
		pass


func _sync_threats(incursion: IncursionSession, delta: float = 0.0) -> void:
	if incursion == null or incursion.threat_controller == null or _threat_layer == null:
		return
	if incursion.is_finished or incursion.is_retreating or _retreating:
		_sync_projectiles(incursion)
		for existing_id: Variant in _threat_nodes.keys():
			var node_val: Variant = _threat_nodes[existing_id]
			if node_val is Node2D and is_instance_valid(node_val):
				var node_2d: Node2D = node_val
				node_2d.scale = Vector2.ONE
				node_2d.modulate = Color.WHITE
		return
	var active_ids: Dictionary = {}
	for threat: ThreatState in incursion.threat_controller.threats:
		if threat == null:
			continue
		active_ids[threat.threat_id] = true
		var node: Node2D = _get_or_create_threat_visual(threat)
		node.visible = true
		node.position = threat.position
		node.z_index = Y_SORT_BASE_Z_INDEX + int(threat.ground_y)
		node.scale = CatSpriteSheet.threat_scale(threat.threat_kind, threat.phase)
		node.modulate = CatSpriteSheet.threat_modulate(threat.threat_kind, threat.phase)
		if threat.threat_kind == EntitySpeciesConfig.ThreatKind.LEAPER:
			EntityShadowHelper.sync_threat_shadow(
				_threat_shadows, _threat_layer, threat, Y_SORT_BASE_Z_INDEX
			)
			var facing: float = threat.patrol_direction
			if threat.phase == ThreatState.Phase.ATTACKING:
				facing = 1.0 if threat.velocity.x >= 0.0 else -1.0
			_update_cat_sprite(
				_cat_threat_visuals,
				threat.threat_id,
				CatSpriteSheet.row_for_threat(threat.phase),
				facing,
				1.0,
				delta
			)
	var stale_ids: Array[Variant] = []
	for existing_id: Variant in _threat_nodes.keys():
		if not active_ids.has(existing_id):
			stale_ids.append(existing_id)
	for stale_id: Variant in stale_ids:
		var stale: Variant = _threat_nodes[stale_id]
		if stale is Node and is_instance_valid(stale):
			var stale_node: Node = stale
			stale_node.queue_free()
		@warning_ignore("return_value_discarded")
		_threat_nodes.erase(stale_id)
		if _threat_shadows.has(stale_id):
			var stale_shadow: Variant = _threat_shadows[stale_id]
			if stale_shadow is Node and is_instance_valid(stale_shadow):
				var stale_shadow_node: Node = stale_shadow
				stale_shadow_node.queue_free()
			@warning_ignore("return_value_discarded")
			_threat_shadows.erase(stale_id)
		@warning_ignore("return_value_discarded")
		_cat_threat_visuals.erase(stale_id)
	_sync_projectiles(incursion)


func _sync_projectiles(incursion: IncursionSession) -> void:
	if incursion == null or incursion.threat_controller == null or _projectile_layer == null:
		return
	var active_ids: Dictionary = {}
	for proj: ProjectileState in incursion.threat_controller.projectiles:
		if proj == null or not proj.is_active:
			continue
		active_ids[proj.projectile_id] = true
		var node: Node2D = _get_or_create_projectile_visual(proj)
		node.visible = true
		node.position = proj.position
	for existing_id: Variant in _projectile_nodes.keys():
		if not active_ids.has(existing_id):
			var stale: Variant = _projectile_nodes[existing_id]
			if stale is Node2D:
				var stale_node: Node2D = stale
				stale_node.visible = false


func _get_or_create_projectile_visual(proj: ProjectileState) -> Node2D:
	var existing: Variant = _projectile_nodes.get(proj.projectile_id)
	if existing is Node2D:
		var existing_node: Node2D = existing
		return existing_node
	var pellet: Polygon2D = Polygon2D.new()
	pellet.name = "Pellet_%s" % String(proj.projectile_id)
	pellet.polygon = PackedVector2Array(
		[Vector2(-5.0, 0.0), Vector2(0.0, -9.0), Vector2(5.0, 0.0), Vector2(0.0, 9.0)]
	)
	pellet.color = Color(1.0, 0.78, 0.2, 1.0)
	pellet.z_index = Y_SORT_BASE_Z_INDEX + 1100
	_projectile_layer.add_child(pellet)
	_projectile_nodes[proj.projectile_id] = pellet
	return pellet


func _get_or_create_threat_visual(threat: ThreatState) -> Node2D:
	var existing: Variant = _threat_nodes.get(threat.threat_id)
	if existing is Node2D:
		var existing_node: Node2D = existing
		return existing_node
	var container: Node2D = Node2D.new()
	container.name = "Threat_%s" % String(threat.threat_id)
	var size: Vector2 = (
		threat.species_config.visual_size if threat.species_config != null else Vector2(44.0, 32.0)
	)
	var body_color: Color = (
		threat.species_config.display_color
		if threat.species_config != null
		else Color(0.88, 0.56, 0.26, 1.0)
	)
	if threat.threat_kind == EntitySpeciesConfig.ThreatKind.RANGED_BURST:
		_build_farmer_visual(container, size, body_color)
	else:
		_build_cat_visual(container, threat.threat_id, size, _cat_threat_visuals)
	_threat_layer.add_child(container)
	_threat_nodes[threat.threat_id] = container
	return container


func _build_cat_visual(
	holder: Node2D,
	id: StringName,
	size: Vector2,
	registry: Dictionary[StringName, CatVisual],
) -> void:
	var tex_size: Vector2 = CAT_TEXTURE.get_size()
	var frame_size: Vector2 = Vector2(
		tex_size.x / float(CatSpriteSheet.COLS), tex_size.y / float(CatSpriteSheet.ROWS)
	)
	var target_height: float = maxf(size.y, 1.0)
	var uniform_scale: float = target_height / frame_size.y if frame_size.y > 0.0 else 1.0
	uniform_scale = maxf(uniform_scale, CAT_MIN_BASE_SCALE)
	var scale_config: SpriteScaleConfig2D = SpriteScaleConfig2D.new(
		Vector2(uniform_scale, uniform_scale), CAT_ZONE_REDUCTION_PCT
	)
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "CatSprite"
	sprite.texture = CAT_TEXTURE
	sprite.region_enabled = true
	sprite.region_rect = CatSpriteSheet.frame_rect(tex_size, CatSpriteSheet.Row.WALK, 0)
	sprite.centered = false
	sprite.offset = CatSpriteSheet.sprite_offset(tex_size)
	sprite.scale = scale_config.compose_scale(1)
	holder.add_child(sprite)
	var blend_sprite: Sprite2D = Sprite2D.new()
	blend_sprite.name = "CatLandingBlend"
	blend_sprite.texture = CAT_TEXTURE
	blend_sprite.region_enabled = true
	blend_sprite.region_rect = sprite.region_rect
	blend_sprite.centered = false
	blend_sprite.offset = sprite.offset
	blend_sprite.scale = sprite.scale
	blend_sprite.visible = false
	holder.add_child(blend_sprite)
	var cat_visual: CatVisual = CatVisual.new()
	cat_visual.sprite = sprite
	cat_visual.blend_sprite = blend_sprite
	cat_visual.scale_config = scale_config
	cat_visual.phase_offset = float(registry.size()) * 0.7
	registry[id] = cat_visual


func _build_chicken_visual(
	holder: Node2D,
	id: StringName,
	size: Vector2,
	registry: Dictionary[StringName, CatVisual],
) -> void:
	var tex_size: Vector2 = CHICKEN_TEXTURE.get_size()
	var frame_size: Vector2 = Vector2(
		tex_size.x / float(ChickenSpriteSheet.COLS), tex_size.y / float(ChickenSpriteSheet.ROWS)
	)
	var target_height: float = maxf(size.y, 1.0)
	var uniform_scale: float = target_height / frame_size.y if frame_size.y > 0.0 else 1.0
	uniform_scale = maxf(uniform_scale, CHICKEN_MIN_BASE_SCALE)
	var scale_config: SpriteScaleConfig2D = SpriteScaleConfig2D.new(
		Vector2(uniform_scale, uniform_scale), CAT_ZONE_REDUCTION_PCT
	)
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "ChickenSprite"
	sprite.texture = CHICKEN_TEXTURE
	sprite.region_enabled = true
	sprite.region_rect = ChickenSpriteSheet.frame_rect(tex_size, ChickenSpriteSheet.Row.WALK, 0)
	sprite.centered = false
	sprite.offset = ChickenSpriteSheet.sprite_offset(tex_size)
	sprite.scale = scale_config.compose_scale(1)
	holder.add_child(sprite)
	var chicken_visual: CatVisual = CatVisual.new()
	chicken_visual.sprite = sprite
	chicken_visual.scale_config = scale_config
	chicken_visual.phase_offset = float(registry.size()) * 0.7
	registry[id] = chicken_visual


func _build_beetle_visual(
	holder: Node2D,
	id: StringName,
	size: Vector2,
	registry: Dictionary[StringName, CatVisual],
) -> void:
	var tex_size: Vector2 = BEETLE_TEXTURE.get_size()
	var frame_size: Vector2 = Vector2(
		tex_size.x / float(BeetleSpriteSheet.COLS), tex_size.y / float(BeetleSpriteSheet.ROWS)
	)
	var target_height: float = maxf(size.y, 1.0)
	var uniform_scale: float = target_height / frame_size.y if frame_size.y > 0.0 else 1.0
	uniform_scale = maxf(uniform_scale, BEETLE_MIN_BASE_SCALE)
	var scale_config: SpriteScaleConfig2D = SpriteScaleConfig2D.new(
		Vector2(uniform_scale, uniform_scale), CAT_ZONE_REDUCTION_PCT
	)
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "BeetleSprite"
	sprite.texture = BEETLE_TEXTURE
	sprite.region_enabled = true
	sprite.region_rect = BeetleSpriteSheet.frame_rect(tex_size, 0)
	sprite.centered = false
	sprite.offset = BeetleSpriteSheet.sprite_offset(tex_size)
	sprite.scale = scale_config.compose_scale(1)
	holder.add_child(sprite)
	var beetle_visual: CatVisual = CatVisual.new()
	beetle_visual.sprite = sprite
	beetle_visual.scale_config = scale_config
	beetle_visual.phase_offset = float(registry.size()) * 0.7
	registry[id] = beetle_visual


func _build_worm_visual(
	holder: Node2D,
	id: StringName,
	size: Vector2,
	registry: Dictionary[StringName, CatVisual],
) -> void:
	var tex_size: Vector2 = WORM_TEXTURE.get_size()
	var frame_size: Vector2 = Vector2(
		tex_size.x / float(WormSpriteSheet.COLS), tex_size.y / float(WormSpriteSheet.ROWS)
	)
	var target_height: float = maxf(size.y, 1.0)
	var uniform_scale: float = target_height / frame_size.y if frame_size.y > 0.0 else 1.0
	uniform_scale = maxf(uniform_scale, WORM_MIN_BASE_SCALE)
	var scale_config: SpriteScaleConfig2D = SpriteScaleConfig2D.new(
		Vector2(uniform_scale, uniform_scale), CAT_ZONE_REDUCTION_PCT
	)
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "WormSprite"
	sprite.texture = WORM_TEXTURE
	sprite.region_enabled = true
	sprite.region_rect = WormSpriteSheet.frame_rect(tex_size, 0)
	sprite.centered = false
	sprite.offset = WormSpriteSheet.sprite_offset(tex_size)
	sprite.scale = scale_config.compose_scale(1)
	holder.add_child(sprite)
	var worm_visual: CatVisual = CatVisual.new()
	worm_visual.sprite = sprite
	worm_visual.scale_config = scale_config
	worm_visual.phase_offset = float(registry.size()) * 0.7
	registry[id] = worm_visual


func _build_farmer_visual(holder: Node2D, size: Vector2, body_color: Color) -> void:
	var hw: float = size.x * 0.5
	var hh: float = size.y * 0.5
	var body: Polygon2D = Polygon2D.new()
	body.polygon = PackedVector2Array(
		[Vector2(-hw, 0.0), Vector2(-hw, -size.y), Vector2(hw, -size.y), Vector2(hw, 0.0)]
	)
	body.color = body_color
	holder.add_child(body)
	var hat: Polygon2D = Polygon2D.new()
	hat.polygon = PackedVector2Array(
		[
			Vector2(-hw * 1.2, -size.y),
			Vector2(hw * 1.2, -size.y),
			Vector2(hw * 0.7, -size.y - 12.0),
			Vector2(-hw * 0.7, -size.y - 12.0),
		]
	)
	hat.color = Color(0.68, 0.48, 0.22, 1.0)
	holder.add_child(hat)
	var barrel: Polygon2D = Polygon2D.new()
	barrel.polygon = PackedVector2Array(
		[
			Vector2(hw * 0.3, -hh),
			Vector2(hw * 1.4, -size.y - 10.0),
			Vector2(hw * 1.4 + 5.0, -size.y - 6.0),
			Vector2(hw * 0.3 + 5.0, -hh + 4.0),
		]
	)
	barrel.color = Color(0.22, 0.24, 0.28, 1.0)
	holder.add_child(barrel)


func _on_threat_telegraph_started(
	_threat_id: StringName, threat_kind: int, _position: Vector2
) -> void:
	if (
		CatSpriteSheet.is_cat_jump_audio_kind(threat_kind)
		and _cat_hiss_sfx != null
		and _cat_hiss_sfx.stream != null
	):
		_cat_hiss_sfx.pitch_scale = CatSpriteSheet.CAT_JUMP_AUDIO_PITCH
		_cat_hiss_sfx.play()
	elif (
		threat_kind == EntitySpeciesConfig.ThreatKind.RANGED_BURST
		and _farmer_cock_sfx != null
		and _farmer_cock_sfx.stream != null
	):
		_farmer_cock_sfx.pitch_scale = 1.0
		_farmer_cock_sfx.play()


func _on_threat_attack_launched(
	_threat_id: StringName, threat_kind: int, _position: Vector2
) -> void:
	if (
		threat_kind == EntitySpeciesConfig.ThreatKind.RANGED_BURST
		and _farmer_shot_sfx != null
		and _farmer_shot_sfx.stream != null
	):
		_farmer_shot_sfx.pitch_scale = 0.95
		_farmer_shot_sfx.play()


func _on_threat_reclassified_passive(_threat_id: StringName, _species_id: StringName) -> void:
	_sync_ground_entities()
	_sync_threats(GameSession.get_active_incursion())


func _get_or_create_entity_visual(entity: TerrainEntityState) -> Node2D:
	var existing: Variant = _entity_nodes.get(entity.entity_id)
	if existing is Node2D:
		return existing
	var holder: Node2D = Node2D.new()
	holder.name = String(entity.entity_id)
	var sp_id: StringName = entity.config.species_id if entity.config != null else &""
	var visual_size: Vector2 = (
		entity.config.visual_size if entity.config != null else Vector2(18.0, 12.0)
	)
	var disp_color: Color = (
		entity.config.display_color if entity.config != null else Color(0.88, 0.56, 0.26, 1.0)
	)
	if sp_id == &"cow_large" or String(entity.entity_id).begins_with("cow"):
		_build_cow_rig(holder, entity.entity_id)
	elif sp_id == &"ant_standard" or String(entity.entity_id).begins_with("ant"):
		_build_ant_rig(holder, entity.entity_id)
	elif sp_id == &"cat_garden" or sp_id == &"cat_passive":
		_build_cat_visual(holder, entity.entity_id, visual_size, _cat_entity_visuals)
	elif sp_id == &"chicken_farm":
		_build_chicken_visual(holder, entity.entity_id, visual_size, _chicken_entity_visuals)
	elif sp_id == &"beetle_garden":
		_build_beetle_visual(holder, entity.entity_id, visual_size, _beetle_entity_visuals)
	elif sp_id == &"worm_garden":
		_build_worm_visual(holder, entity.entity_id, visual_size, _worm_entity_visuals)
	elif sp_id == &"farmer_shotgun":
		_build_farmer_visual(holder, visual_size, disp_color)
	else:
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = _get_entity_texture(entity)
		var tex_size: Vector2 = sprite.texture.get_size() if sprite.texture != null else visual_size
		if String(entity.entity_id).begins_with("scrap") and tex_size.y > 0.0:
			var uniform_scale: float = SCRAP_TARGET_HEIGHT_PX / tex_size.y
			sprite.scale = Vector2(uniform_scale, uniform_scale)
			sprite.position = Vector2(0.0, -SCRAP_TARGET_HEIGHT_PX * 0.5)
			if sprite.texture == SCRAP_SCREW_TEXTURE:
				sprite.rotation_degrees = 65.0
		else:
			if tex_size.x > 0.0 and tex_size.y > 0.0:
				sprite.scale = Vector2(visual_size.x / tex_size.x, visual_size.y / tex_size.y)
			sprite.position = Vector2(0.0, -visual_size.y * 0.5)
		holder.add_child(sprite)
	_ground_entities.add_child(holder)
	_entity_nodes[entity.entity_id] = holder
	if entity.is_inorganic():
		holder.modulate.a = 0.0
		var fade_tween: Tween = holder.create_tween()
		@warning_ignore("return_value_discarded")
		fade_tween.tween_property(holder, "modulate:a", 1.0, 0.25)
	return holder


func _build_cow_rig(holder: Node2D, entity_id: StringName) -> void:
	var rig: Node2D = Node2D.new()
	rig.name = "CowRig"
	rig.scale = Vector2(COW_RIG_SCALE, COW_RIG_SCALE)

	var leg_back_far: Sprite2D = Sprite2D.new()
	leg_back_far.texture = COW_LEG_BACK_FAR_TEXTURE
	leg_back_far.z_index = -2
	leg_back_far.offset = Vector2(0.0, 105.0)
	leg_back_far.position = Vector2(-135.0, -240.0)
	rig.add_child(leg_back_far)

	var leg_front_far: Sprite2D = Sprite2D.new()
	leg_front_far.texture = COW_LEG_FRONT_FAR_TEXTURE
	leg_front_far.z_index = -2
	leg_front_far.offset = Vector2(0.0, 115.0)
	leg_front_far.position = Vector2(105.0, -245.0)
	rig.add_child(leg_front_far)

	var body: Sprite2D = Sprite2D.new()
	body.texture = COW_BODY_TEXTURE
	body.z_index = 0
	body.position = Vector2(10.0, -355.0)
	rig.add_child(body)

	var leg_back_near: Sprite2D = Sprite2D.new()
	leg_back_near.texture = COW_LEG_BACK_NEAR_TEXTURE
	leg_back_near.z_index = 1
	leg_back_near.offset = Vector2(0.0, 115.0)
	leg_back_near.position = Vector2(-155.0, -245.0)
	rig.add_child(leg_back_near)

	var leg_front_near: Sprite2D = Sprite2D.new()
	leg_front_near.texture = COW_LEG_FRONT_NEAR_TEXTURE
	leg_front_near.z_index = 1
	leg_front_near.offset = Vector2(0.0, 110.0)
	leg_front_near.position = Vector2(85.0, -240.0)
	rig.add_child(leg_front_near)

	holder.add_child(rig)
	var cow_rig: CowRig = CowRig.new()
	cow_rig.rig = rig
	cow_rig.body = body
	cow_rig.leg_back_near = leg_back_near
	cow_rig.leg_back_far = leg_back_far
	cow_rig.leg_front_near = leg_front_near
	cow_rig.leg_front_far = leg_front_far
	cow_rig.phase_offset = float(_cow_rigs.size()) * 1.7
	_cow_rigs[entity_id] = cow_rig


func _animate_cow_rig(entity: TerrainEntityState) -> void:
	if not _cow_rigs.has(entity.entity_id):
		return
	var cow_rig: CowRig = _cow_rigs[entity.entity_id]
	var facing: float = -1.0 if entity.patrol_dir < 0.0 else 1.0
	cow_rig.rig.scale = Vector2(COW_RIG_SCALE * facing, COW_RIG_SCALE)

	var is_abducting: bool = entity.cycle_state == TerrainEntityState.CycleState.ABDUCTING
	var is_in_beam: bool = is_abducting or entity.is_overloaded
	var target_body_tex: Texture2D = COW_BODY_PANIC_TEXTURE if is_in_beam else COW_BODY_TEXTURE
	if cow_rig.body.texture != target_body_tex:
		cow_rig.body.texture = target_body_tex
		cow_rig.body.scale = (
			Vector2(COW_PANIC_BODY_SCALE, COW_PANIC_BODY_SCALE) if is_in_beam else Vector2.ONE
		)
	var phase: float = (_cow_walk_phase * (2.6 if is_abducting else 1.0)) + cow_rig.phase_offset
	var amp: float = COW_PANIC_SWING_RAD if is_abducting else COW_WALK_SWING_RAD
	var swing: float = sin(phase) * amp

	cow_rig.leg_back_near.rotation = swing
	cow_rig.leg_front_far.rotation = swing
	cow_rig.leg_back_far.rotation = -swing
	cow_rig.leg_front_near.rotation = -swing
	cow_rig.body.position.y = -355.0 - (absf(sin(phase)) * (16.0 if is_abducting else 10.0))


func _build_ant_rig(holder: Node2D, entity_id: StringName) -> void:
	var rig: Node2D = Node2D.new()
	rig.name = "AntRig"
	rig.scale = Vector2(ANT_RIG_SCALE, ANT_RIG_SCALE)

	var leg_back_far: Sprite2D = Sprite2D.new()
	leg_back_far.texture = ANT_LEG_1_TEXTURE
	leg_back_far.z_index = -2
	leg_back_far.offset = Vector2(0.0, 58.0)
	leg_back_far.position = Vector2(-70.0, -125.0)
	rig.add_child(leg_back_far)

	var leg_front_far: Sprite2D = Sprite2D.new()
	leg_front_far.texture = ANT_LEG_3_TEXTURE
	leg_front_far.z_index = -2
	leg_front_far.offset = Vector2(0.0, 55.0)
	leg_front_far.position = Vector2(75.0, -125.0)
	rig.add_child(leg_front_far)

	var body: Sprite2D = Sprite2D.new()
	body.texture = ANT_BODY_TEXTURE
	body.z_index = 0
	body.position = Vector2(0.0, -210.0)
	rig.add_child(body)

	var leg_back_near: Sprite2D = Sprite2D.new()
	leg_back_near.texture = ANT_LEG_0_TEXTURE
	leg_back_near.z_index = 1
	leg_back_near.offset = Vector2(0.0, 52.0)
	leg_back_near.position = Vector2(-125.0, -120.0)
	rig.add_child(leg_back_near)

	var leg_front_near: Sprite2D = Sprite2D.new()
	leg_front_near.texture = ANT_LEG_2_TEXTURE
	leg_front_near.z_index = 1
	leg_front_near.offset = Vector2(0.0, 58.0)
	leg_front_near.position = Vector2(20.0, -125.0)
	rig.add_child(leg_front_near)

	holder.add_child(rig)
	var ant_rig: CowRig = CowRig.new()
	ant_rig.rig = rig
	ant_rig.body = body
	ant_rig.leg_back_near = leg_back_near
	ant_rig.leg_back_far = leg_back_far
	ant_rig.leg_front_near = leg_front_near
	ant_rig.leg_front_far = leg_front_far
	ant_rig.phase_offset = float(_ant_rigs.size()) * 1.3
	_ant_rigs[entity_id] = ant_rig


func _animate_ant_rig(entity: TerrainEntityState) -> void:
	if not _ant_rigs.has(entity.entity_id):
		return
	var ant_rig: CowRig = _ant_rigs[entity.entity_id]
	var facing: float = -1.0 if entity.patrol_dir < 0.0 else 1.0
	ant_rig.rig.scale = Vector2(ANT_RIG_SCALE * facing, ANT_RIG_SCALE)

	var is_abducting: bool = entity.cycle_state == TerrainEntityState.CycleState.ABDUCTING
	var phase: float = (
		(_cow_walk_phase * ANT_WALK_SPEED_MULT * (2.2 if is_abducting else 1.0))
		+ ant_rig.phase_offset
	)
	var amp: float = ANT_PANIC_SWING_RAD if is_abducting else ANT_WALK_SWING_RAD
	var swing: float = sin(phase) * amp

	ant_rig.leg_back_near.rotation = swing
	ant_rig.leg_front_far.rotation = swing
	ant_rig.leg_back_far.rotation = -swing
	ant_rig.leg_front_near.rotation = -swing
	ant_rig.body.position.y = -210.0 - (absf(sin(phase)) * (14.0 if is_abducting else 8.0))


func _animate_cat_entity(entity: TerrainEntityState, delta: float = 0.0) -> void:
	if not _cat_entity_visuals.has(entity.entity_id):
		return
	var facing: float = -1.0 if entity.patrol_dir < 0.0 else 1.0
	_update_cat_sprite(
		_cat_entity_visuals,
		entity.entity_id,
		CatSpriteSheet.row_for_ground_entity(entity.cycle_state),
		facing,
		1.0,
		delta
	)


func _animate_chicken_entity(entity: TerrainEntityState) -> void:
	var chicken_var: Variant = _chicken_entity_visuals.get(entity.entity_id)
	if not (chicken_var is CatVisual):
		return
	var chicken: CatVisual = chicken_var
	var tex_size: Vector2 = CHICKEN_TEXTURE.get_size()
	var row: int = ChickenSpriteSheet.row_for_ground_entity(entity.cycle_state)
	var column: int = int(_cat_anim_phase + chicken.phase_offset) % ChickenSpriteSheet.COLS
	var facing: float = -1.0 if entity.patrol_dir < 0.0 else 1.0
	chicken.sprite.region_rect = ChickenSpriteSheet.frame_rect(tex_size, row, column)
	chicken.scale_config.set_flip_from_facing(facing)
	chicken.sprite.flip_h = false
	chicken.sprite.scale = chicken.scale_config.compose_scale(_current_cat_tier())


func _animate_beetle_entity(entity: TerrainEntityState) -> void:
	var beetle_var: Variant = _beetle_entity_visuals.get(entity.entity_id)
	if not (beetle_var is CatVisual):
		return
	var beetle: CatVisual = beetle_var
	var tex_size: Vector2 = BEETLE_TEXTURE.get_size()
	var is_abducting: bool = entity.cycle_state == TerrainEntityState.CycleState.ABDUCTING
	var speed_mult: float = 2.0 if is_abducting else 1.0
	var frame_index: int = (
		int((_cat_anim_phase * speed_mult) + beetle.phase_offset) % BeetleSpriteSheet.FRAME_COUNT
	)
	var facing: float = -1.0 if entity.patrol_dir < 0.0 else 1.0
	beetle.sprite.region_rect = BeetleSpriteSheet.frame_rect(tex_size, frame_index)
	beetle.scale_config.set_flip_from_facing(facing)
	beetle.sprite.flip_h = false
	beetle.sprite.scale = beetle.scale_config.compose_scale(_current_cat_tier())


func _animate_worm_entity(entity: TerrainEntityState) -> void:
	var worm_var: Variant = _worm_entity_visuals.get(entity.entity_id)
	if not (worm_var is CatVisual):
		return
	var worm: CatVisual = worm_var
	var tex_size: Vector2 = WORM_TEXTURE.get_size()
	var is_abducting: bool = entity.cycle_state == TerrainEntityState.CycleState.ABDUCTING
	var speed_mult: float = 2.0 if is_abducting else 1.0
	var frame_index: int = (
		int((_cat_anim_phase * speed_mult) + worm.phase_offset) % WormSpriteSheet.FRAME_COUNT
	)
	var facing: float = -1.0 if entity.patrol_dir < 0.0 else 1.0
	worm.sprite.region_rect = WormSpriteSheet.frame_rect(tex_size, frame_index)
	worm.scale_config.set_flip_from_facing(facing)
	worm.sprite.flip_h = false
	worm.sprite.scale = worm.scale_config.compose_scale(_current_cat_tier())


func _update_cat_sprite(
	registry: Dictionary[StringName, CatVisual],
	id: StringName,
	row: int,
	facing: float,
	pulse_scale: float = 1.0,
	delta: float = 0.0,
) -> void:
	var cat_var: Variant = registry.get(id)
	if not (cat_var is CatVisual):
		return
	var cat: CatVisual = cat_var
	var safe_row: int = clampi(row, 0, CatSpriteSheet.ROWS - 1)
	var tex_size: Vector2 = CAT_TEXTURE.get_size()
	var column: int = int(_cat_anim_phase + cat.phase_offset) % CatSpriteSheet.COLS
	if cat.last_row >= 0 and safe_row != cat.last_row:
		if CatSpriteSheet.is_landing_transition(cat.last_row, safe_row):
			cat.landing_active = true
			cat.landing_elapsed = 0.0
			cat.landing_row = cat.last_row
		elif safe_row != CatSpriteSheet.Row.WALK:
			cat.landing_active = false
			cat.landing_elapsed = 0.0
	if cat.landing_active:
		cat.landing_elapsed = minf(
			cat.landing_elapsed + maxf(delta, 0.0), CatSpriteSheet.LANDING_BLEND_SEC
		)
		if CatSpriteSheet.landing_blend_weight(cat.landing_elapsed) <= 0.0:
			cat.landing_active = false
	cat.sprite.region_rect = CatSpriteSheet.frame_rect(tex_size, safe_row, column)
	cat.scale_config.set_flip_from_facing(facing)
	cat.scale_config.set_pulse_warming_scale(pulse_scale)
	var composed_scale: Vector2 = cat.scale_config.compose_scale(_current_cat_tier())
	# Keep the flip sign in the sprite transform itself (around the anchored
	# foot pivot) instead of flip_h, which mirrors around the cell's top-left.
	cat.sprite.flip_h = false
	cat.sprite.scale = composed_scale
	if cat.blend_sprite != null:
		if cat.landing_active:
			var blend_weight: float = CatSpriteSheet.landing_blend_weight(cat.landing_elapsed)
			cat.blend_sprite.region_rect = CatSpriteSheet.frame_rect(
				tex_size, cat.landing_row, column
			)
			cat.blend_sprite.offset = cat.sprite.offset
			cat.blend_sprite.flip_h = false
			cat.blend_sprite.scale = composed_scale
			cat.blend_sprite.modulate = Color(1.0, 1.0, 1.0, blend_weight)
			cat.blend_sprite.visible = true
		else:
			cat.blend_sprite.visible = false
	cat.last_row = safe_row


func _current_cat_tier() -> int:
	var incursion: IncursionSession = GameSession.get_active_incursion()
	if incursion == null:
		return 1
	return maxi(incursion.current_scale_level, 1)


func _get_entity_texture(entity: TerrainEntityState) -> Texture2D:
	var id_str: String = String(entity.entity_id)
	if id_str.begins_with("ant"):
		return ANT_TEXTURE
	if id_str.begins_with("cow"):
		return COW_TEXTURE
	if id_str.begins_with("boulder"):
		return BOULDER_TEXTURE
	if id_str.ends_with("_1") or id_str.ends_with("_3"):
		return SCRAP_SCREW_TEXTURE
	return SCRAP_TEXTURE


func _spawn_initial_ground_entities() -> void:
	var incursion: IncursionSession = GameSession.get_active_incursion()
	if incursion == null or incursion.is_finished:
		return
	var zone_def: ZoneDefinition = _get_active_zone_definition()
	var zone_config: ZoneConfig = zone_def.to_config()
	var slot_offset: int = 0
	_active_inorganic_catalog = null
	if zone_config.inorganic_catalog is InorganicZoneCatalog:
		var catalog: InorganicZoneCatalog = zone_config.inorganic_catalog
		_active_inorganic_catalog = catalog
		incursion.configure_inorganic_spawner(catalog)
	if _prey_spawner != null:
		var h_bounded: bool = (
			incursion.airspace_bounds.horizontal_bounded
			if incursion.airspace_bounds != null
			else false
		)
		_prey_spawner.configure(
			zone_def,
			PLAYFIELD_MIN_X,
			PLAYFIELD_MAX_X,
			GROUND_Z_MIN,
			GROUND_Z_MAX,
			DEPTH_LANES_Z,
			0,
			h_bounded
		)
		var cam_rect: Vector2 = _get_camera_visible_x_and_half_width()
		@warning_ignore("return_value_discarded")
		_prey_spawner.populate_initial(incursion, cam_rect.x, cam_rect.y)
	else:
		for species_cfg: EntitySpeciesConfig in zone_config.organic_configs:
			_spawn_species_config_group(
				incursion, species_cfg, ORGANIC_SPAWN_COUNT_PER_SPECIES, slot_offset
			)
			slot_offset += 1
		if _active_inorganic_catalog != null:
			var max_sim: int = incursion.inorganic_spawn_controller.max_simultaneous
			var spawned_inorganics: int = 0
			var entry_count: int = _active_inorganic_catalog.entries.size()
			if entry_count > 0:
				for i: int in range(max_sim):
					var entry_def: EntitySpeciesDefinition = _active_inorganic_catalog.entries[
						i % entry_count
					]
					if entry_def == null:
						continue
					var entry_cfg_raw: RefCounted = entry_def.to_config()
					if entry_cfg_raw is EntitySpeciesConfig:
						var entry_cfg: EntitySpeciesConfig = entry_cfg_raw
						_spawn_species_config_group(incursion, entry_cfg, 1, slot_offset)
						slot_offset += 1
						spawned_inorganics += 1
			incursion.inorganic_spawn_controller.active_inorganic_count = spawned_inorganics
	if incursion.threat_controller != null:
		incursion.threat_controller.clear_all()
		var threat_bounded: bool = (
			incursion.airspace_bounds.horizontal_bounded
			if incursion.airspace_bounds != null
			else false
		)
		incursion.threat_controller.patrol_min_x = PLAYFIELD_MIN_X if threat_bounded else -1000000.0
		incursion.threat_controller.patrol_max_x = PLAYFIELD_MAX_X if threat_bounded else 1000000.0
		if _prey_spawner == null:
			for threat_cfg: EntitySpeciesConfig in zone_config.threat_configs:
				_spawn_threat_config_group(incursion, threat_cfg, INITIAL_THREAT_X)


func _spawn_species_config_group(
	incursion: IncursionSession, cfg: EntitySpeciesConfig, count: int, slot_offset: int
) -> void:
	if cfg == null or count <= 0:
		return
	var span: float = PLAYFIELD_MAX_X - PLAYFIELD_MIN_X
	var step_x: float = span / float(count + 1)
	var stagger: float = fmod(float(slot_offset) * 173.0, maxf(step_x * 0.8, 1.0))
	for idx: int in range(count):
		var raw_x: float = PLAYFIELD_MIN_X + step_x * float(idx + 1) + stagger
		var x_pos: float = clampf(raw_x, PLAYFIELD_MIN_X, PLAYFIELD_MAX_X)
		var z_pos: float = DEPTH_LANES_Z[(idx + slot_offset) % DEPTH_LANES_Z.size()]
		var entity_id: StringName = StringName("%s_%d" % [String(cfg.species_id), idx])
		var min_x: float = maxf(PLAYFIELD_MIN_X, x_pos - PATROL_HALF_SPAN)
		var max_x: float = minf(PLAYFIELD_MAX_X, x_pos + PATROL_HALF_SPAN)
		var entity: TerrainEntityState = TerrainEntityState.new()
		var entity_ground_y: float = (
			clampf(z_pos, incursion.ground_z_min, incursion.ground_z_max)
			if incursion.belt_scroller_hover_altitude > 0.0
			else incursion.airspace_bounds.ground_y
		)
		entity.reset(entity_id, cfg, Vector2(x_pos, z_pos), entity_ground_y, min_x, max_x, 1.0)
		incursion.abduction_controller.register_entity(entity)


func _spawn_threat_config_group(
	incursion: IncursionSession, threat_cfg: EntitySpeciesConfig, positions_x: Array[float]
) -> void:
	if threat_cfg == null or incursion.threat_controller == null:
		return
	for idx: int in range(positions_x.size()):
		var x_pos: float = clampf(positions_x[idx], PLAYFIELD_MIN_X, PLAYFIELD_MAX_X)
		var z_pos: float = DEPTH_LANES_Z[(idx + 1) % DEPTH_LANES_Z.size()]
		var threat_id: StringName = StringName(
			"threat_%s_%d" % [String(threat_cfg.species_id), idx]
		)
		var threat: ThreatState = ThreatState.from_species_config(
			threat_id, threat_cfg, Vector2(x_pos, z_pos), z_pos
		)
		incursion.threat_controller.add_threat(threat)


func _on_entity_abducted_feedback(
	_entity_id: StringName,
	reward_display: String,
	world_pos: Vector2,
	size_multiplier: float,
	gore_enabled: bool
) -> void:
	_spawn_floating_popup(reward_display, world_pos)
	_trigger_hull_micro_impulse(size_multiplier)
	_trigger_hatch_particles(gore_enabled)


func _spawn_floating_popup(reward_display: String, world_pos: Vector2) -> void:
	var popup: Label = Label.new()
	popup.text = "+%s" % reward_display
	popup.position = world_pos
	popup.modulate = Color(1.0, 1.0, 1.0, 1.0)
	BioUiPalette.apply_comic_label_style(popup, BioUiPalette.COMIC_YELLOW, 22, 6)
	_floating_popup_layer.add_child(popup)
	var tween: Tween = create_tween()
	@warning_ignore("return_value_discarded")
	tween.set_parallel(true)
	@warning_ignore("return_value_discarded")
	tween.tween_property(popup, "position:y", world_pos.y - POPUP_RISE_PX, POPUP_DURATION_SEC)
	@warning_ignore("return_value_discarded")
	tween.tween_property(popup, "modulate:a", 0.0, POPUP_DURATION_SEC)
	@warning_ignore("return_value_discarded")
	tween.chain().tween_callback(popup.queue_free)


func _trigger_hull_micro_impulse(size_multiplier: float) -> void:
	if _impulse_tween != null and _impulse_tween.is_valid():
		_impulse_tween.kill()
	var peak: float = (
		IMPULSE_SCALE_LARGE if size_multiplier >= LARGE_PREY_SIZE_THRESHOLD else IMPULSE_SCALE_SMALL
	)
	var half_duration: float = IMPULSE_DURATION_SEC * 0.5
	_ufo_node.scale = Vector2.ONE
	_impulse_tween = create_tween()
	@warning_ignore("return_value_discarded")
	_impulse_tween.tween_property(_ufo_node, "scale", Vector2(peak, peak), half_duration)
	@warning_ignore("return_value_discarded")
	_impulse_tween.tween_property(_ufo_node, "scale", Vector2.ONE, half_duration)


func _trigger_hatch_particles(gore_enabled: bool) -> void:
	_hatch_particles.color = GORE_RED_COLOR if gore_enabled else NON_GORE_GREEN_COLOR
	_hatch_particles.restart()
	_hatch_particles.emitting = true


func _trigger_incandescent_sparks() -> void:
	# Orange/yellow incandescent sparks, independent of Satirical Gore Mode.
	_hatch_particles.color = Color(1.0, 0.72, 0.18, 1.0)
	_hatch_particles.restart()
	_hatch_particles.emitting = true


func _play_metallic_crusher_sfx(pitch_scale: float) -> void:
	if _blender_players.is_empty():
		return
	var player: AudioStreamPlayer = _blender_players[_blender_cursor % _blender_players.size()]
	_blender_cursor = (_blender_cursor + 1) % _blender_players.size()
	player.pitch_scale = clampf(pitch_scale, 0.85, 1.15)
	player.play()


func _apply_damped_screen_shake(shake_amp: float) -> void:
	if shake_amp <= 0.01:
		position = Vector2.ZERO
		return
	position = Vector2(randf_range(-shake_amp, shake_amp), randf_range(-shake_amp, shake_amp))


func _on_blender_sfx_triggered(pitch_scale: float, _size_multiplier: float) -> void:
	if _blender_players.is_empty():
		return
	var player: AudioStreamPlayer = _blender_players[_blender_cursor % _blender_players.size()]
	_blender_cursor = (_blender_cursor + 1) % _blender_players.size()
	player.pitch_scale = clampf(pitch_scale, 0.92, 1.12)
	player.play()


func _on_abduction_vocal_started(
	entity_id: StringName, species_category: int, slot_index: int, pitch_scale: float
) -> void:
	if (
		(
			String(entity_id).begins_with("cow")
			or species_category == int(EntitySpeciesConfig.SpeciesCategory.LIVESTOCK)
		)
		and _cow_moo_sfx != null
		and _cow_moo_sfx.stream != null
	):
		_cow_moo_sfx.pitch_scale = clampf(pitch_scale, 0.85, 1.05)
		_cow_moo_sfx.play()
	if slot_index < 0 or slot_index >= _panic_voice_players.size():
		return
	var player: AudioStreamPlayer = _panic_voice_players[slot_index]
	var stream_var: Variant = _vocal_streams.get(
		species_category, _vocal_streams.get(int(EntitySpeciesConfig.SpeciesCategory.INSECT_RODENT))
	)
	if stream_var is AudioStreamWAV:
		player.stream = stream_var
	player.pitch_scale = clampf(
		pitch_scale,
		AbductionPolyphonyTracker.MIN_VOCAL_PITCH,
		AbductionPolyphonyTracker.MAX_VOCAL_PITCH
	)
	player.play()


func _on_abduction_vocal_stopped(_entity_id: StringName, slot_index: int) -> void:
	if slot_index < 0 or slot_index >= _panic_voice_players.size():
		return
	var player: AudioStreamPlayer = _panic_voice_players[slot_index]
	if player.playing:
		player.stop()


func _consume_pending_inorganic_spawns(incursion: IncursionSession) -> void:
	if (
		incursion == null
		or incursion.is_finished
		or incursion.is_paused
		or incursion.inorganic_spawn_controller == null
		or _active_inorganic_catalog == null
		or _active_inorganic_catalog.entries.is_empty()
	):
		return
	var to_spawn: int = incursion.consume_pending_inorganic_spawns()
	if to_spawn <= 0:
		return
	var existing_xs: Array[float] = []
	for entity: TerrainEntityState in incursion.abduction_controller.entities:
		if entity != null and entity.is_active:
			existing_xs.append(entity.position.x)
	var entry_count: int = _active_inorganic_catalog.entries.size()
	for _i: int in range(to_spawn):
		var entry_def: EntitySpeciesDefinition = _active_inorganic_catalog.entries[
			_dynamic_inorganic_seq % entry_count
		]
		if entry_def == null:
			continue
		var cfg_raw: RefCounted = entry_def.to_config()
		if not (cfg_raw is EntitySpeciesConfig):
			continue
		var cfg: EntitySpeciesConfig = cfg_raw
		var x_pos: float = incursion.inorganic_spawn_controller.find_non_overlapping_x(
			existing_xs, PLAYFIELD_MIN_X, PLAYFIELD_MAX_X, 96.0, _inorganic_rng
		)
		existing_xs.append(x_pos)
		var z_pos: float = DEPTH_LANES_Z[_dynamic_inorganic_seq % DEPTH_LANES_Z.size()]
		var entity_id: StringName = StringName(
			"scrap_dyn_%s_%d" % [String(cfg.species_id), _dynamic_inorganic_seq]
		)
		_dynamic_inorganic_seq += 1
		var entity: TerrainEntityState = TerrainEntityState.new()
		var entity_ground_y: float = (
			clampf(z_pos, incursion.ground_z_min, incursion.ground_z_max)
			if incursion.belt_scroller_hover_altitude > 0.0
			else incursion.airspace_bounds.ground_y
		)
		entity.reset(entity_id, cfg, Vector2(x_pos, z_pos), entity_ground_y, x_pos, x_pos, 1.0)
		incursion.abduction_controller.register_entity(entity)


func _on_incursion_ended(_was_aborted: bool) -> void:
	_active_inorganic_catalog = null
	_clear_threat_and_projectile_nodes()
	_clear_ground_entity_nodes()
	_reset_parallax_layers()
	for sfx: AudioStreamPlayer in [
		_cat_hiss_sfx, _farmer_cock_sfx, _farmer_shot_sfx, _cow_moo_sfx, _tractor_beam_sfx
	]:
		if sfx != null and sfx.playing:
			sfx.stop()
	for player: AudioStreamPlayer in _panic_voice_players:
		if player.playing:
			player.stop()


func _reset_parallax_layers() -> void:
	var default_factors: Array[float] = [
		PARALLAX_FAR_SCROLL_FACTOR, PARALLAX_MID_SCROLL_FACTOR, PARALLAX_NEAR_SCROLL_FACTOR
	]
	var default_z: Array[int] = [PARALLAX_Z_FAR, PARALLAX_Z_MID, PARALLAX_Z_NEAR]
	for slot_idx_var: Variant in _parallax_slot_layers.keys():
		if not (slot_idx_var is int):
			continue
		var slot_idx: int = slot_idx_var
		var tiled_var: Variant = _parallax_slot_layers[slot_idx]
		if tiled_var is TiledLayer:
			var tiled: TiledLayer = tiled_var
			if slot_idx >= 0 and slot_idx < default_factors.size():
				tiled.factor = default_factors[slot_idx]
				if tiled.layer != null:
					tiled.layer.z_index = default_z[slot_idx]
					tiled.layer.visible = true


func _clear_ground_entity_nodes() -> void:
	for node_val: Variant in _entity_nodes.values():
		if node_val is Node and is_instance_valid(node_val):
			var node_ref: Node = node_val
			node_ref.queue_free()
	_entity_nodes.clear()
	for shadow_val: Variant in _entity_shadows.values():
		if shadow_val is Node and is_instance_valid(shadow_val):
			var shadow_ref: Node = shadow_val
			shadow_ref.queue_free()
	_entity_shadows.clear()
	_cow_rigs.clear()
	_ant_rigs.clear()
	_cat_entity_visuals.clear()
	_chicken_entity_visuals.clear()
	_beetle_entity_visuals.clear()
	_worm_entity_visuals.clear()


func _clear_threat_and_projectile_nodes() -> void:
	for node_val: Variant in _threat_nodes.values():
		if node_val is Node and is_instance_valid(node_val):
			var node_ref: Node = node_val
			node_ref.queue_free()
	_threat_nodes.clear()
	for shadow_val: Variant in _threat_shadows.values():
		if shadow_val is Node and is_instance_valid(shadow_val):
			var shadow_ref: Node = shadow_val
			shadow_ref.queue_free()
	_threat_shadows.clear()
	_cat_threat_visuals.clear()
	for node_val: Variant in _projectile_nodes.values():
		if node_val is Node and is_instance_valid(node_val):
			var node_ref: Node = node_val
			node_ref.queue_free()
	_projectile_nodes.clear()


func _on_incursion_pause_changed(is_paused: bool) -> void:
	var layer_mode: ProcessMode = (
		Node.PROCESS_MODE_DISABLED if is_paused else Node.PROCESS_MODE_INHERIT
	)
	if _threat_layer != null:
		_threat_layer.process_mode = layer_mode
	if _projectile_layer != null:
		_projectile_layer.process_mode = layer_mode
	for sfx: AudioStreamPlayer in [
		_cat_hiss_sfx, _farmer_cock_sfx, _farmer_shot_sfx, _scale_evolution_sfx
	]:
		if sfx != null:
			sfx.stream_paused = is_paused
	if not is_paused:
		if _impulse_tween != null and _impulse_tween.is_valid():
			_impulse_tween.play()
		return
	for player: AudioStreamPlayer in _panic_voice_players:
		if player.playing:
			player.stop()
	for blender: AudioStreamPlayer in _blender_players:
		if blender.playing:
			blender.stop()
	if _tractor_beam_sfx.playing:
		_tractor_beam_sfx.stop()
	if _impulse_tween != null and _impulse_tween.is_valid():
		_impulse_tween.pause()


func _create_vocal_stream(base_freq_hz: float, looped: bool = true) -> AudioStreamWAV:
	var sample_count: int = int(roundf(float(BEAM_SFX_SAMPLE_RATE) * VOCAL_SFX_DURATION_SEC))
	var pcm_data: PackedByteArray = PackedByteArray()
	var resize_err: int = pcm_data.resize(sample_count * 2)
	if resize_err != OK:
		return AudioStreamWAV.new()
	for i: int in range(sample_count):
		var t: float = float(i) / float(BEAM_SFX_SAMPLE_RATE)
		var vibrato: float = sin(TAU * 11.0 * t) * 18.0
		var sample_val: float = sin(TAU * (base_freq_hz + vibrato) * t) * 0.14
		var pcm_i16: int = clampi(int(roundf(sample_val * 32767.0)), -32768, 32767)
		pcm_data[i * 2] = pcm_i16 & 0xFF
		pcm_data[i * 2 + 1] = (pcm_i16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = BEAM_SFX_SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if looped else AudioStreamWAV.LOOP_DISABLED
	if looped:
		wav.loop_begin = 0
		wav.loop_end = sample_count
	wav.data = pcm_data
	return wav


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


func _create_blender_burst_stream() -> AudioStreamWAV:
	var sample_count: int = int(roundf(float(BEAM_SFX_SAMPLE_RATE) * BLENDER_SFX_DURATION_SEC))
	var pcm_data: PackedByteArray = PackedByteArray()
	var resize_err: int = pcm_data.resize(sample_count * 2)
	if resize_err != OK:
		return AudioStreamWAV.new()
	for i: int in range(sample_count):
		var t: float = float(i) / float(BEAM_SFX_SAMPLE_RATE)
		var env: float = 1.0 - (float(i) / float(maxi(sample_count, 1)))
		var sample_val: float = (
			(sin(TAU * BLENDER_SFX_FREQ_HZ * t) + 0.5 * sin(TAU * BLENDER_SFX_FREQ_HZ * 2.3 * t))
			* 0.16
			* env
		)
		var pcm_i16: int = clampi(int(roundf(sample_val * 32767.0)), -32768, 32767)
		pcm_data[i * 2] = pcm_i16 & 0xFF
		pcm_data[i * 2 + 1] = (pcm_i16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = BEAM_SFX_SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = pcm_data
	return wav


func _create_scale_evolution_stream() -> AudioStreamWAV:
	const DURATION_SEC: float = 0.65
	const START_FREQ_HZ: float = 220.0
	const END_FREQ_HZ: float = 660.0
	var sample_count: int = int(roundf(float(BEAM_SFX_SAMPLE_RATE) * DURATION_SEC))
	var pcm_data: PackedByteArray = PackedByteArray()
	var resize_err: int = pcm_data.resize(sample_count * 2)
	if resize_err != OK:
		return AudioStreamWAV.new()
	var phase: float = 0.0
	for i: int in range(sample_count):
		var progress: float = float(i) / float(maxi(sample_count - 1, 1))
		var freq: float = lerpf(START_FREQ_HZ, END_FREQ_HZ, progress)
		phase += TAU * freq / float(BEAM_SFX_SAMPLE_RATE)
		var env: float = sin(PI * progress)
		var sample_val: float = (sin(phase) + 0.35 * sin(phase * 2.0)) * 0.18 * env
		var pcm_i16: int = clampi(int(roundf(sample_val * 32767.0)), -32768, 32767)
		pcm_data[i * 2] = pcm_i16 & 0xFF
		pcm_data[i * 2 + 1] = (pcm_i16 >> 8) & 0xFF
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = BEAM_SFX_SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = pcm_data
	return wav
