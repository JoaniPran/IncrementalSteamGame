# Data Model: Ciclo Incursión y Nodriza MVP (`004-ciclo-incursion-nodriza`)

**Branch**: `004-ciclo-incursion-nodriza` | **Date**: 2026-12-10 | **Spec**: [spec.md](spec.md)

## 1. Pure Domain Entities (`src/core/`)

### 1.1 `AntimatterReserve` (`RefCounted`) — `src/core/simulation/antimatter_reserve.gd`

Reserva de Antimateria (temporizador de ronda), única fuente de verdad del tiempo de incursión.

| Field / Constant | Type | Default / Constraint | Description |
|---|---|---|---|
| `max_seconds` | `BigNumber` | `20` (mantissa `2.0`, exp `1`; `> 0`, finite) | Capacidad máxima parametrizable (ampliable por Batería Orgánica futura). |
| `remaining_seconds` | `BigNumber` | `= max_seconds` (clon) | Antimateria restante; invariante `BigNumber.zero() <= remaining <= max_seconds`. |
| `drain_state` | `DrainState` (`int`) | `ACTIVE` | Enum: `ACTIVE = 0`, `PAUSED = 1`. |
| `is_depleted()` | `bool` | — | `remaining_seconds <= BigNumber.zero()` (suelo exacto `0`). |
| `percent()` | `float` | `0.0..1.0` | Ratio `remaining / max` convertido a `float` (`mantissa() * 10^exponent()`); 0 si `max <= 0`. |
| `percent_100()` | `float` | `0.0..100.0` | Para la barra del HUD. |
| `FUEL_CRITICAL_THRESHOLD_PERCENT` | `float` | `25.0` | Umbral estricto de combustible crítico (`< 25.0%` y `> 0.0%`). |
| `CRITICAL_ALARM_MAX_INTERVAL_SEC` | `float` | `0.90` | Intervalo máximo entre pitidos al cruzar por debajo de `25.0%`. |
| `CRITICAL_ALARM_MIN_INTERVAL_SEC` | `float` | `0.20` | Intervalo mínimo entre pitidos al acercarse a `0.0%`. |
| `is_critical()` | `bool` | — | `percent_100() > 0.0 and percent_100() < FUEL_CRITICAL_THRESHOLD_PERCENT` y no agotado (`25.0%` → `false`, `0.0%` → `false`). |
| `critical_alarm_interval_sec(percent)` | `float` | `0.20..0.90` | Interpola linealmente el intervalo entre pitidos desde `0.90 s` (en `25%`) hasta `0.20 s` (en `0%`), acotado fuera de rango. |

**Invariantes** (verificables en GUT):
- `remaining_seconds` jamás negativa: `apply_drain` resta con `BigNumber.sub_clamped(BigNumber.from_non_negative(delta))` y clampa con `BigNumber.min_val(remaining, max_seconds)`.
- Delta no finito/negativo saneado a `0.0` (sin descuento).
- `set_paused(true)` congelación exacta: ningún descuento ocurre en `PAUSED`; al reanudar se retoma desde el mismo valor.

### 1.2 `IncursionSession` (extensiones) — `src/core/simulation/incursion_session.gd`

| Field / Constant | Type | Default | Description |
|---|---|---|---|
| `antimatter` | `AntimatterReserve` | `AntimatterReserve.new()` | Compone la reserva (reemplaza `max_antimatter_seconds`/`antimatter_seconds` como fuente de verdad). |
| `FinishReason` | `enum` | `{ AGOTAMIENTO_ANTIMATERIA = 0 }` | Motivo tipado de fin de ronda (extensible a `INTEGRIDAD_CERO` futuro). |
| `finish_reason` | `FinishReason` | — (solo tras `finish`) | Motivo del cierre. |
| `is_retreating` | `bool` | `false` | `true` durante la secuencia de retirada. |
| `is_invulnerable` | `bool` | `false` | `true` durante la retirada (contrato para el sistema de daño futuro). |
| `retreat_progress` | `float` | `0.0` | `0.0..1.0`; avance determinista de la retirada. |
| `RETREAT_DURATION_SECONDS` | `float` | parametrizado (ej. `1.5`) | Duración de la transición de salida. |

