class_name PreySpawner
extends Node

## Modular zone-driven spawner for organic prey clusters, guaranteed minimum scrap,
## and timed hostile threats without touching core simulation classes.

const DEFAULT_PATROL_HALF_SPAN: float = 160.0
const RECYCLE_EXTRA_MARGIN_PX: float = 220.0
const OFFSCREEN_SPAWN_WINDOW_PX: float = 280.0
const SCRAP_MIN_SEPARATION_PX: float = 96.0
const SCALE_2_CAT_FALLBACK_PATH: String = "res://src/data/entities/cat_garden.tres"

var _zone_def: ZoneDefinition = null
var _playfield_min_x: float = 80.0
var _playfield_max_x: float = 3760.0
var _horizontal_bounded: bool = true
var _ground_z_min: float = 560.0
var _ground_z_max: float = 960.0
var _depth_lanes_z: Array[float] = [600.0, 680.0, 760.0, 840.0, 920.0]
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _entity_zones: Dictionary[StringName, StringName] = {}
var _passive_threat_entities: Dictionary[StringName, StringName] = {}
var _spawn_seq: int = 0
var _scrap_seq: int = 0
var _hostile_seq: int = 0
var _elapsed_incursion_sec: float = 0.0
var _scale_2_cat_ensured: bool = false


func configure(
	zone_def: ZoneDefinition,
	playfield_min_x: float,
	playfield_max_x: float,
	ground_z_min: float,
	ground_z_max: float,
	depth_lanes_z: Array[float],
	rng_seed: int = 0,
	horizontal_bounded: bool = true,
) -> void:
	_zone_def = zone_def
	_horizontal_bounded = horizontal_bounded
	_playfield_min_x = minf(playfield_min_x, playfield_max_x)
	_playfield_max_x = maxf(playfield_min_x, playfield_max_x)
	_ground_z_min = minf(ground_z_min, ground_z_max)
	_ground_z_max = maxf(ground_z_min, ground_z_max)
	if not depth_lanes_z.is_empty():
		_depth_lanes_z = depth_lanes_z.duplicate()
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	_entity_zones.clear()
	_passive_threat_entities.clear()
	_spawn_seq = 0
	_scrap_seq = 0
	_hostile_seq = 0
	_elapsed_incursion_sec = 0.0
	_scale_2_cat_ensured = false


func set_zone_definition(zone_def: ZoneDefinition) -> void:
	if zone_def != null:
		_zone_def = zone_def


func get_active_zone_definition() -> ZoneDefinition:
	return _zone_def


func populate_initial(
	incursion: IncursionSession, camera_x: float, visible_half_width: float
) -> int:
	if incursion == null or _zone_def == null or _zone_def.organic_entries.is_empty():
		return 0
	_elapsed_incursion_sec = 0.0
	_scale_2_cat_ensured = false

	var safe_half_w: float = maxf(visible_half_width, 160.0)
	var vis_left: float = camera_x - safe_half_w * 0.72
	var vis_right: float = camera_x + safe_half_w * 0.72
	if _horizontal_bounded:
		vis_left = maxf(_playfield_min_x + 40.0, vis_left)
		vis_right = minf(_playfield_max_x - 40.0, vis_right)
		if vis_left > vis_right:
			vis_left = _playfield_min_x
			vis_right = _playfield_max_x

	var target: int = maxi(_zone_def.target_active_prey, 1)
	var current: int = _count_active_organic_prey(incursion)
	var spawned_total: int = 0
	var cluster_index: int = 0

	# Guarantee at least 2 visible Biomass clusters inside the initial camera frame (frame 0),
	# and concentrate the remaining initial clusters just outside the left/right camera edges.
	var offscreen_margin: float = maxf(_zone_def.offscreen_spawn_margin_px, 32.0)
	var initial_centers: Array[float] = [
		clampf(lerpf(vis_left, camera_x, 0.45), vis_left, vis_right),
		clampf(lerpf(camera_x, vis_right, 0.55), vis_left, vis_right),
	]
	while current < target:
		var remaining: int = target - current
		var size_min: int = clampi(_zone_def.cluster_size_min, 1, remaining)
		var size_max: int = clampi(maxi(_zone_def.cluster_size_max, size_min), size_min, remaining)
		var group_size: int = _rng.randi_range(size_min, size_max)
		var center_x: float = 0.0
		var c_min: float = _playfield_min_x
		var c_max: float = _playfield_max_x
		if cluster_index < initial_centers.size():
			center_x = initial_centers[cluster_index]
			c_min = vis_left
			c_max = vis_right
		else:
			var side_dir: float = 1.0 if (cluster_index % 2 == 0) else -1.0
			var edge_interval: Vector2 = _pick_offscreen_interval(
				camera_x, safe_half_w, offscreen_margin, side_dir
			)
			c_min = edge_interval.x
			c_max = edge_interval.y
			center_x = _rng.randf_range(c_min, c_max)
		var added: int = _spawn_cluster(incursion, center_x, group_size, c_min, c_max)
		if added <= 0:
			break
		current += added
		spawned_total += added
		cluster_index += 1

	_populate_initial_scrap(incursion, camera_x, vis_left, vis_right)
	return spawned_total


