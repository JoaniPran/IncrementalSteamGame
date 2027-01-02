class_name IncursionSession
extends RefCounted

enum FinishReason { AGOTAMIENTO_ANTIMATERIA = 0, ABORTO_EMERGENCIA = 1 }

const ZONE_1_ID: StringName = &"zone_1_micro_garden"
const ZONE_1_FRAMING_SCALE: float = 1.0
const ZONE_1_MAX_ANTIMATTER_SECONDS: float = 20.0
const ZONE_1_UFO_INTEGRITY_PERCENT: float = 100.0
const ZONE_1_UFO_SPAWN_ANCHOR: Vector2 = Vector2(960.0, 140.0)
const RETREAT_DURATION_SECONDS: float = 1.5
const DEFAULT_UFO_HIT_RADIUS: float = 52.0

var zone_id: StringName = ZONE_1_ID
var framing_scale: float = ZONE_1_FRAMING_SCALE
var belt_scroller_hover_altitude: float = 0.0
var ground_z_min: float = 560.0
var ground_z_max: float = 960.0
var antimatter: AntimatterReserve = null
var ufo_integrity_percent: float = ZONE_1_UFO_INTEGRITY_PERCENT
var ufo_spawn_anchor: Vector2 = ZONE_1_UFO_SPAWN_ANCHOR
var tractor_beam_active: bool = false
var pending_biomass: BigNumber = null
var pending_scrap: BigNumber = null
var is_finished: bool = false
var is_paused: bool = false
var finish_reason: FinishReason = FinishReason.AGOTAMIENTO_ANTIMATERIA
var is_retreating: bool = false
var is_invulnerable: bool = false
var retreat_progress: float = 0.0
var airspace_bounds: SafeAirspaceBounds = null
var flight_state: UfoFlightState = null
var beam_state: TractorBeamState = null
var abduction_controller: AbductionLoopController = null
var last_abduction_events: AbductionFrameEvents = null
var threat_controller: ThreatController = null
var last_threat_events: ThreatFrameEvents = null
var inorganic_spawn_controller: InorganicSpawnController = null
var pending_inorganic_spawns: int = 0
var scale_transition: ScaleEvolutionTransition = null
var scale_progression_config: ScaleProgressionConfig = null
var current_scale_level: int = GameState.MIN_SCALE_LEVEL
var base_scrap_floor: BigNumber = null
var beam_width_level: int = 0
var visible_world_width: float = 0.0


func _init(
	p_zone_id: StringName = ZONE_1_ID,
	p_framing_scale: float = ZONE_1_FRAMING_SCALE,
	p_max_antimatter_seconds: float = ZONE_1_MAX_ANTIMATTER_SECONDS,
	p_ufo_spawn_anchor: Vector2 = ZONE_1_UFO_SPAWN_ANCHOR
) -> void:
	zone_id = p_zone_id if not String(p_zone_id).is_empty() else ZONE_1_ID
	framing_scale = p_framing_scale if p_framing_scale > 0.0 else ZONE_1_FRAMING_SCALE
	var sanitized_max_seconds: float = (
		p_max_antimatter_seconds
		if (
			p_max_antimatter_seconds > 0.0
			and not is_nan(p_max_antimatter_seconds)
			and not is_inf(p_max_antimatter_seconds)
		)
		else ZONE_1_MAX_ANTIMATTER_SECONDS
	)
	antimatter = AntimatterReserve.new(BigNumber.from_non_negative(sanitized_max_seconds))
	ufo_integrity_percent = ZONE_1_UFO_INTEGRITY_PERCENT
	ufo_spawn_anchor = p_ufo_spawn_anchor
	tractor_beam_active = false
	pending_biomass = BigNumber.zero()
	pending_scrap = BigNumber.zero()
	is_finished = false
	is_paused = false
	airspace_bounds = SafeAirspaceBounds.new()
	flight_state = UfoFlightState.new(ufo_spawn_anchor)
	flight_state.set_framing_scale(framing_scale)
	flight_state.set_scale_altitude(current_scale_level, true)
	beam_state = TractorBeamState.new()
	abduction_controller = AbductionLoopController.new()
	last_abduction_events = AbductionFrameEvents.new()
	threat_controller = ThreatController.new()
	last_threat_events = ThreatFrameEvents.new()
	inorganic_spawn_controller = InorganicSpawnController.new()
	inorganic_spawn_controller.zone_id = zone_id
	pending_inorganic_spawns = 0
	scale_transition = ScaleEvolutionTransition.new()
	scale_progression_config = ScaleProgressionConfig.new()
	current_scale_level = GameState.MIN_SCALE_LEVEL
	base_scrap_floor = BigNumber.zero()


