# Contract: Deriva Inercial por Tilt y Penalización de Succión por Peso

**Feature**: `006b-ufo-tilt-beam-color` | **Date**: 2026-12-17 | **Spec**: [spec.md](./../spec.md)

Este contrato fija las interfaces y los invariantes del dominio puro (`src/core/`) y de la fachada (`GameSession`) para la deriva inercial (US 1) y la penalización por relación de peso (US 2). No introduce cambios de firma en la fachada existente; añade los contratos puros de `UfoDriftState` y `SuctionPenalty` y precisa las transiciones de estado de sesión para la deriva.

---

## 1. Contrato puro: `UfoDriftState` *(ELIMINADO / DEPRECADO)*

> [!NOTE]
> El sistema de deriva lateral/vertical (`UfoDriftState`, `_apply_drift`, `MAX_DRIFT_SPEED_FRACTION`) fue **eliminado** del código. Se conserva únicamente el contrato de `SuctionPenalty` (§2) y las transiciones de sesión sin deriva.

```gdscript
class_name UfoDriftState
extends RefCounted

const DAMPING_RATIO: float = 0.6
const NATURAL_FREQUENCY_RAD_PER_S: float = 20.0
const OVERSHOOT_FRACTION: float = 0.20
const DRIFT_ANGLE_GATE_RAD: float = deg_to_rad(10.0)
const MAX_TILT_ANGLE_RAD: float = 0.35
const MAX_DRIFT_LATERAL_FRACTION: float = 0.05
const MAX_DRIFT_LIFT_FRACTION: float = 0.10

var drift_offset: Vector2 = Vector2.ZERO
var drift_velocity: Vector2 = Vector2.ZERO
var visible_width_px: float = 1920.0
var airspace_span_px: float = 580.0

func configure(visible_width_px: float, airspace_span_px: float) -> void
func compute_target(tilt_angle_rad: float) -> Vector2
func step(target: Vector2, dt: float) -> void
func level_to_zero(dt: float) -> void
func reset() -> void
```

### Reglas e invariantes (testeables al 100% en GUT)

- `configure(w, s)`: `w`/`s` no finitos o `≤ 0` → no-op (conserva el vigente).
- `compute_target(tilt)`:
  - `tilt` no finito → `Vector2.ZERO`.
  - `|tilt| ≤ 10°` → `Vector2.ZERO` (compuerta de ángulo).
  - `target.x = sign(tilt)·(0.05·visible_width_px)·clamp((|tilt|−10°)/(0.35−10°), 0, 1)`.
  - `target.y = −(0.10·airspace_span_px)·clamp((sin|tilt|−sin(10°))/(sin(0.35)−sin(10°)), 0, 1)`.
- `step(target, dt)`:
  - `dt` no finito o `≤ 0` → no-op.
  - `dt` se acota a `SimulationEngine.MAX_FRAME_DELTA` (`0.25 s`).
  - `target` con componente no finita → se trata como `0.0` en esa componente; componente acotada a los topes.
  - Integración por **solución analítica de forma cerrada** de 2º orden (ver `data-model.md §1`), no por Euler.
  - `drift_offset` se **clampa duro por eje** a `x ∈ [−5%w, +5%w]`, `y ∈ [−10%banda, 0]`; si el clamp se activa en un eje, la componente correspondiente de `drift_velocity` se fija a `0.0`.
- **Tope lateral** (FR-003): `|drift_offset.x| ≤ 5% · visible_width_px` siempre (cota exacta).
- **Tope de sustentación** (FR-005): `drift_offset.y ∈ [−10%·airspace_span_px, 0]`, `∝ sin(inclinación)`.
- **Sobreimpulso** (FR-004): `|pico − target| ≤ OVERSHOOT_FRACTION·|target|` (con `ζ=0.6`, intrínseco ≈9.5% < 20%).
- **Amortiguado** (FR-007): asentamiento `< 0.35 s` sin oscilación sostenida.
- **Determinismo** (FR-009): mismo `target` por tramos + mismo tiempo acumulado ⇒ mismo estado final, sea cual sea la subdivisión `dt` (30 vs 144 FPS).
- `reset()`: `drift_offset = Vector2.ZERO`, `drift_velocity = Vector2.ZERO`.