func step(
	incursion: IncursionSession,
	camera_x: float,
	visible_half_width: float,
	player_dir_x: float = 0.0,
	delta: float = 0.0,
) -> Dictionary:
	var summary: Dictionary = {
		"recycled": 0,
		"spawned": 0,
		"active": 0,
		"scrap_spawned": 0,
		"hostile_spawned": 0,
	}
	if (
		incursion == null
		or incursion.is_paused
		or incursion.is_finished
		or incursion.abduction_controller == null
		or _zone_def == null
		or _zone_def.organic_entries.is_empty()
	):
		return summary

	_elapsed_incursion_sec += maxf(delta, 0.0)

	var safe_half_w: float = maxf(visible_half_width, 100.0)
	var offscreen_margin: float = maxf(_zone_def.offscreen_spawn_margin_px, 32.0)
	var recycle_margin: float = maxf(_zone_def.recycle_distance_margin_px, offscreen_margin + 32.0)
	var recycle_dist: float = safe_half_w + recycle_margin
	var zone_swap_dist: float = safe_half_w + offscreen_margin

	var kept: Array[TerrainEntityState] = []
	var active_organic: int = 0
	var active_scrap: int = 0
	var active_passive_threats: int = 0
	var passive_threat_xs: Array[float] = []
	var recycled_count: int = 0

	for entity: TerrainEntityState in incursion.abduction_controller.entities:
		if entity == null:
			continue
		var is_inorg: bool = entity.is_inorganic()
		var is_ex_hostile: bool = not is_inorg and _is_ex_hostile_entity(entity)
		if not is_inorg and not is_ex_hostile and not _entity_zones.has(entity.entity_id):
			kept.append(entity)
			if entity.is_active:
				active_organic += 1
			continue

		var origin_zone: StringName = (
			_passive_threat_entities.get(entity.entity_id, _zone_def.zone_id)
			if is_ex_hostile
			else _entity_zones.get(entity.entity_id, _zone_def.zone_id)
		)
		var is_patrolling: bool = entity.cycle_state == TerrainEntityState.CycleState.GROUND_PATROL
		var dist_from_cam: float = absf(entity.position.x - camera_x)
		var stale_zone_offscreen: bool = (
			origin_zone != _zone_def.zone_id and dist_from_cam > zone_swap_dist
		)
		var far_offscreen: bool = dist_from_cam > recycle_dist
		if is_patrolling and (stale_zone_offscreen or far_offscreen):
			@warning_ignore("return_value_discarded")
			_entity_zones.erase(entity.entity_id)
			@warning_ignore("return_value_discarded")
			_passive_threat_entities.erase(entity.entity_id)
			recycled_count += 1
			continue

		kept.append(entity)
		if entity.is_active:
			if is_inorg:
				active_scrap += 1
			elif is_ex_hostile:
				active_passive_threats += 1
				passive_threat_xs.append(entity.position.x)
			else:
				active_organic += 1

	incursion.abduction_controller.entities = kept

	# 1. Replenish Biomass prey exclusively up to target_active_prey.
	var target: int = maxi(_zone_def.target_active_prey, 1)
	var spawned_total: int = 0
	var attempts: int = 0
	while active_organic < target and attempts < 12:
		attempts += 1
		var remaining: int = target - active_organic
		var size_min: int = clampi(_zone_def.cluster_size_min, 1, remaining)
		var size_max: int = clampi(maxi(_zone_def.cluster_size_max, size_min), size_min, remaining)
		var group_size: int = _rng.randi_range(size_min, size_max)
		var bounds_pair: Vector2 = _pick_offscreen_interval(
			camera_x, safe_half_w, offscreen_margin, player_dir_x
		)
		var center_x: float = _rng.randf_range(bounds_pair.x, bounds_pair.y)
		var added: int = _spawn_cluster(
			incursion, center_x, group_size, bounds_pair.x, bounds_pair.y
		)
		if added <= 0:
			break
		active_organic += added
		spawned_total += added

	# 2. Replenish Scrap independently up to min_active_scrap.
	var scrap_spawned: int = _replenish_scrap(
		incursion, active_scrap, camera_x, safe_half_w, offscreen_margin, player_dir_x
	)

	# 3. Spawn timed hostile threats (or passive ex-hostiles when reclassified by scale).
	var hostile_spawned: int = _step_hostiles(
		incursion,
		camera_x,
		safe_half_w,
		offscreen_margin,
		player_dir_x,
		active_passive_threats,
		passive_threat_xs
	)

	summary["recycled"] = recycled_count
	summary["spawned"] = spawned_total
	summary["active"] = active_organic
	summary["scrap_spawned"] = scrap_spawned
	summary["hostile_spawned"] = hostile_spawned
	return summary


