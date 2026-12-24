# Data Model: Cámara Dinámica 2.5D y Reescalado Proporcional (008)

**Feature**: `008-dynamic-camera-ufo-scaling`  
**Date**: 2026-12-16  
**Scope**: Entidades puras en `src/core/simulation/` y estado persistido en `GameState`

---

## 1. `ScaleProgressionConfig` (`src/core/simulation/scale_progression_config.gd`)

Configuración inmutable/validada de umbrales y factores crecientes por nivel de escala (`1` a `4`).

| Campo / Tabla | Tipo | Valores por defecto (`1 → 4`) | Invariantes |
|---|---|---|---|
| `MIN_SCALE` | `int` | `1` | Constante mínima |
| `MAX_SCALE` | `int` | `4` | Constante máxima (tope limpio) |
| `thresholds` | `Dictionary[int, BigNumber]` | `1: 0`, `2: 400`, `3: 4.000`, `4: 40.000` | No negativo, finito, `t[s+1] > t[s]` |
| `framing_scale` | `Dictionary[int, float]` | `1: 1.0`, `2: 1.25`, `3: 1.6`, `4: 2.1` | Finito, `> 0.0`, estrictamente creciente |
| `ufo_visual_scale` | `Dictionary[int, float]` | `1: 1.0`, `2: 1.35`, `3: 1.85`, `4: 2.5` | Finito, `> 0.0`, estrictamente creciente |
| `beam_width_mult` | `Dictionary[int, float]` | `1: 1.0`, `2: 1.3`, `3: 1.75`, `4: 2.35` | Finito, `> 0.0`, estrictamente creciente |
| `suction_capacity_mult` | `Dictionary[int, float]` | `1: 1.0`, `2: 12.0`, `3: 28.0`, `4: 64.0` | Finito, `> 0.0`, estrictamente creciente; aplica **exclusivamente** a `max_weight_capacity` (no a `suction_power`) |
| `drone_scale_mult` | `Dictionary[int, float]` | `1: 1.0`, `2: 1.5`, `3: 2.25`, `4: 3.5` | Finito, `> 0.0`, estrictamente creciente |

**Métodos de validación y saneamiento**:
- `is_valid() -> bool`: verifica que todas las tablas contengan las claves `1..4` con valores finitos, estrictamente positivos y monotónicamente crecientes.
- `get_drone_scale_mult(scale_level: int) -> float`: retorna el multiplicador saneado para la escala acotada `[1, 4]` (fallback `1.0`).
- Todo getter (`get_framing_scale`, `get_ufo_visual_scale`, `get_beam_width_mult`, `get_suction_capacity_mult`, `get_drone_scale_mult`) sanea `NaN`/`INF`/negativos retornando `1.0` como valor seguro.

---

## 2. `ScaleEvolutionTransition` (`src/core/simulation/scale_evolution_transition.gd`)

Estado de transición temporal congelable en Pausa con soporte de **reanclaje continuo** y acotamiento de `delta`.

| Campo | Tipo | Valor Inicial | Descripción |
|---|---|---|---|
| `DEFAULT_DURATION_SECONDS` | `float` | `1.0` | Duración autoritativa por defecto (reemplaza `0.6 s`) |
| `MIN_DURATION_SECONDS` | `float` | `0.8` | Límite inferior configurable |
| `MAX_DURATION_SECONDS` | `float` | `1.2` | Límite superior configurable |
| `duration_seconds` | `float` | `1.0` | Duración efectiva acotada a `[0.8, 1.2]` |
| `is_active` | `bool` | `false` | Indica si hay una interpolación en curso |
| `from_scale` | `int` | `1` | Escala de origen lógica |
| `to_scale` | `int` | `1` | Escala destino lógica (`1..4`) |
| `elapsed_seconds` | `float` | `0.0` | Tiempo acumulado en la transición vigente |
| `progress` | `float` | `0.0` | Progreso suavizado (`smoothstep`: $t^2(3-2t) \in [0, 1]$) |
| `start_factors` | `ScaleFactors` | `(1.0, 1.0, 1.0, 1.0, 1.0)` | Snapshot continuo de factores al iniciar o reanclar |
| `target_factors` | `ScaleFactors` | `(1.0, 1.0, 1.0, 1.0, 1.0)` | Factores objetivo de `to_scale` |
| `current_factors` | `ScaleFactors` | `(1.0, 1.0, 1.0, 1.0, 1.0)` | Factores interpolados en el cuadro vigente |

### Subestructura `ScaleFactors` (clase interna `RefCounted` o struct tipado)
- `framing_scale: float`
- `ufo_visual_scale: float`
- `beam_width_mult: float`
- `suction_capacity_mult: float`
- `drone_scale_mult: float`

### Máquina de Estados de Transición
```text
IDLE (is_active = false, progress = 0.0 o 1.0)
  │ start(from_scale, to_scale, config) con to_scale > from_scale
  ▼
ACTIVE (elapsed = 0.0, start_factors = factores(from_scale), target_factors = factores(to_scale))
  ├── step(dt, is_paused = true)  ──► sin cambio (congelado exacto)
  ├── step(dt, is_paused = false) ──► safe_dt = clampf(dt, 0.0, MAX_FRAME_DELTA); avanza progress; interpola current_factors
  │     └── si elapsed >= duration_seconds ──► progress = 1.0, current_factors = target_factors, is_active = false (COMPLETED)
  └── start(new_from, new_to, config) con new_to > to_scale (REANCLAJE)
        └── start_factors = current_factors (snapshot continuo), to_scale = new_to,
            target_factors = factores(new_to), elapsed = 0.0, progress = 0.0, emits reanchored = true
```

---

## 3. `CameraFramingPolicy` (`src/core/simulation/camera_framing_policy.gd`)