---

## 2. Contrato puro: `SuctionPenalty` (`src/core/simulation/suction_penalty.gd`)

```gdscript
class_name SuctionPenalty
extends RefCounted

const PENALTY_SLOPE: float = 0.90
const PENALTY_CAP: float = 0.90
const MIN_LIFT_FRACTION: float = 0.10
const LIGHT_RATIO_THRESHOLD: float = 0.10

static func is_overloaded(weight_ratio: float, max_weight_capacity: float) -> bool
static func compute_penalty_fraction(weight_ratio: float, max_weight_capacity: float) -> float
static func lift_speed_multiplier(weight_ratio: float, max_weight_capacity: float) -> float
```

### Reglas e invariantes (testeables al 100% en GUT)

- `is_overloaded(w, c)`:
  - `w` no finito o negativo → `true`.
  - `c` no finito o `≤ 0.0` → `true` (FR-012: potencia inválida ⇒ sobrecarga).
  - si no → `w > c` (umbral binario `≤1.0`/`>1.0` preservado, SB-003).
- `compute_penalty_fraction(w, c)` (precondición `not is_overloaded`): `ratio = BigNumber.from_non_negative(w).div(BigNumber.from_non_negative(c))` convertido a `float`; retorna `clampf(0.90·ratio, 0.0, 0.90)`. Entradas inválidas → `0.90`.
- `lift_speed_multiplier(w, c)`: `clampf(1.0 − 0.90·ratio, 0.10, 1.0)`.
- **Fronteras** (SC-004): `ratio ≤ 0.10` ⇒ penalización `≤ 9%`; `ratio = 1.0` ⇒ penalización `= 90%` (velocidad `= 10%`); `ratio > 1.0` ⇒ fuera de dominio (sobrecarga).
- **Saneo** (SC-007): cero `NaN`/`INF`/negativos en `ratio`, penalización y multiplicador.

---

## 3. Integración en `UfoFlightState` (sin cambios de firma)

```gdscript
func configure_drift(visible_width_px: float, airspace_span_px: float) -> void
func step_drift_leveling(dt: float) -> void
func reset_drift() -> void
```

- `_apply_drift(safe_dt, bounds)` (privado, dentro de `step`): mezcla continua `smoothstep` sobre la doble compuerta (`|velocity.x| ∈ [25%, 100%] · max_h_speed` con `max_h_speed = BASE_KEYBOARD_MAX_SPEED · framing_scale · max(speed_multiplier, 1.0)` **y** `|tilt| ∈ [10°, 20°]`); `target = drift.compute_target(tilt) · (speed_blend · tilt_blend)`; `drift.step(target, safe_dt)`. Acota `drift.drift_velocity.x` a `±MAX_DRIFT_SPEED_FRACTION · max_h_speed` (`0.15`, `±114 px/s` en Escala 1); anula `applied_vx = 0.0` cuando se opone al signo de `velocity.x` y lo atenúa linealmente a `0.0` bajo `DRIFT_REST_FRACTION · max_h_speed`; aplica `position = bounds.clamp_position(position + Vector2(applied_vx, drift.drift_velocity.y) · safe_dt)`.
- La lectura `flight_state.position` ya refleja la deriva, por lo que `TractorBeamState` (haz, anillo de contacto) acompaña la posición real de forma continua (FR-006) sin cambios.

---

## 4. Integración en `AbductionLoopController` (sin cambios de firma)

- `is_heavy = SuctionPenalty.is_overloaded(entity.config.weight_ratio, params.max_weight_capacity)` para **toda** entidad (orgánica y chatarra, G2).
- `lift_speed = suction_power·(0.5+suction_eff) · SuctionPenalty.lift_speed_multiplier(weight_ratio, max_weight_capacity)`; si es inorgánica, `lift_speed *= INORGANIC_LIFT_SPEED_MULT` (G3). `resistance_factor` deprecado.
- La liberación y caída por gravedad (`_step_free_fall`), la sobrecarga con sacudida y la polifonía permanecen sin cambios.