func ensure_scale_transition_cat(
	incursion: IncursionSession, camera_x: float, visible_half_width: float
) -> bool:
	if _scale_2_cat_ensured or incursion == null or incursion.abduction_controller == null:
		return false
	_scale_2_cat_ensured = true
	var safe_half_w: float = maxf(visible_half_width, 160.0)
	var offscreen_margin: float = (
		maxf(_zone_def.offscreen_spawn_margin_px, 48.0) if _zone_def != null else 140.0
	)
	var near_limit: float = safe_half_w + offscreen_margin
	for entity: TerrainEntityState in incursion.abduction_controller.entities:
		if entity == null or not entity.is_active or entity.config == null:
			continue
		if String(entity.config.species_id).begins_with("cat"):
			if absf(entity.position.x - camera_x) <= near_limit:
				return false

	var cat_cfg: EntitySpeciesConfig = _resolve_scale_2_cat_config()
	if cat_cfg == null:
		return false
	var edge_offset: float = safe_half_w + 48.0
	var right_x: float = camera_x + edge_offset
	var left_x: float = camera_x - edge_offset
	var spawn_x: float = (
		right_x
		if (not _horizontal_bounded or right_x <= _playfield_max_x)
		else clampf(left_x, _playfield_min_x, _playfield_max_x)
	)
	var lane_idx: int = _spawn_seq % _depth_lanes_z.size()
	var z_pos: float = _depth_lanes_z[lane_idx]
	_spawn_seq += 1
	var entity_id: StringName = StringName("scale2_cat_%d" % _spawn_seq)
	var entity_ground_y: float = (
		clampf(z_pos, _ground_z_min, _ground_z_max)
		if incursion.belt_scroller_hover_altitude > 0.0
		else incursion.airspace_bounds.ground_y
	)
	var p_min_x: float = (
		maxf(_playfield_min_x, spawn_x - DEFAULT_PATROL_HALF_SPAN)
		if _horizontal_bounded
		else spawn_x - DEFAULT_PATROL_HALF_SPAN
	)
	var p_max_x: float = (
		minf(_playfield_max_x, spawn_x + DEFAULT_PATROL_HALF_SPAN)
		if _horizontal_bounded
		else spawn_x + DEFAULT_PATROL_HALF_SPAN
	)
	var entity: TerrainEntityState = TerrainEntityState.new()
	entity.reset(
		entity_id,
		cat_cfg,
		Vector2(spawn_x, z_pos),
		entity_ground_y,
		p_min_x,
		p_max_x,
		-1.0 if spawn_x > camera_x else 1.0
	)
	incursion.abduction_controller.register_entity(entity)
	if _zone_def != null:
		_passive_threat_entities[entity_id] = _zone_def.zone_id
	return true


