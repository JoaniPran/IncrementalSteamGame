# Contract: Dinámica de Vuelo & Rayo — Péndulo del Haz y Transiciones de Estado

**Feature**: `SPEC-006A (Dinámica de Vuelo & Rayo)` | **Date**: 2026-12-15 | **Spec**: [spec.md](./../spec.md)

Este contrato fija las interfaces y los invariantes del dominio puro (`src/core/`) y de la fachada (`GameSession`) para la dinámica de vuelo, la inclinación del casco y la inercia pendular del haz. No introduce cambios de firma en la fachada existente; añade el contrato puro de `BeamPendulumState` y precisa las transiciones de estado de sesión.

---

## 1. Contrato puro: `BeamPendulumState` (`src/core/simulation/beam_pendulum_state.gd`)

```gdscript
class_name BeamPendulumState
extends RefCounted

const DAMPING_RATIO: float = 0.6
const NATURAL_FREQUENCY_RAD_PER_S: float = 14.0
const OVERSHOOT_FRACTION: float = 0.20
const MIN_ANGLE_RAD: float = -0.18
const MAX_ANGLE_RAD: float = 0.18

var angle_rad: float = 0.0
var angular_velocity_rad_per_s: float = 0.0

func step(target_angle_rad: float, dt: float) -> void
func level_to_zero(dt: float) -> void
func reset() -> void
```

### Reglas e invariantes (testeables al 100% en GUT)

- `step(target, dt)`:
  - `dt` no finito o `<= 0.0` → no-op (sin cambio de estado).
  - `dt` se acota a `SimulationEngine.MAX_FRAME_DELTA` (`0.25 s`).
  - `target` no finito (`NaN`/`INF`) → se trata como `0.0`.
  - `target` se acota a `[MIN_ANGLE_RAD, MAX_ANGLE_RAD]` (`±0.18`).
  - Integración por **solución analítica de forma cerrada** del oscilador subamortiguado (ver `data-model.md §1`), no por Euler.
  - `angle_rad` se **clampa duro** a `±0.18` tras integrar; si el clamp se activa, `angular_velocity_rad_per_s = 0.0`.
- **Sobreimpulso** (FR-010): ante un escalón de target, la desviación del pico de `angle_rad` respecto al target cumple `|pico − target| ≤ OVERSHOOT_FRACTION·|target|` (simétrico para targets positivos/negativos; con `ζ = 0.6`, intrínseco ≈9.5% < 20%).
- **Tope absoluto** (FR-011): `|angle_rad| ≤ 0.18` siempre.
- **Determinismo** (FR-015): mismo target por tramos + mismo tiempo acumulado ⇒ mismo estado final, sea cual sea la subdivisión `dt` (30 vs 144 FPS).
- `reset()`: `angle_rad = 0.0`, `angular_velocity_rad_per_s = 0.0`.

---

## 2. Acople del haz al casco (`TractorBeamState`, sin cambios de firma)

```gdscript
static func coupled_beam_angle(tilt: float) -> float   # clampf(tilt * 0.5, -0.18, 0.18)
```

- El ángulo del haz sigue al casco con acople `BEAM_TILT_COUPLING = 0.5` y tope `MAX_BEAM_TILT_RAD = 0.18` (FR-009).
- La **inercia pendular** la aporta `BeamPendulumState` (sustituye al suavizado exponencial de `002`): retardo y leve sobreimpulso en inversiones bruscas, sin oscilación sostenida (FR-010).
- La geometría (`hatch_world_origin`, `beam_direction`, `beam_axis_ground_intersect`) se deriva de `beam_tilt_angle_rad` (espejo de `pendulum.angle_rad`); la sombra (`ground_contact_point`) permanece anclada a la vertical `(ufo.x, ground_y)` (FR-012).

---

## 3. Contrato de fachada (`GameSession` ↔ `IncursionZone1`) — SIN cambios de firma

Los comandos existentes siguen siendo la única vía de entrada. `006A` no añade comandos ni signals nuevas; la UI sigue leyendo el estado cada frame.

```gdscript
func step_incursion_controls(delta: float, mouse_world_pos: Vector2, keyboard_dir: Vector2, beam_held: bool) -> void
func set_incursion_paused(paused: bool) -> void
func set_ufo_tilt_angle(angle_rad: float) -> void          # clamp interno ahora ±0.35 (G2)
func set_incursion_framing_scale(scale: float) -> void     # escala <= 0 conserva la vigente (FR-014)
```