**Transiciones de ciclo de vida de la incursión**:
- `ACTIVE → FINISHED`: `apply_antimatter_tick` lleva `antimatter` a `BigNumber.zero()` → `finish(FinishReason.AGOTAMIENTO_ANTIMATERIA)`.
- `finish(reason)`: fija `is_finished = true`, `finish_reason`, `is_retreating = true`, `is_invulnerable = true`, fuerza apagado del rayo (`beam_state.force_off()`), detiene vocales (`abduction_controller.stop_all_vocals()`) y pone `flight_state.velocity = Vector2.ZERO`.
- `FINISHED → RETREATING` → `RETREAT_COMPLETE`: `step_retreat(delta)` incrementa `retreat_progress` con `delta / RETREAT_DURATION_SECONDS` (clamp a `1.0`); las presas en tránsito (`ABDUCTING`) caen por gravedad al quedar el rayo apagado (el `AbductionLoopController` ya transiciona `ABDUCTING → FREE_FALL` cuando `beam_enabled == false`).

### 1.3 `MothershipUpgradeEffects` (`RefCounted`, estático) — `src/core/economy/mothership_upgrade_effects.gd`

Mapeo puro nivel→efecto para las mejoras de la Nave Nodriza.

| Function | Signature | Rule |
|---|---|---|
| `suction_velocity_factor(level)` | `(int) -> float` | `1.0 + 0.25 × maxi(level, 0)` |
| `weight_capacity_factor(level)` | `(int) -> float` | `1.0 + 0.25 × maxi(level, 0)` (mismo factor) |
| `metabolism_factor(level)` | `(int) -> int` | `maxi(level, 0) + 1` (display Nivel 1 → factor 1) |
| `beam_width_factor(level)` | `(int) -> float` | `pow(1.50, clampi(level, 0, 4))` (`1.00×`, `1.50×`, `2.25×`, `3.38×`, `5.06×`) |
| `compute_effective_beam_bottom_width(top_width, level, visible_world_width, max_screen_ratio = 0.45)` | `(float, int, float, float) -> float` | `minf(top_width * beam_width_factor(level), visible_world_width * max_screen_ratio)` (`DEFAULT_TOP_WIDTH = 88.0` px; Nivel 1 tubo vertical `88 px`, Niveles 2–5: `132`, `198`, `297`, `445.5 px` en Escala 1; acotado al `45%` del ancho visible) |
| `compute_effective_beam_depth(top_depth, level, ground_z_span)` | `(float, int, float) -> float` | `minf(top_depth * beam_width_factor(level), ground_z_span)` (`DEFAULT_TOP_DEPTH = 72.0` px; Niveles 1–5 en Escala 1: `72`, `108`, `162`, `243`, `364.5 px`; acotado al `100%` de la franja jugable Z = `400 px` `[560..960]`; contención 1:1 del volumen del cono con semiancho X interpolado `lerp(effective_width, top_width, t) * 0.5` según altura `t ∈ [0, 1]` y `y >= hatch_world_origin.y`, liberando a `FREE_FALL` al salir lateralmente o por altura) |
| `beam_max_simultaneous_targets(level)` | `(int) -> int` | Cupo progresivo de entidades abducidas en simultáneo (`BEAM_MAX_SIMULTANEOUS_TARGETS_BY_LEVEL = [1, 2, 4, 6, 8]` para Niveles 1..5, sincronizado con clústers de US 5.4.2); retención de slots activos sin desalojo y prioridad determinista por distancia elíptica normalizada `(dx/rx)^2 + (dz/rz)^2` + desempate `entity_id` ascendente. Renderizado visual mediante shaders `CanvasItem` aditivos (`blend_add`: `tractor_beam_light.gdshader` + `beam_ground_ring_light.gdshader`) con `beam_anim_time` congelado en Pausa, atenuación progresiva lateral `cone_edge_fade_end_t` en Niveles 3–5 (`0.30 / 0.45 / 0.60`) y elipse proyectada suave de `48` segmentos en paridad 1:1 X+Z. |
| `resolve_params(base, suction_level, metabolism_level, scale_capacity_mult, scale_framing_mult, streak_multiplier, chromosome_multiplier, beam_width_level)` | `(IncursionAbductionParams, int, int, float, float, float, float, int) -> IncursionAbductionParams` | Devuelve **nueva** instancia con `suction_power`, `max_weight_capacity`, `metabolism_multiplier = float(metabolism_factor)`, `beam_width_level`/`beam_width_factor`, `streak_multiplier` (default `1.0`) y `chromosome_multiplier` (default `1.0`); sana niveles negativos a `0` y multiplicadores inválidos a `0.0`. |

