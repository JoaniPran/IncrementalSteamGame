# Data Model: Ecosistema Multi-Escala con Entidades Residuales y Paralaje 2.5D (009)

**Feature**: `009-parallax-multi-scale-ecosystem`
**Date**: 2026-12-18
**Scope**: Entidades puras en `src/core/simulation/` + recursos estáticos en `src/data/parallax/`

Todas las clases nuevas heredan únicamente de `RefCounted` (dominio) o `Resource` (datos
estáticos inmutables), con tipado estático estricto y cero `Variant` implícito.

---

## 1. `TerrainEntityState` (extensión, `src/core/simulation/terrain_entity_state.gd`)

Representación en tiempo real de una entidad del terreno; gana la noción de **residual** sin
mutar su `config` original.

| Campo | Tipo | Valor Inicial | Invariantes |
|---|---|---|---|
| `origin_scale_tier` | `int` | `1` | `1..4`; escala de origen de la entidad |
| `is_residual` | `bool` | `false` | `true` solo si procede de una escala `< S` activa |
| `residual_visual_ratio` | `float` | `1.0` | `> 0.0`, `≤ 1.0`; `≤ 0.25` si `is_residual` |

### Enumeración `CycleState` ampliada
```text
GROUND_PATROL = 0   # en_terreno
ABDUCTING    = 1    # en_ascenso
FREE_FALL    = 2    # caída (Retirada orbital / liberación)
PROCESSED    = 3    # capturada (acreditada)
PURGED       = 4    # depurada (N+2) — sin recompensa, sin colisión, sin audio
```

### Métodos
- `effective_visual_size() -> Vector2`: `config.visual_size * residual_visual_ratio` (saneado). Es
  la única magnitud visual/captura afectada; `AbductionLoopController._body_radius(config)` pasa a
  usar el tamaño efectivo para que el área de captura respete la misma razón de reducción (≤ 1/4).
- `effective_visual_scale() -> Vector2`: `visual_scale * residual_visual_ratio` (para render).
- Invariantes de recompensa y peso: `_compute_biomass_reward`/`_compute_scrap_reward` y
  `SuctionPenalty` siguen leyendo `config.base_biomass`, `config.scrap_base`, `config.size_multiplier`
  y `config.weight_ratio` **originales** (valor íntegro, ratio de peso original).

---

## 2. `ResidualBatchController` (nuevo, `src/core/simulation/residual_batch_controller.gd`)

Agrupado por lotes acotados (3.3.2) con reciclaje espacial por ventana deslizante. Administra la
población residual sin instanciar/destruir por frame.

| Campo | Tipo | Default | Invariantes |
|---|---|---|---|
| `DEFAULT_BATCH_SIZE` | `int` | `8` | `≥ 1` |
| `DEFAULT_RECYCLE_DISTANCE_SCREENS` | `float` | `2.0` | `> 0.0` |
| `max_simultaneous` | `int` | `4` | Heredado de `max_simultaneous_inorganics` de la zona N (`4`/`5`) |
| `batch_size` | `int` | `8` | `≤ 8` |
| `respawn_interval_seconds` | `float` | `5.0` | `> 0.0`, heredado de la zona N |
| `source_organic_configs` | `Array[EntitySpeciesConfig]` | `[]` | Tabla orgánica de la zona N (presas pasivas incluidas) |
| `source_inorganic_configs` | `Array[EntitySpeciesConfig]` | `[]` | Chatarra estática de la zona N |
| `origin_scale_tier` | `int` | `1` | Escala de origen de las residuales gestionadas |
| `_respawn_timer` | `float` | `0.0` | Avance por delta inyectado, `≥ 0.0` |
| `_rng` | `RandomNumberGenerator` | `new()` | **Seedable** (inyectable) para tests deterministas |

### Métodos
- `configure(prev_scale: int, prev_zone: ZoneConfig, active_scale: int) -> void`: fija
  `origin_scale_tier = prev_scale`, fuentes orgánica/inorgánica y topes heredados; `active_scale`
  define el multiplicador de capacidad vigente para la evaluación de peso.
- `retain_as_residual(entities: Array[TerrainEntityState]) -> int`: marca como residuales las
  entidades supervivientes (`is_residual = true`, `origin_scale_tier = prev_scale`,
  `residual_visual_ratio = 0.25`) sin parpadeos; retorna el número marcado. Las que estén en
  `ABDUCTING` completan su ciclo con valor íntegro antes de aplicar la reducción a las restantes
  (edge case del spec).
