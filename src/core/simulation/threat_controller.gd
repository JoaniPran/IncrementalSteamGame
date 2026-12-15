class_name ThreatController
extends RefCounted

const MAX_SUBSTEP_DT: float = 1.0 / 120.0
const DEFAULT_GRAVITY: float = 980.0
const DEFAULT_PATROL_MIN_X: float = 0.0
const DEFAULT_PATROL_MAX_X: float = 1280.0
const CAT_TRIGGER_RANGE_X: float = 260.0
const CAT_TELEGRAPH_DURATION: float = 0.5
const CAT_COOLDOWN_DURATION: float = 1.2
const CAT_MAX_LEAP_VX: float = 360.0
const FARMER_TRIGGER_RANGE_X: float = 380.0
const FARMER_TELEGRAPH_DURATION: float = 0.65
const FARMER_COOLDOWN_DURATION: float = 1.6
const FARMER_PELLET_COUNT: int = 3
const FARMER_PELLET_SPEED: float = 420.0
const FARMER_PELLET_SPREAD_RAD: float = 0.28
const FARMER_PELLET_LIFETIME: float = 2.0

var threats: Array[ThreatState] = []
var projectiles: Array[ProjectileState] = []
var patrol_min_x: float = DEFAULT_PATROL_MIN_X
var patrol_max_x: float = DEFAULT_PATROL_MAX_X
var gravity: float = DEFAULT_GRAVITY
var _next_projectile_seq: int = 0


func add_threat(threat: ThreatState) -> void:
	if threat == null:
		return
	threat.sanitize()
	threats.append(threat)


func add_projectile(projectile: ProjectileState) -> void:
	if projectile == null:
		return
	projectile.sanitize()
	if projectile.is_active:
		projectiles.append(projectile)


func clear_all() -> void:
	threats.clear()
	projectiles.clear()
	_next_projectile_seq = 0


func reclassify_for_scale(
	current_scale: int, events: ThreatFrameEvents = null
) -> Array[ThreatState]:
	var reclassified: Array[ThreatState] = []
	for threat: ThreatState in threats:
		if threat == null or not threat.is_hostile:
			continue
		if threat.reclassify_at_scale > 0 and current_scale >= threat.reclassify_at_scale:
			threat.reclassify_to_passive()
			reclassified.append(threat)
			if events != null:
				var species_id: StringName = (
					threat.species_config.species_id if threat.species_config != null else &""
				)
				(
					events
					. reclassified_passive
					. append(
						{
							"threat_id": threat.threat_id,
							"species_id": species_id,
							"position": threat.position,
						}
					)
				)
	return reclassified


func step(
	dt: float, ufo_pos: Vector2, ufo_radius: float, current_scale: int, is_paused: bool
) -> ThreatFrameEvents:
	var events: ThreatFrameEvents = ThreatFrameEvents.new()
	if is_paused:
		return events
	if is_nan(dt) or is_inf(dt) or dt <= 0.0:
		return events

	@warning_ignore("return_value_discarded")
	reclassify_for_scale(current_scale, events)

	var remaining: float = minf(dt, SimulationEngine.MAX_FRAME_DELTA)
	var safe_radius: float = maxf(ufo_radius, 0.0)
	while remaining > 0.0:
		var sub_dt: float = minf(remaining, MAX_SUBSTEP_DT)
		remaining -= sub_dt
		_step_threats(sub_dt, ufo_pos, safe_radius, events)
		_step_projectiles(sub_dt, ufo_pos, safe_radius, events)

	_prune_inactive_projectiles()
	return events


