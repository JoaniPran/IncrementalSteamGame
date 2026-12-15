class_name InorganicSpawnController
extends RefCounted

const DEFAULT_MIN_RATIO: float = 0.15
const DEFAULT_MAX_RATIO: float = 0.25
const DEFAULT_MAX_SIMULTANEOUS: int = 4
const DEFAULT_RESPAWN_INTERVAL_SECONDS: float = 5.0
const MAX_PLACEMENT_ATTEMPTS: int = 24

var zone_id: StringName = &"zone_1_micro_garden"
var min_ratio: float = DEFAULT_MIN_RATIO
var max_ratio: float = DEFAULT_MAX_RATIO
var max_simultaneous: int = DEFAULT_MAX_SIMULTANEOUS
var respawn_interval_seconds: float = DEFAULT_RESPAWN_INTERVAL_SECONDS
var respawn_timer: float = 0.0
var active_inorganic_count: int = 0


static func from_catalog(catalog: InorganicZoneCatalog) -> InorganicSpawnController:
	var controller: InorganicSpawnController = InorganicSpawnController.new()
	if catalog == null:
		return controller
	controller.zone_id = catalog.zone_id
	controller.min_ratio = clampf(catalog.min_inorganic_ratio, 0.0, 1.0)
	controller.max_ratio = clampf(catalog.max_inorganic_ratio, controller.min_ratio, 1.0)
	controller.max_simultaneous = maxi(catalog.max_simultaneous_inorganics, 1)
	controller.respawn_interval_seconds = maxf(catalog.respawn_interval_seconds, 0.1)
	return controller


func compute_target_inorganic_count(organic_count: int) -> int:
	var safe_organics: int = maxi(organic_count, 0)
	if safe_organics == 0:
		return 0
	var mid_ratio: float = clampf((min_ratio + max_ratio) * 0.5, 0.0, 0.99)
	# ratio = target / (organics + target) => target = organics * ratio / (1 - ratio)
	var ideal: int = int(roundf(float(safe_organics) * mid_ratio / (1.0 - mid_ratio)))
	var min_needed: int = int(ceilf(float(safe_organics) * min_ratio / (1.0 - min_ratio)))
	var max_allowed: int = int(floorf(float(safe_organics) * max_ratio / (1.0 - max_ratio)))
	var clamped_ratio_count: int = clampi(ideal, min_needed, max_allowed)
	return mini(clamped_ratio_count, maxi(max_simultaneous, 1))


func on_inorganic_processed() -> void:
	active_inorganic_count = maxi(active_inorganic_count - 1, 0)


func step(delta: float, is_paused: bool, is_incursion_active: bool) -> int:
	if is_paused or not is_incursion_active:
		return 0
	var safe_delta: float = maxf(delta, 0.0)
	if active_inorganic_count >= maxi(max_simultaneous, 1):
		respawn_timer = 0.0
		return 0
	respawn_timer += safe_delta
	var interval: float = maxf(respawn_interval_seconds, 0.1)
	if respawn_timer < interval:
		return 0
	respawn_timer -= interval
	active_inorganic_count += 1
	return 1


func find_non_overlapping_x(
	existing_xs: Array[float],
	min_x: float,
	max_x: float,
	min_spacing: float,
	rng: RandomNumberGenerator = null
) -> float:
	var safe_min: float = minf(min_x, max_x)
	var safe_max: float = maxf(min_x, max_x)
	var safe_spacing: float = maxf(min_spacing, 0.0)
	var generator: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()

	for _attempt: int in range(MAX_PLACEMENT_ATTEMPTS):
		var candidate: float = generator.randf_range(safe_min, safe_max)
		if _is_non_overlapping(candidate, existing_xs, safe_spacing):
			return candidate

	# Deterministic fallback scan if random attempts collide
	var step_size: float = maxf(safe_spacing * 0.5, 8.0)
	var x: float = safe_min
	while x <= safe_max:
		if _is_non_overlapping(x, existing_xs, safe_spacing):
			return x
		x += step_size
	return safe_min


func _is_non_overlapping(candidate: float, existing_xs: Array[float], min_spacing: float) -> bool:
	for existing_x: float in existing_xs:
		if absf(candidate - existing_x) < min_spacing:
			return false
	return true