func _populate_initial_scrap(
	incursion: IncursionSession,
	camera_x: float,
	vis_left: float,
	vis_right: float,
) -> void:
	if _zone_def == null or not (_zone_def.inorganic_catalog is InorganicZoneCatalog):
		return
	var catalog: InorganicZoneCatalog = _zone_def.inorganic_catalog
	if catalog.entries.is_empty():
		return
	var min_scrap: int = maxi(_zone_def.min_active_scrap, 0)
	var ctrl_max: int = (
		incursion.inorganic_spawn_controller.max_simultaneous
		if incursion.inorganic_spawn_controller != null
		else min_scrap
	)
	var target_scrap: int = maxi(min_scrap, ctrl_max)
	if target_scrap <= 0:
		return

	var placed_xs: Array[float] = []
	var visible_scrap_count: int = mini(2, target_scrap)
	for i: int in range(target_scrap):
		var x_pos: float = 0.0
		if i < visible_scrap_count:
			var t_vis: float = 0.35 if i == 0 else 0.72
			x_pos = clampf(lerpf(vis_left, vis_right, t_vis), vis_left, vis_right)
		else:
			var dir_sign: float = 1.0 if (i % 2 == 0) else -1.0
			x_pos = camera_x + (dir_sign * (vis_right - camera_x + 180.0 + float(i) * 90.0))
			if _horizontal_bounded:
				x_pos = clampf(x_pos, _playfield_min_x, _playfield_max_x)
			if absf(x_pos - camera_x) < SCRAP_MIN_SEPARATION_PX:
				x_pos = camera_x + SCRAP_MIN_SEPARATION_PX * 2.0
				if _horizontal_bounded:
					x_pos = clampf(x_pos, _playfield_min_x, _playfield_max_x)
		var sep_lo: float = _playfield_min_x if _horizontal_bounded else -1000000.0
		var sep_hi: float = _playfield_max_x if _horizontal_bounded else 1000000.0
		x_pos = _enforce_min_separation(x_pos, placed_xs, SCRAP_MIN_SEPARATION_PX, sep_lo, sep_hi)
		placed_xs.append(x_pos)
		_spawn_scrap_at(incursion, catalog, x_pos)

	if incursion.inorganic_spawn_controller != null:
		incursion.inorganic_spawn_controller.active_inorganic_count = target_scrap


func _replenish_scrap(
	incursion: IncursionSession,
	active_scrap: int,
	camera_x: float,
	safe_half_w: float,
	offscreen_margin: float,
	player_dir_x: float,
) -> int:
	if _zone_def == null or not (_zone_def.inorganic_catalog is InorganicZoneCatalog):
		return 0
	var catalog: InorganicZoneCatalog = _zone_def.inorganic_catalog
	if catalog.entries.is_empty():
		return 0
	var min_scrap: int = maxi(_zone_def.min_active_scrap, 0)
	var spawned: int = 0
	var current_scrap: int = active_scrap
	while current_scrap < min_scrap:
		var bounds_pair: Vector2 = _pick_offscreen_interval(
			camera_x, safe_half_w, offscreen_margin, player_dir_x
		)
		var x_pos: float = _rng.randf_range(bounds_pair.x, bounds_pair.y)
		_spawn_scrap_at(incursion, catalog, x_pos)
		current_scrap += 1
		spawned += 1
	if incursion.inorganic_spawn_controller != null:
		incursion.inorganic_spawn_controller.active_inorganic_count = current_scrap
	return spawned