- `step(delta: float, is_paused: bool, camera_x: float, visible_half_width: float, active: bool)
  -> ResidualFrameEvents`: avanza el temporizador de lote con `safe_dt = min(delta,
  SimulationEngine.MAX_FRAME_DELTA)` y subpaso `1/120 s`; emite `spawn_batch` cuando el lote está
  listo y `active`; emite `recycle` para residuales fuera de `[camera_x − RECYCLE, camera_x +
  RECYCLE]` con `RECYCLE = visible_half_width × (1 + DEFAULT_RECYCLE_DISTANCE_SCREENS)`.
- `purge_older_than(active_scale: int) -> Array[StringName]`: depura residuales con
  `origin_scale_tier ≤ active_scale − 2` (FR-009), marcando `PURGED` y liberando voz/tensión sin
  fuga de audio.

### `ResidualFrameEvents` (nuevo, `src/core/simulation/residual_frame_events.gd`)
| Campo | Tipo | Descripción |
|---|---|---|
| `spawn_batch` | `Array[Dictionary]` | Entradas `{species_id, config, world_x, ground_y, patrol_min_x, patrol_max_x}` |
| `recycled` | `Array[StringName]` | `entity_id` reciclados al lado opuesto |
| `purged` | `Array[StringName]` | `entity_id` depurados (`PURGED`) |

---

## 3. `ParallaxProfile` (nuevo Resource, `src/data/parallax/parallax_profile.gd`)

Datos estáticos inmutables de la jerarquía de profundidad por zona, referenciados directamente desde `ZoneDefinition.parallax_profile` (`@export var parallax_profile: ParallaxProfile = null`, con fallback seguro a `parallax_profile_id` / defaults si es `null`). Las propiedades de runtime de los 3 slots (`visible` y `z_index`) no se serializan en los `.tres` de zona: las controla exclusivamente `ParallaxHierarchy`.

| Campo | Tipo | Default | Descripción |
|---|---|---|---|
| `profile_id` | `StringName` | `&"garden_micro"` | Identificador único (referenciado desde `ZoneDefinition.parallax_profile` / `parallax_profile_id`) |
| `sun_factor` | `float` | `0.0` | Sol fijo (sin paralaje) |
| `ground_factor` | `float` | `1.0` | Plano de acción (referencia 1:1; no es capa de paralaje) |
| `depth_slots` | `Array[DepthSlotDefinition]` | `[]` | Slots decorativos ordenados `lejano → primer plano` |

### `DepthSlotDefinition` (clase interna `Resource`)
| Campo | Tipo | Descripción |
|---|---|---|
| `slot_id` | `StringName` | `&"far"`, `&"mid"`, `&"near"` |
| `factors` | `Dictionary[int, float]` | Factor por escala `1..4`, monótono y estrictamente positivo |

**Invariantes de `ParallaxProfile.sanitize()`**: `sun_factor == 0.0`, `ground_factor == 1.0`;
`depth_slots` ordenado con `factors[s]` finito, `> 0.0`, `< 1.0`, estrictamente creciente por
slot (`far < mid < near`) y monótono no-decreciente por escala.

**Contenido por defecto** (tabla base confirmada; afinable en balance):

| `slot_id` | Escala 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| `far` | `0.15` | `0.25` | `0.35` | `0.45` |
| `mid` | `0.30` | `0.42` | `0.55` | `0.68` |
| `near` | `0.50` | `0.62` | `0.75` | `0.88` |

---

## 4. `ParallaxHierarchy` (nuevo, `src/core/simulation/parallax_hierarchy.gd`)

Matemática pura de factores y promoción por slots (testable headless).

### `DepthLayerSnapshot` (clase interna `RefCounted`)
| Campo | Tipo | Descripción |
|---|---|---|
| `origin_scale` | `int` | Escala en que se generó la capa |
| `slot_index` | `int` | Slot vigente (`0 = far`, `1 = mid`, `2 = near`) |
| `factor` | `float` | Factor de profundidad efectivo en la escala activa |
| `retired` | `bool` | `true` si debe retirarse/liberarse |

### Métodos
- `active_layers(active_scale: int, profile: ParallaxProfile) -> Array[DepthLayerSnapshot]`:
  - Genera las capas por origen `S` y `S−1` (retención; `≤ S−2` retiradas, FR-014).
  - Aplica **promoción**: `slot_index = base_slot + (active_scale − origin_scale)`; si el índice
    resultante supera el último slot decorativo (`near`), la capa queda `retired = true`.
  - Añade un **fondo nuevo atrás** (`origin_scale = S`, `slot_index = 0`) en cada escala.
  - `factor = profile.depth_slots[slot_index].factors[active_scale]` (saneado).
- `sun_factor(profile) -> float` y `ground_factor(profile) -> float`: constantes `0.0` / `1.0`.

**Regla de promoción / retiro** (formalizada):

