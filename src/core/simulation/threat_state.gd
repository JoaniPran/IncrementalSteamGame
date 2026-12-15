class_name ThreatState
extends RefCounted

enum ThreatKind {
	LEAPER = 0,
	RANGED_BURST = 1,
}

enum Phase {
	PATROL = 0,
	TELEGRAPH = 1,
	ATTACKING = 2,
	COOLDOWN = 3,
	PASSIVE_PREY = 4,
}

const DEFAULT_THREAT_ID: StringName = &"threat"
const DEFAULT_RECLASSIFY_AT_SCALE: int = 2
const DEFAULT_ATTACK_DAMAGE_PERCENT: float = 25.0

var threat_id: StringName = DEFAULT_THREAT_ID
var species_config: EntitySpeciesConfig = null
var threat_kind: ThreatKind = ThreatKind.LEAPER
var phase: Phase = Phase.PATROL
var position: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO
var ground_y: float = 0.0
var phase_timer: float = 0.0
var reclassify_at_scale: int = DEFAULT_RECLASSIFY_AT_SCALE
var is_hostile: bool = true
var attack_damage_percent: float = DEFAULT_ATTACK_DAMAGE_PERCENT
var patrol_direction: float = 1.0
var has_hit_ufo_this_attack: bool = false


func sanitize() -> void:
	if threat_id == &"":
		threat_id = DEFAULT_THREAT_ID
	if species_config != null:
		species_config.sanitize()
	phase_timer = _sanitize_non_negative(phase_timer)
	reclassify_at_scale = maxi(reclassify_at_scale, 0)
	attack_damage_percent = clampf(_sanitize_non_negative(attack_damage_percent), 0.0, 100.0)
	is_hostile = phase != Phase.PASSIVE_PREY
	if patrol_direction == 0.0 or is_nan(patrol_direction) or is_inf(patrol_direction):
		patrol_direction = 1.0


func reclassify_to_passive() -> void:
	phase = Phase.PASSIVE_PREY
	is_hostile = false
	phase_timer = 0.0
	has_hit_ufo_this_attack = false


static func from_species_config(
	id: StringName,
	config: EntitySpeciesConfig,
	start_position: Vector2,
	terrain_y: float
) -> ThreatState:
	var state: ThreatState = ThreatState.new()
	state.threat_id = id if id != &"" else DEFAULT_THREAT_ID
	state.species_config = config
	state.position = start_position
	state.ground_y = terrain_y
	if config != null:
		config.sanitize()
		state.threat_kind = (
			ThreatKind.RANGED_BURST
			if config.threat_kind == EntitySpeciesConfig.ThreatKind.RANGED_BURST
			else ThreatKind.LEAPER
		)
		state.reclassify_at_scale = config.reclassify_at_scale
		state.attack_damage_percent = config.attack_damage_percent
		if not config.is_hostile_threat:
			state.reclassify_to_passive()
	state.sanitize()
	return state


static func _sanitize_non_negative(value: float) -> float:
	if is_nan(value) or is_inf(value) or value < 0.0:
		return 0.0
	return value
