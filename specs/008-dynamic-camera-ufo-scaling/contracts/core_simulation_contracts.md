# Contratos de Dominio Puro (`src/core/simulation/`)

**Feature**: `008-dynamic-camera-ufo-scaling`  
**Restricción**: Todas las clases heredan únicamente de `RefCounted`, con tipado estático estricto (GDScript 4.4+) y cero dependencias de `Node`, `SceneTree`, `Time` o Autoloads.

---

## 1. `ScaleProgressionConfig` (`src/core/simulation/scale_progression_config.gd`)

```gdscript
const MIN_SCALE: int = 1
const MAX_SCALE: int = 4

func get_threshold(scale_level: int) -> BigNumber
func get_framing_scale(scale_level: int) -> float
func get_ufo_visual_scale(scale_level: int) -> float
func get_beam_width_mult(scale_level: int) -> float
func get_suction_capacity_mult(scale_level: int) -> float
func get_drone_scale_mult(scale_level: int) -> float
func is_valid() -> bool
func resolve_target_scale(
	current_scale: int, effective_scrap: BigNumber, max_unlocked_scale: int
) -> int
```

**Garantías**:
- Todos los getters acotan `scale_level` a `[MIN_SCALE, MAX_SCALE]` y retornan valores finitos `> 0.0` (fallback `1.0` ante `NaN`/`INF`/negativos).
- `is_valid()` retorna `true` solo si `thresholds` y los 5 diccionarios multiplicativos cubren `1..4` con crecimiento monotónico estricto.

---

## 2. `ScaleEvolutionTransition` (`src/core/simulation/scale_evolution_transition.gd`)

```gdscript
const DEFAULT_DURATION_SECONDS: float = 1.0
const MIN_DURATION_SECONDS: float = 0.8
const MAX_DURATION_SECONDS: float = 1.2

class ScaleFactors extends RefCounted:
	var framing_scale: float = 1.0
	var ufo_visual_scale: float = 1.0
	var beam_width_mult: float = 1.0
	var suction_capacity_mult: float = 1.0
	var drone_scale_mult: float = 1.0

func set_duration(seconds: float) -> void
func start(p_from_scale: int, p_to_scale: int, config: ScaleProgressionConfig = null) -> bool
func step(delta: float, is_paused: bool) -> bool
func get_current_factors() -> ScaleFactors
func snap_to_scale(scale_level: int, config: ScaleProgressionConfig) -> void
```

**Garantías**:
- `set_duration(seconds)` acota el valor a `[0.8, 1.2]` (fallback `1.0` si es `NaN`/`INF`/`<= 0.0`).
- `start(...)`:
  - Si `is_active == false` y `p_to_scale > p_from_scale`: inicia desde `config` en `p_from_scale` hacia `p_to_scale`, `elapsed_seconds = 0.0`, `progress = 0.0`, retorna `false` (no es reanclaje).
  - Si `is_active == true` y `p_to_scale > to_scale`: **reancla** fijando `start_factors = current_factors`, `from_scale = to_scale`, `to_scale = p_to_scale`, `elapsed_seconds = 0.0`, `progress = 0.0`, retorna `true` (`reanchored`).
- `step(delta, is_paused)`:
  - Si `is_paused` o `not is_active` o `delta <= 0.0` o no finito: no muta estado y retorna `false`.
  - Acota `delta` con `minf(delta, SimulationEngine.MAX_FRAME_DELTA)`.
  - Interpola `progress = t * t * (3.0 - 2.0 * t)` y actualiza `current_factors` linealmente entre `start_factors` y `target_factors` según `progress`.
  - Al alcanzar `duration_seconds`, fija `progress = 1.0`, `current_factors = target_factors`, `is_active = false`, retorna `true` (`completed`).
- `snap_to_scale(...)`: fija inmediatamente `current_factors`, `start_factors` y `target_factors` a `scale_level` con `is_active = false` (usado al iniciar en Nave Nodriza, rejugar zonas en `Escala 2+` y reset de Nueva Partida/Prestigio).

---

## 3. `CameraFramingPolicy` (`src/core/simulation/camera_framing_policy.gd`)