func _spawn_scrap_at(
	incursion: IncursionSession, catalog: InorganicZoneCatalog, x_pos: float
) -> void:
	var entry_def: EntitySpeciesDefinition = catalog.entries[_scrap_seq % catalog.entries.size()]
	_scrap_seq += 1
	if entry_def == null:
		return
	var cfg_raw: RefCounted = entry_def.to_config()
	if not (cfg_raw is EntitySpeciesConfig):
		return
	var cfg: EntitySpeciesConfig = cfg_raw
	var z_pos: float = _depth_lanes_z[_scrap_seq % _depth_lanes_z.size()]
	var entity_id: StringName = StringName(
		"scrap_%s_%s_%d" % [String(_zone_def.zone_id), String(cfg.species_id), _scrap_seq]
	)
	var entity_ground_y: float = (
		clampf(z_pos, _ground_z_min, _ground_z_max)
		if incursion.belt_scroller_hover_altitude > 0.0
		else incursion.airspace_bounds.ground_y
	)
	var p_min_x: float = (
		maxf(_playfield_min_x, x_pos - DEFAULT_PATROL_HALF_SPAN)
		if _horizontal_bounded
		else x_pos - DEFAULT_PATROL_HALF_SPAN
	)
	var p_max_x: float = (
		minf(_playfield_max_x, x_pos + DEFAULT_PATROL_HALF_SPAN)
		if _horizontal_bounded
		else x_pos + DEFAULT_PATROL_HALF_SPAN
	)
	var entity: TerrainEntityState = TerrainEntityState.new()
	entity.reset(entity_id, cfg, Vector2(x_pos, z_pos), entity_ground_y, p_min_x, p_max_x, 1.0)
	incursion.abduction_controller.register_entity(entity)
	_entity_zones[entity_id] = _zone_def.zone_id


func _is_ex_hostile_entity(entity: TerrainEntityState) -> bool:
	if entity == null:
		return false
	if _passive_threat_entities.has(entity.entity_id):
		return true
	var id_str: String = String(entity.entity_id)
	return id_str.begins_with("threat_") or id_str.begins_with("scale2_cat_")