### Señales ya existentes (sin cambios)

```gdscript
signal tractor_beam_phase_changed(phase: int, suction_enabled: bool)
signal tractor_beam_entities_released(entity_ids: Array[StringName])
signal incursion_pause_changed(is_paused: bool)
```

### Lectura de presentación (sin cambios de `.tscn`)

- `_ufo_node.rotation = incursion.flight_state.tilt_angle_rad` (inclinación visual del casco, ±0.35 rad).
- `%TractorBeam` / `%BeamGroundRing` siguen el eje inclinado a partir de `beam_state.beam_tilt_angle_rad` (pendular) y `beam_state.beam_axis_ground_intersect`; `%UfoGroundShadow` anclada a `beam_state.ground_contact_point` (vertical).
- En Pausa la presentación se congela junto al estado (sin pasos del dominio).

---

## 4. Contrato de transiciones de estado de sesión (FR-007 / FR-013 / SC-008)

```text
ESTADO                  position   velocity   tilt casco       péndulo haz       haz (fase)
─────────────────────   ─────────  ─────────  ──────────────   ────────────────  ─────────────
Activa                  integra    integra    integra (deriv)  integra (acople)  normal
Pausa                   CONGELADA  CONGELADA  CONGELADA        CONGELADO         OFF (fresh-press)
Pausa en retirada       CONGELADA  CONGELADA  CONGELADA        CONGELADO         OFF; ascenso DETENIDO
Reanudar                continúa   continúa   continúa         continúa          según input
Retirada (no pausada)   CONGELADA  0          NIVELA→0 suave   NIVELA→0 suave    OFF
Nueva incursión         ancla      0          0                0 (reset)         OFF
```

**Reglas**:
- **Pausa** congela posición, velocidad, inclinación y péndulo **exactos**; apaga el haz (`force_off`) **sin resetear el péndulo** y detiene el ascenso de retirada. Al reanudar no hay desplazamientos acumulados.
- **Retirada orbital** (no pausada): entradas ignoradas, `velocity = 0`, posición congelada con ascenso automático fuera de cuadro; `UfoFlightState.step_tilt_leveling(dt)` y `BeamPendulumState.level_to_zero(dt)` nivelan casco y haz a `0`.
- **Nueva incursión**: `velocity = 0`, `tilt = 0`, `pendulum.reset()` (ángulo y velocidad angular a 0), sin estado residual.

---

## 5. Contratos parametrizados hacia historias futuras (heredados de `002`, sin cambios)

```gdscript
func set_ufo_tilt_angle(angle_rad: float) -> void              # US 2.1.2 (ahora clamp ±0.35)
func set_incursion_framing_scale(scale: float) -> void         # US 3.2.4
func set_tractor_beam_auto_fire(enabled: bool) -> void         # US 5.3.1
func set_tractor_beam_params(effective_width: float, vertical_reach: float, top_width: float = 88.0) -> void  # US 5.1.2 / 6.1.1 / 6.1.2
```

- El factor de escala/zoom, el ángulo de inclinación, el acople del haz y la velocidad máxima se modelan con defaults de **Escala 1** (encuadre 1x, sin mejoras), conforme a las *Assumptions* del spec.
- Estos contratos no implementan sus lógicas propias (SB-001/SB-002); solo alimentan parámetros del dominio puro.

---

## 6. Contrato de saneo determinista (FR-014)

Toda entrada no finita o fuera de dominio se rechaza/sanea **sin propagación silenciosa**:

| Entrada inválida | Comportamiento determinista |
|------------------|-----------------------------|
| `mouse_world_pos` con `NaN`/`INF` | intención de movimiento nula (sin desplazamiento; tilt objetivo `0`) |
| `keyboard_dir` con `NaN`/`INF` o longitud `0` | sin entrada de teclado |
| `dt` con `NaN`/`INF` o `≤ 0` | no-op (sin avance) |
| `dt > 0.25 s` | se acota a `MAX_FRAME_DELTA = 0.25` |
| `framing_scale ≤ 0` o no finito | conserva el valor vigente |
| `set_tilt_angle` con `NaN`/`INF` | no-op (ángulo previo intacto) |

Toda posición, velocidad, inclinación y ángulo del haz resultantes son **finitos y acotados** a sus rangos declarados.