static func create_zone_1() -> IncursionSession:
	return IncursionSession.new(
		ZONE_1_ID, ZONE_1_FRAMING_SCALE, ZONE_1_MAX_ANTIMATTER_SECONDS, ZONE_1_UFO_SPAWN_ANCHOR
	)


func apply_antimatter_tick(dt: float) -> void:
	if is_finished or dt <= 0.0 or is_nan(dt) or is_inf(dt):
		return
	@warning_ignore("return_value_discarded")
	antimatter.apply_drain(dt)
	if antimatter.is_depleted():
		finish(FinishReason.AGOTAMIENTO_ANTIMATERIA)


func set_ufo_integrity(percent: float) -> void:
	if is_nan(percent) or is_inf(percent):
		return
	ufo_integrity_percent = clampf(percent, 0.0, 100.0)
	if ufo_integrity_percent <= 0.0:
		@warning_ignore("return_value_discarded")
		beam_state.force_off()
		tractor_beam_active = false


func apply_threat_hit(damage_percent: float) -> Dictionary:
	if is_finished or is_invulnerable:
		return {
			"applied": false,
			"damage_percent": 0.0,
			"new_integrity_percent": ufo_integrity_percent,
			"lost_biomass": BigNumber.zero(),
			"lost_scrap": BigNumber.zero(),
			"triggered_abort": false,
		}
	var safe_damage: float = (
		0.0
		if (is_nan(damage_percent) or is_inf(damage_percent) or damage_percent < 0.0)
		else damage_percent
	)
	ufo_integrity_percent = clampf(ufo_integrity_percent - safe_damage, 0.0, 100.0)
	var discount_fraction: float = 0.25
	if abduction_controller != null:
		abduction_controller.manual_streak = 0
		if abduction_controller.params != null:
			discount_fraction = clampf(
				abduction_controller.params.hit_loot_discount_fraction, 0.0, 1.0
			)
	var lost_biomass: BigNumber = (
		pending_biomass.mul_scalar(discount_fraction)
		if pending_biomass != null
		else BigNumber.zero()
	)
	var lost_scrap: BigNumber = (
		pending_scrap.mul_scalar(discount_fraction) if pending_scrap != null else BigNumber.zero()
	)
	if pending_biomass != null:
		pending_biomass = pending_biomass.sub_clamped(lost_biomass)
	if pending_scrap != null:
		pending_scrap = pending_scrap.sub_clamped(lost_scrap)
	var triggered_abort: bool = false
	if ufo_integrity_percent <= 0.0:
		triggered_abort = true
		finish(FinishReason.ABORTO_EMERGENCIA)
	return {
		"applied": true,
		"damage_percent": safe_damage,
		"new_integrity_percent": ufo_integrity_percent,
		"lost_biomass": lost_biomass,
		"lost_scrap": lost_scrap,
		"triggered_abort": triggered_abort,
	}


func set_paused(paused: bool) -> Array[StringName]:
	is_paused = paused
	antimatter.set_paused(paused)
	var released: Array[StringName] = []
	if is_paused:
		# US 5.1.2: freeze flight, cone geometry, beam phase, and ABDUCTING entities
		# without calling force_off() or cancelling captures; stop active vocal/tension audio.
		last_abduction_events = abduction_controller.stop_all_vocals()
	return released