```gdscript
class FramingResult extends RefCounted:
	var camera_position: Vector2 = Vector2.ZERO
	var zoom: Vector2 = Vector2.ONE
	var visible_world_rect: Rect2 = Rect2()
	var scroll_active: bool = false

func compute_framing(
	target_x: float,
	current_camera_x: float,
	framing_scale: float,
	delta: float
) -> FramingResult

func screen_to_world(
	screen_pos: Vector2,
	camera_position: Vector2,
	framing_scale: float
) -> Vector2
```

**Garantías**:
- `zoom = Vector2(1.0 / safe_framing_scale, 1.0 / safe_framing_scale)`.
- `camera_position.y` mantiene `ground_y` anclado en la fracción inferior de la pantalla (`ground_y - (ground_y - viewport_size.y * 0.5) * safe_framing_scale`), sujeto a clamping dentro de `[world_min_y, world_max_y]`.
- `camera_position.x` reutiliza la deadzone central de `1/3` (`CameraHorizontalFollow`) con `visible_half_width = (viewport_size.x * safe_framing_scale) * 0.5` y clamping estricto a `[world_min_x, world_max_x]`.
- `screen_to_world(...)` recalcula la proyección del puntero sin desincronización durante la expansión.

---

## 4. `SafeAirspaceBounds` (`src/core/simulation/safe_airspace_bounds.gd`)

```gdscript
static func from_viewport(
	viewport_size: Vector2 = DEFAULT_VIEWPORT_SIZE,
	framing_scale: float = 1.0,
	p_ground_y: float = DEFAULT_GROUND_Y,
	horizontal_margin: float = DEFAULT_HORIZONTAL_MARGIN,
	top_margin: float = DEFAULT_TOP_MARGIN,
	min_altitude_above_ground: float = DEFAULT_MIN_ALTITUDE_ABOVE_GROUND,
	horizontal_bounded: bool = true,
	ufo_visual_scale: float = 1.0,
	camera_center_x: float = -1.0
) -> SafeAirspaceBounds
```

**Garantías**:
- `visible_size = safe_viewport * safe_framing_scale`.
- `min_y` sube proporcionalmente con `visible_top` y `top_margin * safe_framing_scale`.
- `max_y = safe_ground - (safe_min_alt * safe_ufo_visual_scale)` impide que el casco ampliado roce el suelo.
- `min_x`/`max_x` se centran en `camera_center_x` (default `safe_viewport.x * 0.5` si `< 0`) y se acotan a los límites válidos del mundo.

---

## 5. `UfoFlightState` (`src/core/simulation/ufo_flight_state.gd`)

**Garantías**:
- `_apply_movement_physics(...)` escala `max_speed`, `accel` y `decel` proporcionalmente con `framing_scale` (saneado `> 0.0`).
- `dt` se acota con `SimulationEngine.MAX_FRAME_DELTA` y se integra de forma independiente a la tasa de fotogramas.

---

## 6. `TractorBeamState` (`src/core/simulation/tractor_beam_state.gd`)

```gdscript
func apply_scale_factors(
	ufo_visual_scale: float,
	beam_width_mult: float,
	framing_scale: float,
	upgrade_width_mult: float = 1.0,
	base_width: float = DEFAULT_EFFECTIVE_WIDTH,
	min_sky_y: float = 80.0,
	ground_y: float = 820.0
) -> void
```

**Garantías**:
- `hatch_local_offset = DEFAULT_HATCH_LOCAL_OFFSET * safe_ufo_visual_scale`.
- `effective_width = safe_base_width * safe_beam_width_mult * safe_upgrade_width_mult` (composición multiplicativa pura, sin mutar `GameState.upgrade_levels`).
- `effective_vertical_reach = maxf(DEFAULT_EFFECTIVE_VERTICAL_REACH * safe_framing_scale, (safe_ground_y - safe_min_sky_y) * 1.15)`.
- En cada `step(...)`, `ground_contact_point.y == ground_y` y `hatch_world_origin` coincide exactamente con `ufo_pos + hatch_local_offset.rotated(tilt_angle_rad)`.
