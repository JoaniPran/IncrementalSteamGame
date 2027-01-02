# Data Model: Loop de Abducción Orgánica y HUD Base (`003-loop-abduction`)

**Branch**: `003-loop-abduction` | **Date**: 2026-12-09 | **Spec**: [spec.md](spec.md)

## 1. Pure Domain Entities (`src/core/simulation/`)

### 1.1 `EntitySpeciesConfig` (`RefCounted`)
Configuración inmutable de especie/categoría en memoria pura (sin dependencias de `Resource` ni `Node`).

| Field | Type | Default / Constraint | Description |
|---|---|---|---|
| `species_id` | `StringName` | `&"ant"` (non-empty) | Identificador único de especie/tipo. |
| `species_category` | `SpeciesCategory` (`int`) | `INSECT_RODENT` | Enum: `INSECT_RODENT=0`, `BIRD=1`, `LIVESTOCK=2`, `HUMAN=3`, `INORGANIC_SCRAP=4`. |
| `is_organic` | `bool` | `true` | `false` para Chatarra/guijarros (inmune al haz orgánica). |
| `base_biomass` | `BigNumber` | `BigNumber.from_non_negative(5.0)` | Biomasa base (`>= 0`, nunca `null`). |
| `size_multiplier` | `float` | `1.0` (`>= 0.0`, finite) | Multiplicador de tamaño (`>= 2.0` activa feedback de presa grande). |
| `weight_ratio` | `float` | `0.5` (`>= 0.0`, finite) | Relación de peso respecto a capacidad actual (`<= 1.0` abducible, `> 1.0` sobrecarga). |
| `resistance_factor` | `float` | `1.0` (`> 0.0`, finite) | Factor de resistencia a la succión (`lift_speed = suction_power * effectiveness / resistance_factor`). |
| `patrol_speed` | `float` | `48.0` (`>= 0.0`, finite) | Rapidez horizontal en patrulla terrestre (px/s). |
| `visual_size` | `Vector2` | `Vector2(18.0, 10.0)` | Dimensiones base de representación. |
| `display_color` | `Color` | `Color(0.28, 0.12, 0.08, 1.0)` | Color base de representación provisional. |

### 1.2 `TerrainEntityState` (`RefCounted`)
Estado runtime de una entidad orgánica o inorgánica en el terreno, diseñado con ciclo de vida explícito compatible con `Swarm Pooling` (US 3.3.2).

| Field | Type | Default / Constraint | Description |
|---|---|---|---|
| `entity_id` | `StringName` | `&""` | Identificador único de instancia. |
| `config` | `EntitySpeciesConfig` | Non-null | Configuración de especie asociada. |
| `is_active` | `bool` | `true` | `false` cuando está retirada/lista para pool. |
| `cycle_state` | `CycleState` (`int`) | `GROUND_PATROL` | Enum: `GROUND_PATROL=0`, `ABDUCTING=1`, `FREE_FALL=2`, `PROCESSED=3`. |
| `position` | `Vector2` | `Vector2.ZERO` | Posición mundial actual (eje Y `<= ground_y`). |
| `velocity` | `Vector2` | `Vector2.ZERO` | Velocidad actual (px/s). |
| `patrol_min_x` | `float` | `96.0` | Límite izquierdo visible de patrulla (`<= patrol_max_x`). |
| `patrol_max_x` | `float` | `1824.0` | Límite derecho visible de patrulla. |
| `patrol_dir` | `float` | `1.0` (`-1.0` or `1.0`) | Dirección horizontal de patrulla. |
| `ground_y` | `float` | `820.0` | Línea de suelo de referencia. |
| `is_overloaded` | `bool` | `false` | `true` cuando está dentro del haz con `weight_ratio > max_weight_capacity`. |
| `overload_shake_phase` | `float` | `0.0` | Fase acumulada para vibración visual en suelo. |
| `panic_phase_rad` | `float` | `0.0` | Fase acumulada para oscilación pendular `-15°..+15°`. |
| `visual_rotation_rad` | `float` | `0.0` | Rotación visual actual (restablecida a `0.0` en suelo). |
| `visual_scale` | `Vector2` | `Vector2.ONE` | Escala visual actual (estiramiento en aire, `Vector2.ONE` en suelo). |
| `active_voice_slot` | `int` | `-1` (`-1` or `0..2`) | Índice de cupo vocal activo en `AbductionPolyphonyTracker`. |