func set_beam_width_level(level: int, p_visible_world_width: float = 0.0) -> void:
	beam_width_level = clampi(level, 0, MothershipUpgradeEffects.BEAM_WIDTH_MAX_LEVEL)
	if (
		not is_nan(p_visible_world_width)
		and not is_inf(p_visible_world_width)
		and p_visible_world_width > 0.0
	):
		visible_world_width = p_visible_world_width
	if abduction_controller != null and abduction_controller.params != null:
		abduction_controller.params.beam_width_level = beam_width_level
		abduction_controller.params.beam_width_factor = MothershipUpgradeEffects.beam_width_factor(
			beam_width_level
		)
		abduction_controller.params.max_simultaneous_targets = (
			MothershipUpgradeEffects.beam_max_simultaneous_targets(beam_width_level)
		)
	var factors: ScaleEvolutionTransition.ScaleFactors = (
		scale_transition.current_factors
		if (scale_transition != null and scale_transition.current_factors != null)
		else ScaleEvolutionTransition.ScaleFactors.from_config(
			(
				scale_progression_config
				if scale_progression_config != null
				else ScaleProgressionConfig.new()
			),
			current_scale_level
		)
	)
	_sync_scale_factors_to_domain(factors)


func set_ufo_tilt_angle(angle_rad: float) -> void:
	flight_state.set_tilt_angle(angle_rad)


func set_framing_scale(scale: float) -> void:
	if is_nan(scale) or is_inf(scale) or scale <= 0.0:
		return
	framing_scale = scale
	flight_state.set_framing_scale(scale)
	airspace_bounds = SafeAirspaceBounds.from_viewport(
		Vector2(1920.0, 1080.0),
		scale,
		airspace_bounds.ground_y,
		SafeAirspaceBounds.DEFAULT_HORIZONTAL_MARGIN,
		SafeAirspaceBounds.DEFAULT_TOP_MARGIN,
		SafeAirspaceBounds.DEFAULT_MIN_ALTITUDE_ABOVE_GROUND,
		airspace_bounds.horizontal_bounded
	)
	flight_state.position = airspace_bounds.clamp_position(flight_state.position)


func step_frame(
	dt: float, mouse_world_pos: Vector2, keyboard_dir: Vector2, beam_held: bool
) -> Array[StringName]:
	var safe_dt: float = (
		0.0
		if (is_nan(dt) or is_inf(dt) or dt < 0.0)
		else minf(dt, SimulationEngine.MAX_FRAME_DELTA)
	)
	var blocked: bool = (
		is_finished or is_paused or antimatter.is_depleted() or ufo_integrity_percent <= 0.0
	)
	if is_paused:
		# G3: freeze flight, velocity, and tilt exactly — do NOT zero velocity.
		pass
	elif is_finished:
		# G4: retreat — zero velocity and level hull tilt toward 0 without moving position.
		flight_state.velocity = Vector2.ZERO
		flight_state.step_tilt_leveling(safe_dt)
	elif blocked:
		# Depleted antimatter or zero integrity: block flight (velocity 0, no physics).
		flight_state.velocity = Vector2.ZERO
	else:
		var is_abducting: bool = abduction_controller.has_active_abduction()
		flight_state.speed_multiplier = (
			abduction_controller.params.abduction_speed_multiplier if is_abducting else 1.0
		)
		var prev_alt_y: float = (
			flight_state.current_altitude_offset_y if flight_state != null else 0.0
		)
		flight_state.step(safe_dt, mouse_world_pos, keyboard_dir, airspace_bounds)
		var alt_delta_y: float = (
			flight_state.current_altitude_offset_y - prev_alt_y if flight_state != null else 0.0
		)
		if belt_scroller_hover_altitude > 0.0:
			belt_scroller_hover_altitude -= alt_delta_y
	var effective_ground_y: float = (
		clampf(flight_state.position.y + belt_scroller_hover_altitude, ground_z_min, ground_z_max)
		if belt_scroller_hover_altitude > 0.0
		else airspace_bounds.ground_y
	)
	var released: Array[StringName] = beam_state.step(
		safe_dt,
		beam_held,
		blocked,
		flight_state.position,
		flight_state.tilt_angle_rad,
		effective_ground_y,
		is_paused
	)
	tractor_beam_active = beam_state.is_suction_enabled()
	last_abduction_events = abduction_controller.step(
		safe_dt, flight_state.position, beam_state, is_paused
	)
	if threat_controller != null and not is_finished:
		last_threat_events = threat_controller.step(
			safe_dt, flight_state.position, DEFAULT_UFO_HIT_RADIUS, current_scale_level, is_paused
		)
		_convert_reclassified_threats_to_prey()
	else:
		last_threat_events = ThreatFrameEvents.new()
	if inorganic_spawn_controller != null:
		var spawned: int = inorganic_spawn_controller.step(safe_dt, is_paused, not is_finished)
		if spawned > 0:
			pending_inorganic_spawns += spawned
	if is_finished:
		# After finish(), only the controller-driven ABDUCTING -> FREE_FALL release
		# matters: the beam stays force_off and no loot may be credited.
		_append_released_ids(released, last_abduction_events.released_entity_ids)
		return released
	for captured: Dictionary in last_abduction_events.captured_events:
		var raw_reward: Variant = captured.get("reward", null)
		if raw_reward is BigNumber:
			var reward: BigNumber = raw_reward
			var is_inorganic_val: Variant = captured.get("is_inorganic", false)
			if is_inorganic_val is bool and is_inorganic_val:
				add_pending_loot(null, reward)
				notify_inorganic_processed()
			else:
				add_pending_loot(reward, null)
	_append_released_ids(released, last_abduction_events.released_entity_ids)
	return released