---

## 5. Contrato de fachada (`GameSession` ↔ `IncursionZone1`) — SIN cambios de firma

`006b` no añade comandos ni signals nuevas; la UI sigue leyendo el estado cada frame.

```gdscript
func step_incursion_controls(delta: float, mouse_world_pos: Vector2, keyboard_dir: Vector2, beam_held: bool) -> void
func set_incursion_paused(paused: bool) -> void
func set_incursion_framing_scale(scale: float) -> void         # reconfigura deriva (ancho visible/franja)
```

### Señales ya existentes (sin cambios)

```gdscript
signal tractor_beam_phase_changed(phase: int, suction_enabled: bool)
signal tractor_beam_entities_released(entity_ids: Array[StringName])
signal incursion_pause_changed(is_paused: bool)
```

### Lectura de presentación (sin cambios de `.tscn`)

- `_ufo_node.rotation = incursion.flight_state.tilt_angle_rad` (inclinación visual, ±0.35 rad).
- La posición renderizada del OVNI usa `flight_state.position` (que ya incluye la deriva); el haz y el anillo de contacto siguen `beam_state` (anclados a `flight_state.position`).
- En Pausa la presentación se congela junto al estado (sin pasos del dominio).

---

## 6. Contrato de transiciones de estado de sesión (FR-007 / FR-008 / FR-013 / SC-003)

```text
ESTADO                  position                 velocity   tilt casco       deriva (offset/vel)
─────────────────────   ───────────────────────  ─────────  ──────────────   ──────────────────
Activa                  integra (vel + deriva)   integra    integra (deriv)  integra (compuerta)
Pausa                   CONGELADA                CONGELADA  CONGELADA        CONGELADA
Pausa en retirada       CONGELADA                CONGELADA  CONGELADA        CONGELADA; ascenso DETENIDO
Reanudar                continúa                 continúa   continúa         continúa
Retirada (no pausada)   lateral CONGELADA + ascenso  0      NIVELA→0 suave   ANULADA (0) instantánea
Nueva incursión         ancla                    0          0                0 (reset)
```

**Reglas**:
- **Pausa** congela posición, velocidad, inclinación y deriva **exactos**; apaga el haz (`force_off`) sin resetear el péndulo; detiene el ascenso de retirada. Al reanudar no hay desplazamientos acumulados.
- **Retirada orbital** (no pausada): `finish()` **anula instantáneamente** la deriva residual (`drift.reset()`, `drift_velocity = 0`, sin deslizamiento lateral), congela la posición lateral, `velocity = 0`; el casco se nivela a `0°` vía `step_tilt_leveling` y el haz vía `beam_state.pendulum.level_to_zero` (`006a`).
- **Nueva incursión**: `velocity = 0`, `tilt = 0`, `drift.reset()` (offset y velocidad a `0`), sin estado residual.

---

## 7. Contrato de saneo determinista (FR-012 / FR-016 / SC-007)

Toda entrada no finita, negativa o fuera de dominio se rechaza/sanea **sin propagación silenciosa**:

| Entrada inválida | Comportamiento determinista |
|------------------|-----------------------------|
| `dt` con `NaN`/`INF` o `≤ 0` | no-op (sin avance de deriva ni ascenso) |
| `dt > 0.25 s` | se acota a `MAX_FRAME_DELTA = 0.25` |
| `tilt` no finito (deriva) | `target = Vector2.ZERO` (sin deriva) |
| `target` (deriva) con componente no finita | componente tratada como `0.0` |
| `visible_width_px`/`airspace_span_px` no finitos o `≤ 0` | se conserva el valor vigente |
| `weight_ratio` no finito o negativo | `is_overloaded = true` (anclado en sobrecarga) |
| `max_weight_capacity` no finito o `≤ 0` | `is_overloaded = true` (sin cociente infinito) |

Toda posición, velocidad, deriva, sustentación, ratio, penalización y velocidad de ascenso resultantes son **finitos y acotados** a sus rangos declarados.