func _step_hostiles(
	incursion: IncursionSession,
	camera_x: float,
	safe_half_w: float,
	offscreen_margin: float,
	player_dir_x: float,
	active_passive_threats: int = 0,
	passive_threat_xs: Array[float] = [],
) -> int:
	if (
		incursion.threat_controller == null
		or _zone_def.threat_entries.is_empty()
		or _zone_def.target_active_hostiles <= 0
	):
		return 0
	if _elapsed_incursion_sec < maxf(_zone_def.first_hostile_delay_sec, 0.0):
		return 0

	var recycle_margin: float = maxf(_zone_def.recycle_distance_margin_px, offscreen_margin + 32.0)
	var recycle_dist: float = safe_half_w + recycle_margin
	var kept_threats: Array[ThreatState] = []
	var active_hostiles: int = active_passive_threats
	var placed_xs: Array[float] = passive_threat_xs.duplicate()
	for threat: ThreatState in incursion.threat_controller.threats:
		if threat == null:
			continue
		var can_recycle_phase: bool = (
			threat.phase == ThreatState.Phase.PATROL or threat.phase == ThreatState.Phase.COOLDOWN
		)
		var dist_from_cam: float = absf(threat.position.x - camera_x)
		if can_recycle_phase and dist_from_cam > recycle_dist:
			continue
		kept_threats.append(threat)
		if threat.is_hostile and threat.phase != ThreatState.Phase.PASSIVE_PREY:
			active_hostiles += 1
			placed_xs.append(threat.position.x)
	incursion.threat_controller.threats = kept_threats

	var spawned: int = 0
	while active_hostiles < _zone_def.target_active_hostiles:
		var threat_def: EntitySpeciesDefinition = _zone_def.threat_entries[
			_hostile_seq % _zone_def.threat_entries.size()
		]
		if threat_def == null:
			break
		var cfg_raw: RefCounted = threat_def.to_config()
		if not (cfg_raw is EntitySpeciesConfig):
			break
		var cfg: EntitySpeciesConfig = cfg_raw
		var dir_hint: float = player_dir_x
		if absf(dir_hint) <= 0.05:
			dir_hint = 1.0 if (spawned % 2 == 0) else -1.0
		var min_sep: float = maxf(_zone_def.hostile_min_separation_px, 0.0)
		var bounds_pair: Vector2 = _pick_offscreen_interval(
			camera_x, safe_half_w, offscreen_margin, dir_hint
		)
		var candidate_x: float = _rng.randf_range(bounds_pair.x, bounds_pair.y)
		var x_pos: float = _enforce_min_separation(
			candidate_x, placed_xs, min_sep, bounds_pair.x, bounds_pair.y
		)
		if not placed_xs.is_empty():
			var current_dist: float = _min_dist_to(x_pos, placed_xs)
			var opp_pair: Vector2 = _pick_offscreen_interval(
				camera_x, safe_half_w, offscreen_margin, -dir_hint
			)
			var opp_candidate: float = _rng.randf_range(opp_pair.x, opp_pair.y)
			var opp_x: float = _enforce_min_separation(
				opp_candidate, placed_xs, min_sep, opp_pair.x, opp_pair.y
			)
			if current_dist < min_sep or _min_dist_to(opp_x, placed_xs) > current_dist:
				x_pos = opp_x
		placed_xs.append(x_pos)
		var z_pos: float = _depth_lanes_z[(_hostile_seq + 1) % _depth_lanes_z.size()]
		_hostile_seq += 1

		var is_reclassified: bool = (
			cfg.reclassify_at_scale > 0 and incursion.current_scale_level >= cfg.reclassify_at_scale
		)
		if is_reclassified:
			cfg.is_hostile_threat = false
			cfg.threat_kind = EntitySpeciesConfig.ThreatKind.NONE
			cfg.attack_damage_percent = 0.0
			var passive_id: StringName = StringName(
				(
					"passive_%s_%s_%d"
					% [String(_zone_def.zone_id), String(cfg.species_id), _hostile_seq]
				)
			)
			var entity_ground_y: float = (
				clampf(z_pos, _ground_z_min, _ground_z_max)
				if incursion.belt_scroller_hover_altitude > 0.0
				else incursion.airspace_bounds.ground_y
			)
			var p_min_x: float = (
				maxf(_playfield_min_x, x_pos - DEFAULT_PATROL_HALF_SPAN)
				if _horizontal_bounded
				else x_pos - DEFAULT_PATROL_HALF_SPAN
			)
			var p_max_x: float = (
				minf(_playfield_max_x, x_pos + DEFAULT_PATROL_HALF_SPAN)
				if _horizontal_bounded
				else x_pos + DEFAULT_PATROL_HALF_SPAN
			)
			var passive_entity: TerrainEntityState = TerrainEntityState.new()
			passive_entity.reset(
				passive_id,
				cfg,
				Vector2(x_pos, z_pos),
				entity_ground_y,
				p_min_x,
				p_max_x,
				-1.0 if x_pos > camera_x else 1.0
			)
			incursion.abduction_controller.register_entity(passive_entity)
			_passive_threat_entities[passive_id] = _zone_def.zone_id
		else:
			var threat_id: StringName = StringName(
				"threat_%s_%d" % [String(cfg.species_id), _hostile_seq]
			)
			var threat: ThreatState = ThreatState.from_species_config(
				threat_id, cfg, Vector2(x_pos, z_pos), z_pos
			)
			incursion.threat_controller.add_threat(threat)
		active_hostiles += 1
		spawned += 1
	return spawned


