class_name GameState
extends RefCounted

const ZONE_1_MICRO_GARDEN: StringName = &"zone_1_micro_garden"
const MIN_SCALE_LEVEL: int = 1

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


func duplicate_state() -> GameState:
	var cloned: GameState = GameState.new()
	cloned.biomass = biomass if biomass != null else BigNumber.zero()
	cloned.scrap = scrap if scrap != null else BigNumber.zero()
	cloned.mutant_chromosomes = (
		mutant_chromosomes if mutant_chromosomes != null else BigNumber.zero()
	)
	cloned.scale_level = maxi(scale_level, MIN_SCALE_LEVEL)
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