Política pura de encuadre 2.5D que unifica seguimiento horizontal (deadzone central de 1/3 de `CameraHorizontalFollow`) con zoom `1.0 / framing_scale`, anclaje vertical al horizonte inferior y clamping estricto al escenario 2.5D.

| Parámetro / Estado | Tipo | Valor Inicial | Invariantes |
|---|---|---|---|
| `viewport_size` | `Vector2` | `Vector2(1920.0, 1080.0)` | Ambos componentes finitos `> 0.0` |
| `ground_y` | `float` | `820.0` | Finito; posición del plano del terreno en mundo |
| `world_min_x` / `world_max_x` | `float` | `0.0` / `3840.0` | `world_max_x >= world_min_x` |
| `world_min_y` / `world_max_y` | `float` | `-1600.0` / `1400.0` | Permite expansión hacia arriba en `Escala 4` sin descubrir vacío inferior |
| `world_bounded` | `bool` | `true` | Si `true`, el encuadre jamás rebasa `[world_min, world_max]` |

### Salida por Cuadro (`FramingResult` — `RefCounted`)
- `camera_position: Vector2`: posición `(camera_x, camera_y)` centrada del `Camera2D`.
- `zoom: Vector2`: `Vector2(1.0 / framing_scale, 1.0 / framing_scale)`.
- `visible_world_rect: Rect2`: rectángulo visible exacto en coordenadas del mundo.
- `scroll_active: bool`: si el objetivo cruzó la deadzone horizontal.

**Fórmula de Anclaje Vertical**:
- `base_camera_y = viewport_size.y * 0.5`
- `ground_offset_screen_y = ground_y - base_camera_y`
- `raw_camera_y = ground_y - (ground_offset_screen_y * framing_scale)`
- `visible_half_size = (viewport_size * framing_scale) * 0.5`
- `camera_y = clampf(raw_camera_y, world_min_y + visible_half_size.y, maxf(world_min_y + visible_half_size.y, world_max_y - visible_half_size.y))`

---

## 4. `SafeAirspaceBounds` (`src/core/simulation/safe_airspace_bounds.gd`)

Límites de navegación del OVNI actualizados proporcionalmente con `framing_scale` y `ufo_visual_scale`.

| Campo | Tipo | Cálculo en `from_viewport(...)` | Propósito |
|---|---|---|---|
| `min_x` / `max_x` | `float` | `camera_center_x ± (visible_w * 0.5 - margin_x)` | Evita salir del encuadre o escenario |
| `min_y` | `float` | `visible_top + (top_margin * framing_scale)` | Techo aéreo escalado al cielo expandido |
| `max_y` | `float` | `ground_y - (min_altitude_above_ground * ufo_visual_scale)` | Despeje mínimo para que el casco ampliado no roce el suelo |
| `ground_y` | `float` | `820.0` (saneado) | Plano del terreno |

---

## 5. `TractorBeamState` (`src/core/simulation/tractor_beam_state.gd`)

| Campo / Regla | Tipo | Cálculo | Invariante |
|---|---|---|---|
| `hatch_local_offset` | `Vector2` | `DEFAULT_HATCH_LOCAL_OFFSET * ufo_visual_scale` | Anclaje exacto en la compuerta inferior del casco escalado |
| `effective_width` | `float` | `base_width * beam_width_mult * upgrade_width_mult` | Composición multiplicativa sin mutar niveles de mejora |
| `effective_vertical_reach` | `float` | `maxf(DEFAULT_EFFECTIVE_VERTICAL_REACH * framing_scale, max_altitude_span)` | Alcanza `ground_y` desde cualquier altitud válida |
| `ground_contact_point` | `Vector2` | Intersección exacta del eje inclinado con `y = ground_y` | `ground_contact_point.y == ground_y` sin brechas ni penetración |

---

## 6. `GameState` y `IncursionSession` (Persistencia y Ciclo)

- **`GameState`** (`src/core/simulation/game_state.gd`):
  - `MAX_SCALE_LEVEL = 4` (alineado con `ScaleProgressionConfig.MAX_SCALE`), `scale_level: int` (`1..4`, monotónico dentro del ciclo activo).
  - `irreversible_scrap_floor: BigNumber` (monotónico dentro del ciclo activo, nunca decrece por gasto en Nave Nodriza, daño ni aborto).
  - `upgrade_levels: Dictionary[StringName, int]` (intactos al escalar).
  - `schema_version` y `checksum_sha256` preservados en `SaveStore` (`user://saves/`), separados de `user://settings.cfg`.
- **`IncursionSession`** (`src/core/simulation/incursion_session.gd`):
  - Al iniciar en `Escala N` (`1..4`): `configure_scale_progression(...)` fija `current_scale_level = N`, `framing_scale = config.get_framing_scale(N)`, `scale_transition.is_active = false`, `ufo_visual_scale`, `beam_width_mult`, `airspace_bounds` iniciales y `flight_state.set_scale_altitude(N, true)` (encaje directo en la altura de esa escala, sin animación).
  - Al evolucionar en mitad de ronda: actualiza `current_scale_level`, inicia/reancla `scale_transition`, llama a `flight_state.set_scale_altitude(target, false)` para interpolar suavemente hacia la mayor altura sin desplazar `position.x`, reclasifica amenazas activas mediante `on_scale_level_changed(target)`, mantiene la sombra anclada en `(ufo.position.x, ground_z)` y el rayo extendido hasta `ground_z`, no genera entidades de la zona siguiente en esa ronda, y habilita la zona siguiente en `GameState` para el próximo despliegue.
  - En `Nueva Partida` o `Cosecha Total (Prestigio)`: restaura `scale_level = 1`, `irreversible_scrap_floor = 0` y `framing_scale = 1.0`.