func _resolve_scale_2_cat_config() -> EntitySpeciesConfig:
	var candidates: Array[EntitySpeciesDefinition] = []
	if _zone_def != null:
		candidates.append_array(_zone_def.threat_entries)
		candidates.append_array(_zone_def.organic_entries)
	for entry_def: EntitySpeciesDefinition in candidates:
		if entry_def != null and String(entry_def.species_id).begins_with("cat"):
			var cfg_raw: RefCounted = entry_def.to_config()
			if cfg_raw is EntitySpeciesConfig:
				var cfg: EntitySpeciesConfig = cfg_raw
				cfg.is_hostile_threat = false
				cfg.threat_kind = EntitySpeciesConfig.ThreatKind.NONE
				return cfg
	var fallback_res: Resource = load(SCALE_2_CAT_FALLBACK_PATH)
	if fallback_res is EntitySpeciesDefinition:
		var fallback_def: EntitySpeciesDefinition = fallback_res
		var cfg_raw: RefCounted = fallback_def.to_config()
		if cfg_raw is EntitySpeciesConfig:
			var cfg: EntitySpeciesConfig = cfg_raw
			cfg.is_hostile_threat = false
			cfg.threat_kind = EntitySpeciesConfig.ThreatKind.NONE
			return cfg
	return null


func _count_active_organic_prey(incursion: IncursionSession) -> int:
	if incursion == null or incursion.abduction_controller == null:
		return 0
	var count: int = 0
	for entity: TerrainEntityState in incursion.abduction_controller.entities:
		if entity != null and entity.is_active and not entity.is_inorganic():
			count += 1
	return count


func _pick_offscreen_interval(
	camera_x: float,
	visible_half_width: float,
	offscreen_margin: float,
	player_dir_x: float,
) -> Vector2:
	var recycle_margin: float = (
		maxf(_zone_def.recycle_distance_margin_px, offscreen_margin + 32.0)
		if _zone_def != null
		else offscreen_margin + 180.0
	)
	var max_window: float = maxf(recycle_margin - offscreen_margin - 24.0, 24.0)
	var spawn_window: float = minf(OFFSCREEN_SPAWN_WINDOW_PX, max_window)
	var left_max: float = camera_x - visible_half_width - offscreen_margin
	var right_min: float = camera_x + visible_half_width + offscreen_margin
	var left_min: float = (
		maxf(_playfield_min_x, left_max - spawn_window)
		if _horizontal_bounded
		else left_max - spawn_window
	)
	var right_max: float = (
		minf(_playfield_max_x, right_min + spawn_window)
		if _horizontal_bounded
		else right_min + spawn_window
	)
	var left_valid: bool = (not _horizontal_bounded) or (left_max - _playfield_min_x >= 10.0)
	var right_valid: bool = (not _horizontal_bounded) or (_playfield_max_x - right_min >= 10.0)

	if left_valid and right_valid:
		if player_dir_x > 0.05:
			return Vector2(right_min, right_max)
		if player_dir_x < -0.05:
			return Vector2(left_min, left_max)
		return Vector2(right_min, right_max) if _rng.randf() >= 0.5 else Vector2(left_min, left_max)
	if right_valid:
		return Vector2(right_min, right_max)
	if left_valid:
		return Vector2(left_min, left_max)
	var far_x: float = (
		_playfield_max_x
		if absf(_playfield_max_x - camera_x) >= absf(_playfield_min_x - camera_x)
		else _playfield_min_x
	)
	return Vector2(far_x, far_x)