func _step_threats(
	sub_dt: float, ufo_pos: Vector2, ufo_radius: float, events: ThreatFrameEvents
) -> void:
	for threat: ThreatState in threats:
		if threat == null:
			continue
		if threat.phase == ThreatState.Phase.PASSIVE_PREY:
			_step_passive_fall(threat, sub_dt)
			continue
		match threat.phase:
			ThreatState.Phase.PATROL:
				_step_patrol(threat, sub_dt, ufo_pos, events)
			ThreatState.Phase.TELEGRAPH:
				_step_telegraph(threat, sub_dt, ufo_pos, events)
			ThreatState.Phase.ATTACKING:
				_step_attacking(threat, sub_dt, ufo_pos, ufo_radius, events)
			ThreatState.Phase.COOLDOWN:
				threat.phase_timer = maxf(threat.phase_timer - sub_dt, 0.0)
				if threat.phase_timer <= 0.0:
					threat.phase = ThreatState.Phase.PATROL


func _step_patrol(
	threat: ThreatState, sub_dt: float, ufo_pos: Vector2, events: ThreatFrameEvents
) -> void:
	var speed: float = threat.species_config.patrol_speed if threat.species_config != null else 48.0
	threat.position.x += threat.patrol_direction * speed * sub_dt
	if threat.position.x < patrol_min_x:
		threat.position.x = patrol_min_x
		threat.patrol_direction = 1.0
	elif threat.position.x > patrol_max_x:
		threat.position.x = patrol_max_x
		threat.patrol_direction = -1.0
	threat.position.y = threat.ground_y
	if threat.is_hostile:
		if (
			threat.threat_kind == EntitySpeciesConfig.ThreatKind.LEAPER
			and absf(ufo_pos.x - threat.position.x) <= CAT_TRIGGER_RANGE_X
		):
			threat.phase = ThreatState.Phase.TELEGRAPH
			threat.phase_timer = CAT_TELEGRAPH_DURATION
			threat.velocity = Vector2.ZERO
			(
				events
				. telegraph_started
				. append(
					{
						"threat_id": threat.threat_id,
						"threat_kind": threat.threat_kind,
						"position": threat.position,
					}
				)
			)
		elif (
			threat.threat_kind == EntitySpeciesConfig.ThreatKind.RANGED_BURST
			and absf(ufo_pos.x - threat.position.x) <= FARMER_TRIGGER_RANGE_X
		):
			threat.phase = ThreatState.Phase.TELEGRAPH
			threat.phase_timer = FARMER_TELEGRAPH_DURATION
			threat.velocity = Vector2.ZERO
			(
				events
				. telegraph_started
				. append(
					{
						"threat_id": threat.threat_id,
						"threat_kind": threat.threat_kind,
						"position": threat.position,
					}
				)
			)


func _step_telegraph(
	threat: ThreatState, sub_dt: float, ufo_pos: Vector2, events: ThreatFrameEvents
) -> void:
	threat.phase_timer = maxf(threat.phase_timer - sub_dt, 0.0)
	if threat.phase_timer > 0.0 or not threat.is_hostile:
		return
	if threat.threat_kind == EntitySpeciesConfig.ThreatKind.LEAPER:
		var dy: float = maxf(threat.ground_y - ufo_pos.y, 80.0)
		var vy: float = -sqrt(2.0 * gravity * (dy + 32.0))
		var time_to_apex: float = maxf(-vy / gravity, 0.25)
		var vx: float = clampf(
			(ufo_pos.x - threat.position.x) / time_to_apex, -CAT_MAX_LEAP_VX, CAT_MAX_LEAP_VX
		)
		threat.velocity = Vector2(vx, vy)
		threat.has_hit_ufo_this_attack = false
		threat.phase = ThreatState.Phase.ATTACKING
		(
			events
			. attack_launched
			. append(
				{
					"threat_id": threat.threat_id,
					"threat_kind": threat.threat_kind,
					"position": threat.position,
				}
			)
		)
	elif threat.threat_kind == EntitySpeciesConfig.ThreatKind.RANGED_BURST:
		_fire_farmer_pellet_burst(threat, ufo_pos, events)
		threat.phase = ThreatState.Phase.COOLDOWN
		threat.phase_timer = FARMER_COOLDOWN_DURATION