**Niveles**: `level` es el nivel interno 0-based de `GameState.upgrade_levels`. Display = `level + 1`. En particular, `metabolism_factor(level)` recibe el nivel **interno** y devuelve el nivel **display** (`interno + 1`), por lo que `factor = nivel` en `FR-013` se refiere al nivel de display (Nivel 1 → ×1.0, Nivel 2 → ×2.0); `suction_velocity_factor`/`weight_capacity_factor` operan sobre el interno (`1 + 0.25 × interno`).

### 1.4 `IncursionAbductionParams` (constantes de referencia)

| Constant | Value | Description |
|---|---|---|
| `BASE_SUCTION_POWER` | `320.0` | `velocidadBase` de elevación (px/s) referenciada por `FR-010`. |
| `BASE_MAX_WEIGHT_CAPACITY` | `1.0` | Capacidad base de `weight_ratio` abducible sin sobrecarga. |

Los campos `suction_power`, `max_weight_capacity` y `metabolism_multiplier` siguen siendo los **efectos** resueltos (floats no negativos, saneados en `sanitize()`).

## 2. Static Content Resources (`src/data/`)

### 2.1 `UpgradeDefinition` `.tres` (inmutables)

| Archivo | `id` | `branch` | `base_cost` | `cost_growth_factor` | `max_level` |
|---|---|---|---|---|---|
| `src/data/upgrades/suction_force.tres` | `&"suction_force"` | `BIOLOGICAL` (Biomasa) | `10` (mantissa `1.0`, exp `1`) | `1.5` | `10` |
| `src/data/upgrades/metabolism.tres` | `&"metabolism"` | `BIOLOGICAL` (Biomasa) | `10` (mantissa `1.0`, exp `1`) | `1.5` | `10` |
| `src/data/upgrades/beam_width.tres` | `&"beam_width"` | `ENGINEERING` (Chatarra / M.I.) | `50` (mantissa `5.0`, exp `1`) | `3.0` | `4` (Nivel 1..5, 4 compras: `50`, `150`, `450`, `1.35K` → `MAX`) |

Ambas se pagan en **Biomasa** (rama `BIOLOGICAL`), se resetean a Nivel 1 en Prestigio y son visibles automáticamente en la Nave Nodriza vía `GameSession.get_upgrade_definitions()`.

## 3. Persistence Compatibility (`SPEC-001`)

- `schema_version` permanece **`2`**; las claves `suction_force`/`metabolism` en `upgrade_levels` son compatibles con el esquema v2 (`Dictionary` de `String → int`), sin migración.
- `GameState.apply_incursion_liquidation(session, now_utc)` liquida `pending_biomass`/`pending_scrap` al banco global (ya implementado) y `SaveStore.write_cycle_update` persiste atómicamente.
- `GameState.apply_upgrade_purchase(...)` ya descuenta el coste exacto en `BigNumber`, incrementa el nivel y actualiza `last_saved_utc`; `apply_prestige_reset(...)` ya resetea BIOLOGICAL/ENGINEERING a `0` (= display Nivel 1) conservando GENETIC/Cromosomas (`FR-016`).

## 4. Relaciones entre entidades

```mermaid
flowchart LR
    GS["GameSession (Autoload)"] -- "resolve_params(snapshot)" --> MUE["MothershipUpgradeEffects"]
    MUE --> PARAMS["IncursionAbductionParams (suction_power, max_weight_capacity, metabolism_multiplier)"]
    GS -- "set_incursion_abduction_params" --> SESSION["IncursionSession"]
    SESSION -- "compose" --> AM["AntimatterReserve"]
    SESSION -- "step_frame" --> CTRL["AbductionLoopController"]
    CTRL -- "_compute_biomass_reward (metabolism_multiplier)" --> BN["BigNumber"]
    SESSION -- "finish(AGOTAMIENTO_ANTIMATERIA)" --> RETREAT["retreat_progress / is_invulnerable"]
    GS -- "apply_incursion_liquidation + write_cycle_update" --> STATE["GameState"]
    STATE --> SAVE["SaveStore (user://saves/)"]
```