func _spawn_cluster(
	incursion: IncursionSession,
	center_x: float,
	group_size: int,
	clamp_min_x: float,
	clamp_max_x: float,
) -> int:
	var species_def: EntitySpeciesDefinition = _pick_weighted_species()
	if species_def == null:
		return 0
	var cfg: EntitySpeciesConfig = species_def.to_config() as EntitySpeciesConfig
	if cfg == null:
		return 0
	cfg.patrol_speed = maxf(cfg.patrol_speed * maxf(_zone_def.prey_speed_multiplier, 0.1), 0.0)

	var radius: float = maxf(_zone_def.cluster_radius_px, 16.0)
	var min_sep: float = maxf(_zone_def.cluster_min_separation_px, 0.0)
	var group_dir: float = 1.0 if _rng.randf() >= 0.5 else -1.0
	var placed_xs: Array[float] = []
	var spawned: int = 0
	for i: int in range(group_size):
		_spawn_seq += 1
		var candidate_x: float = clampf(
			center_x + _rng.randf_range(-radius, radius), clamp_min_x, clamp_max_x
		)
		if _horizontal_bounded:
			candidate_x = clampf(candidate_x, _playfield_min_x, _playfield_max_x)
		var x_pos: float = _enforce_min_separation(
			candidate_x, placed_xs, min_sep, clamp_min_x, clamp_max_x
		)
		placed_xs.append(x_pos)
		var lane_idx: int = (_spawn_seq + i) % _depth_lanes_z.size()
		var z_pos: float = _depth_lanes_z[lane_idx]
		var entity_id: StringName = StringName(
			"prey_%s_%s_%d" % [String(_zone_def.zone_id), String(cfg.species_id), _spawn_seq]
		)
		var min_x: float = (
			maxf(_playfield_min_x, x_pos - DEFAULT_PATROL_HALF_SPAN)
			if _horizontal_bounded
			else x_pos - DEFAULT_PATROL_HALF_SPAN
		)
		var max_x: float = (
			minf(_playfield_max_x, x_pos + DEFAULT_PATROL_HALF_SPAN)
			if _horizontal_bounded
			else x_pos + DEFAULT_PATROL_HALF_SPAN
		)
		var entity: TerrainEntityState = TerrainEntityState.new()
		var entity_ground_y: float = (
			clampf(z_pos, _ground_z_min, _ground_z_max)
			if incursion.belt_scroller_hover_altitude > 0.0
			else incursion.airspace_bounds.ground_y
		)
		entity.reset(
			entity_id, cfg, Vector2(x_pos, z_pos), entity_ground_y, min_x, max_x, group_dir
		)
		incursion.abduction_controller.register_entity(entity)
		_entity_zones[entity_id] = _zone_def.zone_id
		spawned += 1
	return spawned


func _enforce_min_separation(
	initial_x: float,
	placed_xs: Array[float],
	min_sep: float,
	clamp_min_x: float,
	clamp_max_x: float,
) -> float:
	if min_sep <= 0.0 or placed_xs.is_empty():
		return initial_x
	var lo: float = maxf(clamp_min_x, _playfield_min_x) if _horizontal_bounded else clamp_min_x
	var hi: float = minf(clamp_max_x, _playfield_max_x) if _horizontal_bounded else clamp_max_x
	var best_x: float = clampf(initial_x, lo, hi)
	var best_dist: float = _min_dist_to(best_x, placed_xs)
	if best_dist >= min_sep:
		return best_x
	for attempt: int in range(8):
		var step_dir: float = 1.0 if attempt % 2 == 0 else -1.0
		var offset: float = float((attempt / 2) + 1) * min_sep * step_dir
		var trial_x: float = clampf(initial_x + offset, lo, hi)
		var trial_dist: float = _min_dist_to(trial_x, placed_xs)
		if trial_dist >= min_sep:
			return trial_x
		if trial_dist > best_dist:
			best_dist = trial_dist
			best_x = trial_x
	return best_x


func _min_dist_to(x_val: float, xs: Array[float]) -> float:
	var min_d: float = INF
	for other_x: float in xs:
		var d: float = absf(x_val - other_x)
		if d < min_d:
			min_d = d
	return min_d


func _pick_weighted_species() -> EntitySpeciesDefinition:
	var valid: Array[EntitySpeciesDefinition] = []
	var weights: Array[float] = []
	var total_weight: float = 0.0
	for i: int in range(_zone_def.organic_entries.size()):
		var entry: EntitySpeciesDefinition = _zone_def.organic_entries[i]
		if entry == null:
			continue
		var w: float = 1.0
		if i < _zone_def.prey_spawn_weights.size():
			w = maxf(_zone_def.prey_spawn_weights[i], 0.01)
		valid.append(entry)
		weights.append(w)
		total_weight += w
	if valid.is_empty():
		return null
	var roll: float = _rng.randf() * total_weight
	var acc: float = 0.0
	for i: int in range(valid.size()):
		acc += weights[i]
		if roll <= acc:
			return valid[i]
	return valid[valid.size() - 1]