func _append_released_ids(released: Array[StringName], entity_ids: Array[StringName]) -> void:
	for rel_id: StringName in entity_ids:
		if not released.has(rel_id):
			released.append(rel_id)


func get_last_abduction_events() -> AbductionFrameEvents:
	return last_abduction_events


func get_last_threat_events() -> ThreatFrameEvents:
	return last_threat_events


func on_scale_level_changed(new_scale: int) -> Array[ThreatState]:
	if flight_state != null:
		flight_state.set_scale_altitude(new_scale, false)
	var active_factors: ScaleEvolutionTransition.ScaleFactors = null
	if (
		scale_transition != null
		and scale_transition.is_active
		and scale_transition.current_factors != null
	):
		active_factors = scale_transition.current_factors
	else:
		var cfg: ScaleProgressionConfig = (
			scale_progression_config
			if scale_progression_config != null
			else ScaleProgressionConfig.new()
		)
		active_factors = ScaleEvolutionTransition.ScaleFactors.from_config(cfg, new_scale)
	_sync_scale_factors_to_domain(active_factors)
	if threat_controller == null:
		return []
	var reclassified: Array[ThreatState] = threat_controller.reclassify_for_scale(
		new_scale, last_threat_events
	)
	_convert_reclassified_threats_to_prey()
	return reclassified


func _convert_reclassified_threats_to_prey() -> void:
	if threat_controller == null or abduction_controller == null:
		return
	var remaining: Array[ThreatState] = []
	for threat: ThreatState in threat_controller.threats:
		if threat == null:
			continue
		if threat.phase == ThreatState.Phase.PASSIVE_PREY and not threat.is_hostile:
			_register_passive_threat_as_prey(threat)
		else:
			remaining.append(threat)
	threat_controller.threats = remaining


func _register_passive_threat_as_prey(threat: ThreatState) -> void:
	var passive_cfg: EntitySpeciesConfig = _build_passive_species_config(threat.species_config)
	var entity: TerrainEntityState = TerrainEntityState.new()
	var min_x: float = threat_controller.patrol_min_x if threat_controller != null else 0.0
	var max_x: float = threat_controller.patrol_max_x if threat_controller != null else 1280.0
	entity.reset(
		threat.threat_id,
		passive_cfg,
		threat.position,
		threat.ground_y,
		min_x,
		max_x,
		threat.patrol_direction
	)
	if entity.position.y < entity.ground_y:
		entity.cycle_state = TerrainEntityState.CycleState.FREE_FALL
	abduction_controller.register_entity(entity)


