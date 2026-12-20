# Contratos de Dominio Puro (`src/core/simulation/`)

**Feature**: `009-parallax-multi-scale-ecosystem`
**Restricción**: Todas las clases heredan únicamente de `RefCounted`, con tipado estático estricto
(GDScript 4.4+) y cero dependencias de `Node`, `SceneTree`, `Time` o Autoloads.

---

## 1. `TerrainEntityState` (extensión)

```gdscript
enum CycleState {
	GROUND_PATROL = 0, ABDUCTING = 1, FREE_FALL = 2, PROCESSED = 3, PURGED = 4
}

var origin_scale_tier: int = 1
var is_residual: bool = false
var residual_visual_ratio: float = 1.0

func effective_visual_size() -> Vector2
func effective_visual_scale() -> Vector2
```

**Garantías**:
- `effective_visual_size()` retorna `config.visual_size * residual_visual_ratio` saneado
  (`NaN`/`INF`/negativos → `config.visual_size`); es la única magnitud visual/captura reducida.
- `config.base_biomass`, `config.scrap_base`, `config.size_multiplier` y `config.weight_ratio`
  permanecen **intactos** para residuales (valor íntegro, ratio de peso original).
- `residual_visual_ratio ∈ (0.0, 1.0]`; `≤ 0.25` cuando `is_residual == true` (cota FR-001/SC-001).
- `PURGED` es terminal: sin recompensa, sin colisión, sin voz activa.

---

## 2. `ResidualBatchController` (nuevo)

```gdscript
const DEFAULT_BATCH_SIZE: int = 8
const DEFAULT_RECYCLE_DISTANCE_SCREENS: float = 2.0

var max_simultaneous: int = 4
var batch_size: int = 8
var respawn_interval_seconds: float = 5.0
var source_organic_configs: Array[EntitySpeciesConfig] = []
var source_inorganic_configs: Array[EntitySpeciesConfig] = []
var origin_scale_tier: int = 1

func configure(prev_scale: int, prev_zone: ZoneConfig, active_scale: int) -> void
func retain_as_residual(entities: Array[TerrainEntityState]) -> int
func step(
	delta: float, is_paused: bool, camera_x: float, visible_half_width: float, active: bool
) -> ResidualFrameEvents
func purge_older_than(active_scale: int) -> Array[StringName]
```

**Garantías**:
- `configure(...)` hereda `max_simultaneous` del catálogo inorgánico de la zona N
  (`max_simultaneous_inorganics`: `4` Zona 1, `5` Zona 2) y `batch_size ≤ 8`.
- `step(...)`:
  - Si `is_paused` o `not active`: no muta temporizadores ni emite eventos.
  - `safe_dt = min(delta, SimulationEngine.MAX_FRAME_DELTA)`; subpaso fijo `1/120 s`; sin reloj
    del sistema (equivalencia 30/144 FPS, FR-018).
  - Emite `spawn_batch` en lotes `≤ batch_size` solo si `active_count < max_simultaneous`.
  - Recicla residuales fuera de la ventana `[camera_x − RECYCLE, camera_x + RECYCLE]`,
    `RECYCLE = visible_half_width × (1 + DEFAULT_RECYCLE_DISTANCE_SCREENS)` (~2 pantallas).
  - El `RandomNumberGenerator` es inyectable/seedable para tests deterministas.
- `retain_as_residual(...)`: marca sin estados intermedios (sin parpadeos); las entidades en
  `ABDUCTING` completan su ciclo antes de reducirse.
- `purge_older_than(active_scale)`: depura `origin_scale_tier ≤ active_scale − 2` (FR-009),
  marcando `PURGED` y liberando voz/tensión.

### `ResidualFrameEvents` (nuevo)
```gdscript
var spawn_batch: Array[Dictionary] = []   # {species_id, config, world_x, ground_y, patrol_min_x, patrol_max_x}
var recycled: Array[StringName] = []
var purged: Array[StringName] = []
```

---

## 3. `ParallaxHierarchy` (nuevo)

```gdscript
class DepthLayerSnapshot extends RefCounted:
	var origin_scale: int = 1
	var slot_index: int = 0
	var factor: float = 0.0
	var retired: bool = false

func active_layers(active_scale: int, profile: ParallaxProfile) -> Array[DepthLayerSnapshot]
func sun_factor(profile: ParallaxProfile) -> float
func ground_factor(profile: ParallaxProfile) -> float
```

**Garantías**:
- `active_layers(...)` conserva capas con `origin ∈ {S−1, S}`, retira `origin ≤ S−2` (FR-014),
  promueve +1 slot por escala (`slot_index = base_slot + (S − origin)`), marca `retired` al superar
  el último slot decorativo, y añade un fondo nuevo `origin = S` en `slot 0`.
- `factor` finito, `> 0.0`, `< 1.0`, monótono (`far < mid < near`) y monótono por escala.
- `sun_factor(...) == 0.0` y `ground_factor(...) == 1.0` siempre (sol fijo, suelo 1:1).

---

## 4. Succión y color del haz

```gdscript
# MothershipUpgradeEffects (extensión)
static func resolve_params(
	base: IncursionAbductionParams,
	suction_level: int,
	metabolism_level: int,
	scale_capacity_mult: float = 1.0
) -> IncursionAbductionParams

# TractorBeamState (extensión)
var has_only_residual_prey: bool = false
var heaviest_abducting_weight_ratio: float = 0.0
```

**Garantías**:
- `effective_max_weight_capacity = BASE_MAX_WEIGHT_CAPACITY × weight_capacity_factor(suction_level)
  × scale_capacity_mult` y `effective_suction_power = BASE_SUCTION_POWER × suction_velocity_factor
  (suction_level) × scale_capacity_mult`; saneado `> 0.0` y finito.
- `SuctionPenalty` sin cambios: `ratio = weight_ratio / max_weight_capacity`;
  `penalty = clampf(0.90 × ratio, 0.0, 0.90)`; `lift = clampf(1.0 − 0.90 × ratio, 0.10, 1.0)`
  (curva canónica 006b). Con `ratio ≤ 0.10`: `penalty ≤ 9%`, `lift ≥ 91%`, sin sobrecarga.
- Color (FR-006): solo residuales → `SUCTION_COLOR_GREEN`; mixto → color del objetivo de mayor
  `weight_ratio` (la principal N+1); sin abducidas → estado off.

---

## 5. Persistencia (sin cambios)

- `GameState` no añade campos; `schema_version` y `checksum_sha256` intactos; sin migración
  (FR-011). El estado residual y de paralaje es volátil de incursión activa y nunca se ejecuta en
  progreso offline (FR-018).