| Escala activa S | Capas decorativas activas |
|---|---|
| 1 | origen 1 en slots `{0,1,2}` |
| 2 | origen 1 promovidas `{1,2}` + origen 2 `{0,1,2}` |
| 3 | origen 2 promovidas `{1,2}` + origen 3 `{0,1,2}` (origen 1 retiradas) |
| 4 | origen 3 promovidas `{1,2}` + origen 4 `{0,1,2}` (origen 2 retiradas) |

---

## 5. Succión residual: cableado de `suction_capacity_mult`

| Elemento | Tipo | Cambio |
|---|---|---|
| `IncursionAbductionParams.max_weight_capacity` | `float` | Efectivo = `BASE_MAX_WEIGHT_CAPACITY × suction_capacity_mult(scale)` |
| `IncursionAbductionParams.suction_power` | `float` | Efectivo = `BASE_SUCTION_POWER × suction_capacity_mult(scale)` |

- `MothershipUpgradeEffects.resolve_params(...)` gana un parámetro `scale_capacity_mult: float`
  (default `1.0`) que multiplica `max_weight_capacity` y `suction_power` tras aplicar las mejoras.
- `SuctionPenalty` no cambia: `ratio = weight_ratio / max_weight_capacity`;
  `penalty = clampf(0.90 × ratio, 0.0, 0.90)`; `lift = clampf(1.0 − 0.90 × ratio, 0.10, 1.0)`.
  Con `ratio ≤ 0.10` → `penalty ≤ 9%`, `lift ≥ 91%`, sin sobrecarga (FR-004, SC-003).
- **Nota de balance** (ver `plan.md` → Complexity Tracking): los valores heredados
  `{2.0, 4.5, 10.0}` no garantizan `ratio ≤ 0.10` para las residuales más pesadas en el salto
  `1→2`; el cableado es determinista y aserta la curva canónica; la confirmación del valor exacto
  es de balance (no altera el esquema ni la economía).

---

## 6. Color del haz (`TractorBeamState`)

| Campo | Tipo | Descripción |
|---|---|---|
| `has_only_residual_prey` | `bool` | `true` cuando todas las abducidas son residuales |
| `heaviest_abducting_weight_ratio` | `float` | Máximo `weight_ratio` entre las abducidas vigentes |

**Regla FR-006** (aplicada en `AbductionLoopController._update_beam_color_state`):
1. Solo residuales → `beam_color = SUCTION_COLOR_GREEN` (verde brillante).
2. Mixto (residual + principal N+1) → color del objetivo más pesado (la principal), mediante el
   gradiente de eficiencia existente `suction_color(efficiency)`.
3. Ninguna abducida → color por defecto (off/inactivo).

---

## 7. Integración en `IncursionSession` y `GameState`

- **`IncursionSession`** gana:
  - `residual_batch_controller: ResidualBatchController` (instanciado en `_init`).
  - `configure_residual_scale(prev_scale: int, prev_zone: ZoneConfig) -> void` al completar el
    salto `N→N+1` (invocado desde `_evaluate_scale_progression` y al arrancar en Escala ≥ 2).
  - En `step_frame`: `residual_batch_controller.step(...)` y registro/eliminación de entidades
    residuales en `abduction_controller` según `ResidualFrameEvents`.
  - En `on_scale_level_changed(new_scale)`: `purge_older_than(new_scale)`.
- **`GameState`**: **sin cambios** de esquema. `scale_level` (`1..4`) sigue siendo la única fuente
  de verdad persistida para derivar retención/promoción (FR-011). `schema_version` intacto.

---

## 8. Máquinas de estado

### Ciclo de vida residual (`TerrainEntityState.CycleState`)
```text
GROUND_PATROL ──(rayo activo + ratio despreciable)──► ABDUCTING ──(dist ≤ hatch_capture_radius)──► PROCESSED
     ▲                                                        │
     │ (suelo alcanzado)                                      └──(rayo off / sin haz)──► FREE_FALL ──► GROUND_PATROL
     │
PURGED ◄──(escala activa ≥ origin_scale_tier + 2, FR-009)
```

### Promoción paralaje (por escala activa S)
```text
origen ≤ S−2  ──► retired (recursos liberados, FR-014)
origen S−1    ──► promovidas +1 slot (factor mayor, más cercanas)
origen S      ──► generadas atrás en slot 0 (fondo nuevo)
```

### Matriz de suspensión (FR-008 / FR-016)
| Estado | Residuales | Audio | Paralaje |
|---|---|---|---|
| Pausa | Congelado exacto (pos/vel/ascenso) | Congelado | Congelado exacto |
| Retirada orbital | Cesan abducción; ascendentes caen (FREE_FALL) | Cortado | Congelado en posición |
| Nave Nodriza | Limpieza total (PURGED) | Limpieza | Limpieza; regenera desde Escala al desplegar |
