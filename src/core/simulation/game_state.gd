class_name GameState
extends RefCounted

const ZONE_1_MICRO_GARDEN: StringName = &"zone_1_micro_garden"
const ZONE_2_FARM: StringName = &"zone_2_farm"
const MIN_SCALE_LEVEL: int = 1
const MAX_SCALE_LEVEL: int = 4

var biomass: BigNumber = BigNumber.zero()
var scrap: BigNumber = BigNumber.zero()
var mutant_chromosomes: BigNumber = BigNumber.zero()
var scale_level: int = MIN_SCALE_LEVEL
var irreversible_scrap_floor: BigNumber = BigNumber.zero()
var active_zone: StringName = ZONE_1_MICRO_GARDEN
var upgrade_levels: Dictionary[StringName, int] = {}
var last_saved_utc: int = 0


static func create_new_game(now_utc: int = 0) -> GameState:
	var state: GameState = GameState.new()
	state.biomass = BigNumber.zero()
	state.scrap = BigNumber.zero()
	state.mutant_chromosomes = BigNumber.zero()
	state.scale_level = MIN_SCALE_LEVEL
	state.irreversible_scrap_floor = BigNumber.zero()
	state.active_zone = ZONE_1_MICRO_GARDEN
	state.upgrade_levels = {}
	state.last_saved_utc = maxi(now_utc, 0)
	return state


func get_upgrade_level(upgrade_id: StringName) -> int:
	if not upgrade_levels.has(upgrade_id):
		return 0
	return maxi(upgrade_levels[upgrade_id], 0)


func is_zone_unlocked(zone_id: StringName) -> bool:
	if zone_id == ZONE_1_MICRO_GARDEN:
		return true
	if zone_id == ZONE_2_FARM:
		return scale_level >= 2
	return false


func get_highest_unlocked_zone() -> StringName:
	return ZONE_2_FARM if scale_level >= 2 else ZONE_1_MICRO_GARDEN


func select_zone(zone_id: StringName) -> bool:
	if not is_zone_unlocked(zone_id):
		return false
	active_zone = zone_id
	return true


func duplicate_state() -> GameState:
	var cloned: GameState = GameState.new()
	cloned.biomass = biomass if biomass != null else BigNumber.zero()
	cloned.scrap = scrap if scrap != null else BigNumber.zero()
	cloned.mutant_chromosomes = (
		mutant_chromosomes if mutant_chromosomes != null else BigNumber.zero()
	)
	cloned.scale_level = clampi(scale_level, MIN_SCALE_LEVEL, MAX_SCALE_LEVEL)
	cloned.irreversible_scrap_floor = (
		irreversible_scrap_floor if irreversible_scrap_floor != null else BigNumber.zero()
	)
	cloned.active_zone = active_zone if not String(active_zone).is_empty() else ZONE_1_MICRO_GARDEN

	var copied_levels: Dictionary[StringName, int] = {}
	for key: StringName in upgrade_levels:
		copied_levels[key] = maxi(upgrade_levels[key], 0)
	cloned.upgrade_levels = copied_levels
	cloned.last_saved_utc = maxi(last_saved_utc, 0)
	return cloned


func apply_incursion_liquidation(incursion: IncursionSession, now_utc: int) -> GameState:
	var next: GameState = duplicate_state()
	if incursion != null:
		next.biomass = next.biomass.add(incursion.pending_biomass)
		next.scrap = next.scrap.add(incursion.pending_scrap)
		next.irreversible_scrap_floor = BigNumber.max_val(next.irreversible_scrap_floor, next.scrap)
		next.scale_level = clampi(
			maxi(next.scale_level, incursion.current_scale_level), MIN_SCALE_LEVEL, MAX_SCALE_LEVEL
		)
	next.last_saved_utc = maxi(now_utc, 0)
	return next


func liquidate_incursion(
	incursion: IncursionSession,
	reason: IncursionSession.FinishReason = IncursionSession.FinishReason.AGOTAMIENTO_ANTIMATERIA,
	now_utc: int = 0
) -> GameState:
	if reason == IncursionSession.FinishReason.ABORTO_EMERGENCIA:
		var aborted: GameState = duplicate_state()
		if incursion != null:
			aborted.scale_level = clampi(
				maxi(aborted.scale_level, incursion.current_scale_level),
				MIN_SCALE_LEVEL,
				MAX_SCALE_LEVEL
			)
		if now_utc > 0:
			aborted.last_saved_utc = now_utc
		return aborted
	return apply_incursion_liquidation(incursion, now_utc)


func apply_upgrade_purchase(
	definition: UpgradeDefinition, cost: BigNumber, now_utc: int
) -> GameState:
	if definition == null or cost == null:
		return null
	var current_level: int = get_upgrade_level(definition.id)
	if UpgradeCalculator.is_max_level(definition, current_level):
		return null

	var next: GameState = duplicate_state()
	var can_afford: bool = false
	match definition.branch:
		UpgradeDefinition.Branch.BIOLOGICAL:
			if not next.biomass.lt(cost):
				next.biomass = next.biomass.sub_clamped(cost)
				can_afford = true
		UpgradeDefinition.Branch.ENGINEERING:
			if not next.scrap.lt(cost):
				next.scrap = next.scrap.sub_clamped(cost)
				can_afford = true
		UpgradeDefinition.Branch.GENETIC:
			if not next.mutant_chromosomes.lt(cost):
				next.mutant_chromosomes = next.mutant_chromosomes.sub_clamped(cost)
				can_afford = true

	if not can_afford:
		return null

	next.upgrade_levels[definition.id] = current_level + 1
	next.last_saved_utc = maxi(now_utc, 0)
	return next


func apply_prestige_reset(
	awarded_chromosomes: BigNumber, catalog: Dictionary, now_utc: int
) -> GameState:
	var next: GameState = GameState.create_new_game(now_utc)
	var bonus: BigNumber = awarded_chromosomes if awarded_chromosomes != null else BigNumber.zero()
	next.mutant_chromosomes = mutant_chromosomes.add(bonus)

	for key: StringName in upgrade_levels:
		if not catalog.has(key):
			continue
		var raw_def: Variant = catalog[key]
		if raw_def is UpgradeDefinition:
			var def: UpgradeDefinition = raw_def
			if def.branch == UpgradeDefinition.Branch.GENETIC:
				var level: int = maxi(upgrade_levels[key], 0)
				if level > 0:
					next.upgrade_levels[key] = level

	return next


func sanitize_invariants() -> void:
	if biomass == null:
		biomass = BigNumber.zero()
	if scrap == null:
		scrap = BigNumber.zero()
	if mutant_chromosomes == null:
		mutant_chromosomes = BigNumber.zero()
	if irreversible_scrap_floor == null:
		irreversible_scrap_floor = BigNumber.zero()
	scale_level = clampi(scale_level, MIN_SCALE_LEVEL, MAX_SCALE_LEVEL)
	if String(active_zone).is_empty():
		active_zone = ZONE_1_MICRO_GARDEN
	var sanitized_levels: Dictionary[StringName, int] = {}
	for key: StringName in upgrade_levels:
		sanitized_levels[key] = maxi(upgrade_levels[key], 0)
	upgrade_levels = sanitized_levels
	last_saved_utc = maxi(last_saved_utc, 0)