func _fire_farmer_pellet_burst(
	threat: ThreatState, ufo_pos: Vector2, events: ThreatFrameEvents
) -> void:
	var aim_vec: Vector2 = ufo_pos - threat.position
	if aim_vec.y >= -20.0:
		aim_vec.y = -120.0
	var base_angle: float = aim_vec.normalized().angle()
	var count: int = maxi(FARMER_PELLET_COUNT, 1)
	for i: int in range(count):
		var t: float = 0.0 if count == 1 else (float(i) / float(count - 1)) * 2.0 - 1.0
		var angle: float = base_angle + t * FARMER_PELLET_SPREAD_RAD
		var vel: Vector2 = Vector2(cos(angle), sin(angle)) * FARMER_PELLET_SPEED
		if vel.y >= -10.0:
			vel.y = -absf(FARMER_PELLET_SPEED * 0.5)
		_next_projectile_seq += 1
		var proj: ProjectileState = ProjectileState.new()
		proj.projectile_id = StringName("%s_pellet_%d" % [threat.threat_id, _next_projectile_seq])
		proj.position = threat.position
		proj.velocity = vel
		proj.damage_percent = threat.attack_damage_percent
		proj.remaining_lifetime = FARMER_PELLET_LIFETIME
		proj.is_active = true
		add_projectile(proj)
		(
			events
			. projectiles_spawned
			. append(
				{
					"projectile_id": proj.projectile_id,
					"position": proj.position,
					"velocity": proj.velocity,
				}
			)
		)
	(
		events
		. attack_launched
		. append(
			{
				"threat_id": threat.threat_id,
				"threat_kind": threat.threat_kind,
				"position": threat.position,
			}
		)
	)


func _step_passive_fall(threat: ThreatState, sub_dt: float) -> void:
	if threat.position.y < threat.ground_y:
		threat.velocity.y += gravity * sub_dt
		threat.position += threat.velocity * sub_dt
		if threat.position.y >= threat.ground_y:
			threat.position.y = threat.ground_y
			threat.velocity = Vector2.ZERO


func _step_attacking(
	threat: ThreatState,
	sub_dt: float,
	ufo_pos: Vector2,
	ufo_radius: float,
	events: ThreatFrameEvents
) -> void:
	threat.velocity.y += gravity * sub_dt
	threat.position += threat.velocity * sub_dt
	if not threat.has_hit_ufo_this_attack and threat.position.distance_to(ufo_pos) <= ufo_radius:
		threat.has_hit_ufo_this_attack = true
		(
			events
			. ufo_hits
			. append(
				{
					"source_id": threat.threat_id,
					"damage_percent": threat.attack_damage_percent,
					"position": threat.position,
				}
			)
		)
	if threat.position.y >= threat.ground_y:
		threat.position.y = threat.ground_y
		threat.velocity = Vector2.ZERO
		threat.has_hit_ufo_this_attack = false
		threat.phase = ThreatState.Phase.COOLDOWN
		threat.phase_timer = CAT_COOLDOWN_DURATION


func _step_projectiles(
	sub_dt: float, ufo_pos: Vector2, ufo_radius: float, events: ThreatFrameEvents
) -> void:
	for proj: ProjectileState in projectiles:
		if proj == null or not proj.is_active:
			continue
		proj.position += proj.velocity * sub_dt
		proj.remaining_lifetime = maxf(proj.remaining_lifetime - sub_dt, 0.0)
		if proj.position.distance_to(ufo_pos) <= ufo_radius:
			proj.deactivate()
			(
				events
				. ufo_hits
				. append(
					{
						"source_id": proj.projectile_id,
						"damage_percent": proj.damage_percent,
						"position": proj.position,
					}
				)
			)
		elif proj.remaining_lifetime <= 0.0:
			proj.deactivate()


func _prune_inactive_projectiles() -> void:
	var active: Array[ProjectileState] = []
	for proj: ProjectileState in projectiles:
		if proj != null and proj.is_active:
			active.append(proj)
	projectiles = active