static func _build_passive_species_config(src: EntitySpeciesConfig) -> EntitySpeciesConfig:
	var cfg: EntitySpeciesConfig = EntitySpeciesConfig.new()
	if src != null:
		cfg.species_id = src.species_id
		cfg.species_category = src.species_category
		cfg.kind = src.kind
		cfg.mass_category = src.mass_category
		cfg.scale_tier = src.scale_tier
		cfg.is_organic = src.is_organic
		cfg.base_biomass = src.base_biomass
		cfg.scrap_base = src.scrap_base
		cfg.effective_mass = src.effective_mass
		cfg.is_static_ground = src.is_static_ground
		cfg.size_multiplier = src.size_multiplier
		cfg.weight_ratio = src.weight_ratio
		cfg.resistance_factor = src.resistance_factor
		cfg.patrol_speed = src.patrol_speed
		cfg.visual_size = src.visual_size
		cfg.display_color = src.display_color
		cfg.emerges_from_terrain = src.emerges_from_terrain
		cfg.lift_vocal_id = src.lift_vocal_id
		cfg.reclassify_at_scale = src.reclassify_at_scale
	cfg.is_hostile_threat = false
	cfg.threat_kind = EntitySpeciesConfig.ThreatKind.NONE
	cfg.attack_damage_percent = 0.0
	cfg.sanitize()
	return cfg


func configure_inorganic_spawner(catalog: InorganicZoneCatalog) -> void:
	inorganic_spawn_controller = InorganicSpawnController.from_catalog(catalog)
	pending_inorganic_spawns = 0


func notify_inorganic_processed() -> void:
	if inorganic_spawn_controller != null:
		inorganic_spawn_controller.on_inorganic_processed()


func consume_pending_inorganic_spawns() -> int:
	var count: int = pending_inorganic_spawns
	pending_inorganic_spawns = 0
	return count


func set_tractor_beam_active(active: bool) -> void:
	if is_finished:
		tractor_beam_active = false
		return
	tractor_beam_active = active


func add_pending_loot(biomass_delta: BigNumber, scrap_delta: BigNumber) -> void:
	if is_finished:
		return
	if biomass_delta != null:
		pending_biomass = pending_biomass.add(biomass_delta)
	if scrap_delta != null:
		pending_scrap = pending_scrap.add(scrap_delta)
		@warning_ignore("return_value_discarded")
		_evaluate_scale_progression()


func configure_scale_progression(
	p_scale_level: int, p_irreversible_floor: BigNumber, p_config: ScaleProgressionConfig = null
) -> void:
	current_scale_level = clampi(
		p_scale_level, GameState.MIN_SCALE_LEVEL, GameState.MAX_SCALE_LEVEL
	)
	base_scrap_floor = (
		p_irreversible_floor.add(BigNumber.zero())
		if p_irreversible_floor != null
		else BigNumber.zero()
	)
	if p_config != null:
		scale_progression_config = p_config
	if scale_transition != null:
		scale_transition.snap_to_scale(current_scale_level, scale_progression_config)
		if scale_transition.current_factors != null:
			_sync_scale_factors_to_domain(scale_transition.current_factors)
	if flight_state != null:
		flight_state.set_scale_altitude(current_scale_level, true)


func get_effective_scrap() -> BigNumber:
	var floor_val: BigNumber = base_scrap_floor if base_scrap_floor != null else BigNumber.zero()
	var pending: BigNumber = pending_scrap if pending_scrap != null else BigNumber.zero()
	return floor_val.add(pending)


func step_scale_transition(delta: float) -> bool:
	if scale_transition != null:
		var was_active: bool = scale_transition.is_active
		var completed: bool = scale_transition.step(delta, is_paused)
		if (
			(was_active or scale_transition.is_active or completed)
			and scale_transition.current_factors != null
		):
			_sync_scale_factors_to_domain(scale_transition.current_factors)
		return completed
	return false