> **Nota (Fix #4)**: `TerrainEntityState` **no** posee campo de tintado. El color de la presa es siempre `Color.WHITE`; todo el feedback de color reside en `TractorBeamState` (haz + anillo).

**State Transitions (`CycleState`)**:
- `GROUND_PATROL → ABDUCTING`: Entidad orgánica (`is_organic == true`), rayo activo (`is_suction_enabled()`), centro dentro del OBB del haz (`is_point_in_beam(position)`), y `weight_ratio <= max_weight_capacity`.
- `GROUND_PATROL` (con `is_overloaded = true`): Entidad orgánica dentro del haz con `weight_ratio > max_weight_capacity`; permanece en `ground_y` vibrando sin despegar.
- `ABDUCTING → PROCESSED`: Distancia a `hatch_world_origin` (incluyendo segmento del sub-paso) `<= hatch_capture_radius`. Marca `is_active = false`, detiene voz vocal, acredita `BigNumber` reward, incrementa `manual_streak`.
- `ABDUCTING → FREE_FALL`: Rayo apagado/retrayéndose, antimateria `0`, integridad `0`, o entidad sale del volumen efectivo del haz. Detiene voz vocal de inmediato y reinicia `manual_streak = 0` (si fue apagado o liberado en tránsito).
- `FREE_FALL → GROUND_PATROL`: `position.y >= ground_y`. Clampa `position.y = ground_y` (eje vertical exacto del carril), `velocity = Vector2.ZERO`, restablece `visual_rotation_rad = 0.0`, `visual_scale = Vector2.ONE`, `active_voice_slot = -1`, sin otorgar Biomasa. **Fix #4**: si el `position.x` de aterrizaje cae fuera de `[patrol_min_x, patrol_max_x]`, se **re-centran** los límites de patrulla alrededor de `position.x` (conservando el ancho), de modo que la caminata reanuda exactamente desde el punto de contacto sin salto horizontal ni vertical.
- `PROCESSED → GROUND_PATROL`: Vía `reset(...)` para reutilización futura en pool.

### 1.3 `IncursionAbductionParams` (`RefCounted`)
Contrato parametrizado para futuras mejoras de Nave Nodriza con valores base funcionales para Escala 1.

| Field | Type | Default (Scale 1) | Description |
|---|---|---|---|
| `suction_power` | `float` | `320.0` | Rapidez base de elevación (px/s). |
| `min_suction_effectiveness` | `float` | `0.20` | Piso mínimo efectivo de succión (`20%`) dentro del haz. |
| `metabolism_multiplier` | `float` | `1.0` | Multiplicador de Metabolismo (`>= 0.0`). |
| `streak_multiplier` | `float` | `1.0` | Multiplicador de Racha Pura orgánica (`>= 0.0`; neutro `1.0` hasta definir fórmula 5.5.1–5.5.3). |
| `chromosome_multiplier` | `float` | `1.0` | Multiplicador permanente de Cromosomas Mutantes (`>= 0.0`; neutro `1.0` hasta definir fórmula). |
| `max_weight_capacity` | `float` | `1.0` | Capacidad máxima de `weight_ratio` abducible sin sobrecarga. |
| `centering_stiffness` | `float` | `8.0` | Rigidez de centrado suave hacia el eje del haz (`1/s`). |
| `gravity_accel` | `float` | `980.0` | Aceleración gravitacional en caída libre (`px/s²`). |
| `hatch_capture_radius` | `float` | `28.0` | Radio de zona de captura en la compuerta inferior (`px`). |
| `liftoff_vocal_threshold_px` | `float` | `10.0` | Altura mínima sobre `ground_y` para disparar vocalización (`px`). |
| `abduction_speed_multiplier` | `float` | `0.40` | Multiplicador de velocidad de la nave durante abducción activa (`>= 0.0`, finite; `1.0` en reposo). |
| `drag_response` | `float` | `20.0` | Tasa exponencial del amortiguamiento de velocidad de la presa hacia `target_vel` (`1/s`, `>= 0.0`). |
| `lateral_speed_cap_factor` | `float` | `1.25` | Factor de tope de velocidad lateral/tangencial: `suction_power · factor` (`>= 0.0`). |

### 1.4 `AbductionPolyphonyTracker` (`RefCounted`)
Controlador puro de polifonía vocal y ráfagas SFX de trituradora.

| Field / Constant | Type | Value / Constraint | Description |
|---|---|---|---|
| `MAX_PANIC_VOICES` | `int` | `3` | Tope estricto simultáneo de voces de pánico. |
| `MAX_BLENDER_LAYERS` | `int` | `3` | Tope de capas simultáneas del sonido de licuadora. |
| `BLENDER_BURST_DURATION_SEC` | `float` | `0.18` | Duración lógica de cada ráfaga de licuadora para control de polifonía. |
| `MIN_VOCAL_PITCH` / `MAX_VOCAL_PITCH` | `float` | `0.9` / `1.15` | Rango de variación de tono vocal. |
| `_voice_slots` | `Array[StringName]` | Size `3` (`&""` = libre) | Entidad ocupando cada cupo vocal (`0..2`). |
| `_blender_timers` | `Array[float]` | `<= 3` activos | Temporizadores activos de ráfagas de licuadora. |

### 1.5 `AbductionLoopController` & `AbductionFrameEvents` (`RefCounted`)
Orquestador de la simulación de abducción invocado por `IncursionSession.step_frame(...)`.

- **`AbductionLoopController`**:
  - Mantiene `entities: Array[TerrainEntityState]`, `params: IncursionAbductionParams`, `polyphony: AbductionPolyphonyTracker`, `manual_streak: int`.
  - Ejecuta sub-pasos acotados (`MAX_SUBSTEP_DT = 1.0 / 120.0`) para garantizar invariantes a `30 FPS`, `144 FPS` y ante *frame spikes*.
  - Elevación con retención: `target_vel = (−beam_dir · lift_speed) + (lateral_offset · centering_stiffness)`, luego `velocity = velocity.lerp(target_vel, 1 − exp(−params.drag_response · sub_dt))` y tope de componente lateral a `params.suction_power · params.lateral_speed_cap_factor`.
  - Color del haz (Fix #4): cada frame fija `beam_state.has_active_prey` y `beam_state.active_radial_efficiency = min(radial_efficiency)` entre las entidades en `ABDUCTING`; `beam_state.is_overloaded` se mantiene como antes. Las presas no se tiñen (`Color.WHITE`).
  - Expone `has_active_abduction() -> bool` (`true` si existe al menos una entidad en `ABDUCTING`), usado por `IncursionSession` para fijar el frenado `speed_multiplier`.
  - Calcula recompensa determinista: `(base_biomass * size_multiplier * metabolism_multiplier * streak_multiplier * chromosome_multiplier).rounded_min_one()` con redondeo determinista y mínimo de `1` unidad de Biomasa para toda captura orgánica válida (`base_biomass > 0` y multiplicadores `> 0`), sin truncar jamás a `0`; sanea a `BigNumber.zero()` ante entradas inválidas.
- **`AbductionFrameEvents`**:
  - `captured_events: Array[Dictionary]` (`entity_id`, `reward: BigNumber`, `reward_display: String`, `world_pos: Vector2`, `size_multiplier: float`, `is_large: bool`)
  - `released_entity_ids: Array[StringName]`
  - `vocal_started: Array[Dictionary]` (`entity_id`, `species_category: int`, `slot_index: int`, `pitch_scale: float`)
  - `vocal_stopped: Array[Dictionary]` (`entity_id`, `slot_index: int`)
  - `blender_bursts: Array[Dictionary]` (`pitch_scale: float`, `size_multiplier: float`)
  - `beam_overloaded: bool`
  - `streak_reset: bool`

## 2. Static Content Resources (`src/data/`)

### 2.1 `EntitySpeciesDefinition` (`Resource`)
Recurso estático inmutable (`.tres`) para definir categorías de prueba en Zona 1:
- `res://src/data/entities/ant_standard.tres` (Insecto/roedor estándar, `is_organic = true`, `base_biomass = 5`, `size_multiplier = 1.0`, `weight_ratio = 0.25`)
- `res://src/data/entities/cow_large.tres` (Ganado grande, `is_organic = true`, `base_biomass = 25`, `size_multiplier = 2.0`, `weight_ratio = 1.0` — valida frontera exacta `== 1.0` y feedback `>= 2.0`)
- `res://src/data/entities/boulder_beast_heavy.tres` (Presa pesada, `is_organic = true`, `base_biomass = 50`, `size_multiplier = 2.5`, `weight_ratio = 1.25` — valida sobrecarga `> 1.0`)
- `res://src/data/entities/scrap_pebble.tres` (Chatarra inorgánica, `is_organic = false`, `base_biomass = 0`, `size_multiplier = 1.0`, `weight_ratio = 0.5`)

Expone `to_config() -> EntitySpeciesConfig` sin mutar el recurso `.tres`.

## 3. Persistence Compatibility (`SPEC-001`)

- `GameState` y `schema_version` (`1`) permanecen **sin cambios**.
- `IncursionSession.pending_biomass` y `manual_streak` son estado volátil de la incursión activa; al finalizar la incursión, `GameState.apply_incursion_liquidation(session, now_utc)` liquida `pending_biomass` en el guardado persistente conforme a `SPEC-001`.