func _sync_scale_factors_to_domain(factors: ScaleEvolutionTransition.ScaleFactors) -> void:
	if factors == null:
		return
	set_framing_scale(factors.framing_scale)
	if beam_state != null:
		var min_y: float = airspace_bounds.min_y if airspace_bounds != null else 80.0
		var ground_y: float = airspace_bounds.ground_y if airspace_bounds != null else 820.0
		var upgrade_mult: float = MothershipUpgradeEffects.beam_width_factor(beam_width_level)
		var z_span: float = maxf(ground_z_max - ground_z_min, 0.0)
		beam_state.apply_scale_factors(
			factors.ufo_visual_scale,
			factors.beam_width_mult,
			factors.framing_scale,
			upgrade_mult,
			TractorBeamState.DEFAULT_TOP_WIDTH,
			min_y,
			ground_y,
			visible_world_width,
			z_span
		)


## Synchronizes mid-round scale progression to GameState so the next zone is
## unlocked for future deployments without mutating upgrade_levels or active_zone.
func sync_scale_unlock_to_game_state(game_state: GameState) -> void:
	if game_state == null:
		return
	var clamped_scale: int = clampi(
		current_scale_level, GameState.MIN_SCALE_LEVEL, GameState.MAX_SCALE_LEVEL
	)
	if clamped_scale > game_state.scale_level:
		game_state.scale_level = clamped_scale


func _evaluate_scale_progression() -> int:
	if scale_progression_config == null or current_scale_level >= GameState.MAX_SCALE_LEVEL:
		return current_scale_level
	var max_scale: int = mini(ScaleProgressionConfig.MAX_SCALE, GameState.MAX_SCALE_LEVEL)
	var target: int = scale_progression_config.resolve_target_scale(
		current_scale_level, get_effective_scrap(), max_scale
	)
	if target > current_scale_level:
		var prev: int = current_scale_level
		current_scale_level = target
		if scale_transition != null:
			@warning_ignore("return_value_discarded")
			scale_transition.start(prev, target, scale_progression_config)
		# Keep zone_id and inorganic catalog isolated to the starting zone mid-round.
		if inorganic_spawn_controller != null:
			inorganic_spawn_controller.zone_id = zone_id
		@warning_ignore("return_value_discarded")
		on_scale_level_changed(target)
	return current_scale_level


func finish(reason: FinishReason = FinishReason.AGOTAMIENTO_ANTIMATERIA) -> void:
	is_finished = true
	finish_reason = reason
	is_retreating = true
	is_invulnerable = true
	flight_state.velocity = Vector2.ZERO
	@warning_ignore("return_value_discarded")
	beam_state.force_off()
	tractor_beam_active = false
	last_abduction_events = abduction_controller.stop_all_vocals()
	if threat_controller != null:
		threat_controller.clear_all()
	last_threat_events = ThreatFrameEvents.new()


func step_retreat(delta: float) -> void:
	if not is_retreating or delta <= 0.0 or is_nan(delta) or is_inf(delta):
		return
	if is_paused:
		# G3: pause during retreat freezes — no leveling and no ascent.
		return
	retreat_progress = clampf(retreat_progress + (delta / RETREAT_DURATION_SECONDS), 0.0, 1.0)
	flight_state.step_tilt_leveling(delta)
	beam_state.pendulum.level_to_zero(delta)


func duplicate_state() -> IncursionSession:
	var copy: IncursionSession = IncursionSession.new(
		zone_id, framing_scale, _big_number_to_float(antimatter.max_seconds), ufo_spawn_anchor
	)
	copy.antimatter.remaining_seconds = antimatter.remaining_seconds.add(BigNumber.zero())
	copy.antimatter.drain_state = antimatter.drain_state
	copy.ufo_integrity_percent = ufo_integrity_percent
	copy.tractor_beam_active = tractor_beam_active
	copy.pending_biomass = pending_biomass.add(BigNumber.zero())
	copy.pending_scrap = pending_scrap.add(BigNumber.zero())
	copy.is_finished = is_finished
	copy.is_paused = is_paused
	copy.finish_reason = finish_reason
	copy.is_retreating = is_retreating
	copy.is_invulnerable = is_invulnerable
	copy.retreat_progress = retreat_progress
	copy.beam_width_level = beam_width_level
	copy.visible_world_width = visible_world_width
	return copy


static func _big_number_to_float(value: BigNumber) -> float:
	if value == null:
		return 0.0
	return value.mantissa() * pow(10.0, float(value.exponent()))
