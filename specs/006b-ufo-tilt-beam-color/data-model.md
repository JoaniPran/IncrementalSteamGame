# Data Model: Deriva Inercial por Tilt y Penalización de Succión por Peso

**Feature**: `006b-ufo-tilt-beam-color` | **Date**: 2026-12-17 | **Spec**: [spec.md](./spec.md)

Todas las entidades residen en `res://src/core/simulation/` como clases puras `RefCounted` en GDScript 4.4+ estrictamente tipado (cero `Variant` implícito). Se documentan los **cambios** respecto al estado actual de `006a` (brechas G1–G5 del `plan.md`).

---

## 1. `UfoDriftState` (NUEVO — `RefCounted`)

Oscilador amortiguado de **2º orden** que modela la deriva inercial lateral (eje X) y la sustentación vertical (eje Y) del OVNI como respuesta al ángulo de inclinación del casco. Reside en `res://src/core/simulation/ufo_drift_state.gd` y es espejo estructural de `BeamPendulumState` (`006a`), pero en `Vector2` y con `target` derivado del tilt (no del acople del haz).

**Modelo matemático** (para `target` constante `T` en el paso; aplicado por eje de forma independiente):

```text
x = offset − T  (error)
x'' + 2·ζ·ωₙ·x' + ωₙ²·x = 0   (homogéneo, subamortiguado ζ < 1)
```

Solución analítica de forma cerrada (semigrupo exacto, independiente de la subdivisión del tiempo):

```text
α = ζ·ωₙ ;  ω_d = ωₙ·√(1 − ζ²)
A = x(0) ;  B = (v(0) + α·x(0)) / ω_d
x(t)  = e^(−αt)·(A·cos(ω_d·t) + B·sin(ω_d·t))
v(t)  = e^(−αt)·((B·ω_d − A·α)·cos(ω_d·t) − (A·ω_d + B·α)·sin(ω_d·t))
offset(t) = clamp(T + x(t), MIN, MAX)   # clamp duro por eje
```

**Cálculo del target** (`compute_target(tilt)`, compuerta de ángulo `10°`, saturación en `±0.35 rad`):

```text
si |tilt| ≤ DRIFT_ANGLE_GATE_RAD (10°):  target = (0, 0)
lateral_frac = clamp((|tilt| − GATE) / (MAX_TILT − GATE), 0, 1)
target.x = sign(tilt) · MAX_LATERAL_PX · lateral_frac
lift_frac   = clamp((sin(|tilt|) − sin(GATE)) / (sin(MAX_TILT) − sin(GATE)), 0, 1)
target.y = −MAX_LIFT_PX · lift_frac        # negativo = hacia arriba (Godot)
```

donde `MAX_LATERAL_PX = 0.05·visible_width_px` y `MAX_LIFT_PX = 0.10·airspace_span_px`.

**Constantes de tuning** (valores por defecto, tunables preservando las invariancias):

| Constante | Tipo | Valor | Invariante |
|-----------|------|-------|------------|
| `DAMPING_RATIO` | `float` | `0.6` | `0 < ζ < 1` (subamortiguado → sobreimpulso ≈9.5% < 20%) |
| `NATURAL_FREQUENCY_RAD_PER_S` | `float` | `20.0` | `> 0`; asentamiento `≈ 4/(ζ·ωₙ) ≈ 0.33 s < 0.35 s` (FR-007) |
| `OVERSHOOT_FRACTION` | `float` | `0.20` | cota declarada (FR-004), cumplida por ζ, verificada en tests |
| `DRIFT_ANGLE_GATE_RAD` | `float` | `deg_to_rad(10.0)` | compuerta de ángulo (FR-002) |
| `MAX_TILT_ANGLE_RAD` | `float` | `0.35` | espejo de `UfoFlightState.MAX_TILT_ANGLE_RAD` (saturación) |
| `MAX_DRIFT_LATERAL_FRACTION` | `float` | `0.05` | `5%` del ancho visible (FR-003, cota exacta) |
| `MAX_DRIFT_LIFT_FRACTION` | `float` | `0.10` | `10%` de la franja aérea (FR-005, cota exacta) |

**Campos de estado**:

| Campo | Tipo | Valor Inicial | Invariante |
|-------|------|---------------|------------|
| `drift_offset` | `Vector2` | `Vector2.ZERO` | `x ∈ [−MAX_LATERAL_PX, +MAX_LATERAL_PX]`; `y ∈ [−MAX_LIFT_PX, 0]`; finito |
| `drift_velocity` | `Vector2` | `Vector2.ZERO` | Finito |
| `visible_width_px` | `float` | `1920.0` | `> 0`, finito |
| `airspace_span_px` | `float` | `580.0` | `> 0`, finito |

**Operaciones**:

- `configure(visible_width_px: float, airspace_span_px: float) -> void`: fija los topes derivados (`MAX_LATERAL_PX`, `MAX_LIFT_PX`). Sanea: valores no finitos o `≤0` se ignoran (conservan el vigente).
- `compute_target(tilt_angle_rad: float) -> Vector2`: devuelve el target de deriva según el tilt; `tilt` no finito → `Vector2.ZERO`; `|tilt| ≤ 10°` → `Vector2.ZERO`.
- `step(target: Vector2, dt: float) -> void`: avanza `drift_offset`/`drift_velocity` hacia `target` por la forma cerrada. Sanea entradas: `dt` no finito o `≤0` → no-op; `dt` se acota a `SimulationEngine.MAX_FRAME_DELTA` (`0.25 s`); `target` con componente no finita → se trata como `0.0` en esa componente; `target` se acota a los topes. Tras integrar, `drift_offset` se **clampa duro por eje** y, si el clamp se activa en un eje, la componente correspondiente de `drift_velocity` se fija a `0.0` (sin re-inyección de energía en el tope, sin oscilación sostenida).
- `level_to_zero(dt: float) -> void`: conveniencia `step(Vector2.ZERO, dt)` (nivelación durante Retirada orbital).
- `reset() -> void`: `drift_offset = Vector2.ZERO`, `drift_velocity = Vector2.ZERO` (nueva incursión / anulación instantánea en Retirada).

**Invariancias verificables**:
- **Tope lateral** (FR-003/SC-002): `|drift_offset.x| ≤ 5% · visible_width_px` en todo paso (cota exacta, sin aproximación).
- **Tope de sustentación** (FR-005/SC-002): `drift_offset.y ∈ [−10%·airspace_span_px, 0]` y `∝ sin(inclinación)` por encima de `10°`, saturando en `±0.35 rad`.
- **Sobreimpulso** (FR-004): ante un escalón de `target`, la desviación del pico cumple `|pico − target| ≤ OVERSHOOT_FRACTION·|target|`; con `ζ = 0.6` el sobreimpulso intrínseco es `e^(−πζ/√(1−ζ²)) ≈ 9.5%` (< 20%), verificado por test de inversión brusca a velocidad máxima.
- **Amortiguado** (FR-007/SC-003): con `ωₙ = 20.0`, la inercia residual se asienta en `< 0.35 s` sin oscilación pendular sostenida (término `e^(−ζωₙt)`).
- **Determinismo temporal** (FR-009/SC-003): dos secuencias con el mismo `target` por tramos y el mismo tiempo acumulado producen el mismo estado final, independientemente de cuántos pasos `dt` las compongan (30 FPS vs 144 FPS), dentro de la tolerancia `<2%` del ancho visible.

---

## 2. `SuctionPenalty` (NUEVO — `RefCounted`)

Definición autoritativa de la curva de penalización por relación de peso (FR-010/FR-012), consumida por `003`/`007a` vía `AbductionLoopController`. Reside en `res://src/core/simulation/suction_penalty.gd`. Es una clase de funciones puras estáticas (sin estado mutable).

**Curva canónica**:

```text
ratio        = weight_ratio ÷ max_weight_capacity        (aritmética BigNumber, no negativa)
penalización = clamp(0.90 · ratio, 0.0, 0.90)            (acotada a [0, 90%])
velocidad    = velocidad_base · (1 − 0.90 · ratio)        (suelo 10% en ratio = 1.0)
```

**Constantes**:

| Constante | Tipo | Valor | Invariante |
|-----------|------|-------|------------|
| `PENALTY_SLOPE` | `float` | `0.90` | pendiente de la curva |
| `PENALTY_CAP` | `float` | `0.90` | cota superior de penalización (`[0, 90%]`) |
| `MIN_LIFT_FRACTION` | `float` | `0.10` | suelo garantizado de velocidad (`10%` en `ratio = 1.0`) |
| `LIGHT_RATIO_THRESHOLD` | `float` | `0.10` | `ratio ≤ 0.10` ⇒ penalización `≤ 9%` |

**Operaciones (estáticas, puras)**:

- `is_overloaded(weight_ratio: float, max_weight_capacity: float) -> bool`:
  - `weight_ratio` no finito o negativo → `true` (FR-012: saneo a sobrecarga).
  - `max_weight_capacity` no finito o `≤ 0.0` → `true` (FR-012: potencia inválida ⇒ anclado en sobrecarga).
  - en caso contrario → `weight_ratio > max_weight_capacity` (umbral binario `≤1.0`/`>1.0` preservado, SB-003).
- `compute_penalty_fraction(weight_ratio: float, max_weight_capacity: float) -> float`: `ratio` en BigNumber (`BigNumber.from_non_negative(weight_ratio).div(BigNumber.from_non_negative(max_weight_capacity))`), convertido a `float` (`mantissa × 10^exponent`), `clampf(0.90·ratio, 0.0, 0.90)`. Precondición: `not is_overloaded(...)`. Entradas inválidas → `0.90` (penalización máxima, sin `NaN`/`INF`).
- `lift_speed_multiplier(weight_ratio: float, max_weight_capacity: float) -> float`: `clampf(1.0 − 0.90·ratio, 0.10, 1.0)`; en `ratio ≤ 0.10` ⇒ `≥ 0.91`, en `ratio = 1.0` ⇒ exactamente `0.10`.

**Invariancias verificables** (SC-004/SC-007):
- `ratio ≤ 0.10` ⇒ penalización `≤ 9%` (ascenso `≈100%` de la base).
- `ratio = 1.0` ⇒ penalización `= 90%` ⇒ velocidad `= 10%` de la base (umbral mínimo positivo, sin suspensión aérea).
- `ratio > 1.0` ⇒ `is_overloaded == true` (fuera del dominio de la curva).
- Cero `NaN`/`INF`/negativos en `ratio`, `penalización` y multiplicador (potencia `≤0` o no finita se sanea a sobrecarga sin cociente infinito).

---

## 3. `UfoFlightState` (MODIFICADO — `RefCounted`)

Estado espacial y cinemático del OVNI. La física unificada (mouse+teclado) y el tilt derivado (`006a`) se conservan; se añade la integración de la deriva (G1).

**Campos nuevos**:

| Campo | Tipo | Valor Inicial | Invariante |
|-------|------|---------------|------------|
| `drift` | `UfoDriftState` | `UfoDriftState.new()` | instancia propia; configurada por `configure_drift` |
| `drift_activation_fraction` | `float` | `0.25` | `umbral_deriva = 25%` de la velocidad máxima (FR-002) |
| `drift_rest_fraction` | `float` | `0.05` | `umbral_reposo = 5%` de la velocidad máxima (FR-007) |

**Constantes nuevas**: `DRIFT_ACTIVATION_FRACTION = 0.25`, `DRIFT_REST_FRACTION = 0.05`, `DRIFT_ANGLE_GATE_RAD = deg_to_rad(10.0)` (espejo de `UfoDriftState`), `MAX_DRIFT_SPEED_FRACTION = 0.15` (tope de velocidad lateral de deriva, `±114 px/s` en Escala 1).

**Operaciones**:

- `configure_drift(visible_width_px: float, airspace_span_px: float) -> void` (**NUEVO**): delega en `drift.configure(...)`.
- `step(dt, mouse_world_pos, keyboard_dir, bounds) -> void` (firma sin cambios): tras `_update_tilt`, ejecuta `_apply_drift(safe_dt, bounds)`.
- `_apply_drift(safe_dt: float, bounds: SafeAirspaceBounds) -> void` (**NUEVO**):

```text
max_h_speed = BASE_KEYBOARD_MAX_SPEED · framing_scale · max(speed_multiplier, 1.0)
activation_speed = DRIFT_ACTIVATION_FRACTION · max_h_speed
speed_blend = smoothstep(activation_speed, max_h_speed, |velocity.x|)
tilt_blend  = smoothstep(DRIFT_ANGLE_GATE_RAD, MAX_TILT_ANGLE_RAD, |tilt_angle_rad|)
target = drift.compute_target(tilt_angle_rad) · (speed_blend · tilt_blend)
drift.step(target, safe_dt)

max_drift_vx = MAX_DRIFT_SPEED_FRACTION · max_h_speed               # ±114 px/s en Escala 1
drift.drift_velocity.x = clampf(drift.drift_velocity.x, -max_drift_vx, max_drift_vx)
applied_vx = drift.drift_velocity.x
si applied_vx · velocity.x < 0.0:
    applied_vx = 0.0                                                # no-oposición en contra-giro
si no y |velocity.x| < DRIFT_REST_FRACTION · max_h_speed:
    applied_vx *= |velocity.x| / (DRIFT_REST_FRACTION · max_h_speed) # atenuación lineal en reposo
position = bounds.clamp_position(position + Vector2(applied_vx, drift.drift_velocity.y) · safe_dt)
```

- `step_drift_leveling(dt: float) -> void` (**NUEVO**): `drift.level_to_zero(dt)` (Retirada orbital; aunque la deriva se anula instantáneamente en `finish()`, se conserva por simetría con `step_tilt_leveling`).
- `reset_drift() -> void` (**NUEVO**): `drift.reset()` (nueva incursión / Retirada).

**Semántica por estado de sesión** (FR-007/FR-008/FR-013):

| Estado | `position` | `velocity` | `tilt_angle_rad` | `drift` |
|--------|-----------|-----------|------------------|---------|
| Activa | integra (vel + drift) | integra | integra (derivado) | integra (compuerta) |
| Pausa | **congelada** | **congelada exacta** | **congelada exacta** | **congelado exacto** |
| Retirada orbital | **congelada lateral** + ascenso | `0` | **nivela a 0** (`step_tilt_leveling`) | **anulado instantáneo** (`reset_drift`) |
| Nueva incursión | ancla | `0` | `0` | `0` (reset) |

---

## 4. `AbductionLoopController` (MODIFICADO — `RefCounted`)

Se conserva la máquina de fases, la polifonía, la geometría y la detección de `003`. Cambia la determinación de sobrecarga (G2) y la fórmula de ascenso (G3).

**Cambios** (en `_step_substep`):

- `is_heavy` unificado (reemplaza los dos caminos actuales — `effective_mass.lte(max_suction_bn)` para inorgánico y `weight_ratio > max_weight_capacity` para orgánico):

```text
is_heavy = SuctionPenalty.is_overloaded(entity.config.weight_ratio, params.max_weight_capacity)
```

- `lift_speed` con penalización canónica (reemplaza `÷ resistance_factor`):

```text
base_lift_speed = params.suction_power · (0.5 + suction_eff)
penalty_mult    = SuctionPenalty.lift_speed_multiplier(entity.config.weight_ratio, params.max_weight_capacity)
lift_speed      = base_lift_speed · penalty_mult
si is_inorganic: lift_speed *= INORGANIC_LIFT_SPEED_MULT        # 0.65, flavor inorgánico de 003 (SB-002)
```

- Se elimina la variable `max_suction_bn = BigNumber.from_non_negative(params.max_weight_capacity)` del inicio del bucle (ya no se usa).
- `resistance_factor` deja de participar en la elevación (deprecado; el campo se conserva en `EntitySpeciesConfig`/`.tres` como dato inerte, sin eliminación masiva).

**Invariancias verificables** (SC-004/SC-005/SC-006):
- Cada entidad evalúa su `ratio` individualmente (FR-013): las ligeras adelantan a las pesadas sin bloquear el haz.
- Ninguna entidad con `ratio ≤ 1.0` queda detenida en el aire (suelo `10%` garantizado, SC-004).
- Liberación (apagar rayo / salir de alcance / aborto / agotamiento) → caída por gravedad inmediata (FR-015, sin cambios de `_step_free_fall`).
- Pausa → posición aérea congelada (sin cambios, vía `is_paused`).

---

## 5. `IncursionSession` (MODIFICADO — `RefCounted`)

Cablea la deriva y su configuración; corrige la semántica de anulación en Retirada (G4/G5). Sin cambios de firma en su API pública.

**Cambios de estado y cableado**:

- `_init` / `create_zone_1()`: `UfoFlightState.new()` construye internamente su `UfoDriftState` con estado `0`; se invoca `_configure_drift()` para inyectar ancho/franja.
- `set_framing_scale(scale)`: tras reconstruir `airspace_bounds`, vuelve a llamar `_configure_drift()` (el ancho visible y la franja dependen de `framing_scale`).
- `_configure_drift() -> void` (**NUEVO**, privado): `flight_state.configure_drift(SafeAirspaceBounds.DEFAULT_VIEWPORT_SIZE.x · framing_scale, airspace_bounds.max_y − airspace_bounds.min_y)`.
- `finish(reason)`: además del comportamiento `006a`, añade `flight_state.reset_drift()` (FR-008: anulación instantánea de la deriva residual, posición lateral congelada).
- `set_paused(paused)`: sin cambios (la deriva se congela porque `step_frame` no avanza `UfoFlightState` mientras `is_paused`).
- `step_retreat(delta)`: mantiene `step_tilt_leveling` y `beam_state.pendulum.level_to_zero` (`006a`); la deriva ya está anulada por `finish()`.

**Invariancias de sesión** (FR-008/FR-013/FR-017):

| Evento | `velocity` | `tilt_angle_rad` | `drift` | posición |
|--------|-----------|------------------|---------|----------|
| Pausa (aun en retirada) | congelada | congelada | congelado | congelada |
| Reanudar | continúa | continúa | continúa | continúa |
| Retirada orbital (no pausada) | `0` | nivela a `0` | **anulado (`0`)** | lateral congelada + ascenso |
| Nueva incursión | `0` | `0` | reset | ancla |

---

## 6. Entidades de soporte (sin cambios, referenciadas)

- **`SafeAirspaceBounds`** (`res://src/core/simulation/safe_airspace_bounds.gd`): fuente de `min_y`/`max_y` (franja aérea) y de `DEFAULT_VIEWPORT_SIZE` (`1920x1080`). Sin cambios.
- **`SimulationEngine`** (`res://src/core/simulation/simulation_engine.gd`): `MAX_FRAME_DELTA = 0.25` (techo por cuadro). Sin cambios.
- **`IncursionAbductionParams`** (`res://src/core/simulation/incursion_abduction_params.gd`): `suction_power`, `max_weight_capacity`, `gravity_accel`, `centering_stiffness`, etc. Sin cambios de firma; `resistance_factor` deja de usarse en la elevación (deprecado).
- **`EntitySpeciesConfig`** (`res://src/core/simulation/entity_species_config.gd`): `weight_ratio` (fuente del ratio canónico), `effective_mass` (queda inerte para sobrecarga, conservado como dato). Sin cambios.
- **`BigNumber`** (`res://src/core/math/big_number.gd`): `div` (retorna `null` en divisor cero), `from_non_negative`. Usado por `SuctionPenalty`. Sin cambios.

---

## 7. Resumen de archivos y deltas

| Archivo (`src/core/simulation/`) | Acción | Deltas clave |
|----------------------------------|--------|--------------|
| `ufo_drift_state.gd` | **NUEVO** (+`.uid`) | oscilador 2º orden `Vector2`, forma cerrada, topes `5%`/`10%`, `compute_target`/`step`/`level_to_zero`/`reset` |
| `suction_penalty.gd` | **NUEVO** (+`.uid`) | `is_overloaded`, `compute_penalty_fraction`, `lift_speed_multiplier` (BigNumber) |
| `ufo_flight_state.gd` | MODIFICADO | campo `drift`, `_apply_drift`, `configure_drift`/`step_drift_leveling`/`reset_drift`, umbrales `25%`/`5%` |
| `abduction_loop_controller.gd` | MODIFICADO | `is_heavy` unificado, `lift_speed = base×(1−0.9×ratio)`, eliminar `resistance_factor` |
| `incursion_session.gd` | MODIFICADO | `_configure_drift`, `finish()` anula deriva, `set_framing_scale` reconfigura |

| Archivo (`tests/unit/simulation/`) | Acción | Foco |
|------------------------------------|--------|------|
| `test_ufo_drift_state.gd` | **NUEVO** (+`.uid`) | forma cerrada, 30 vs 144 FPS, topes `5%`/`10%`, sobreimpulso ≤20%, `reset`, `NaN`/`INF` |
| `test_suction_penalty.gd` | **NUEVO** (+`.uid`) | `ratio=0.10/1.0/1.001`, potencia `≤0`/`NaN`/`INF`, suelo `10%`, curva `90%×ratio` |
| `test_ufo_flight_state.gd` | MODIFICADO | doble compuerta (velocidad+tilt), umbrales `25%`/`5%`, integración de deriva, congelación |
| `test_abduction_loop_controller.gd` | MODIFICADO | penalización individual, adelantamiento de ligeras, caída por gravedad, sobrecarga unificada |
| `test_incursion_session.gd` | MODIFICADO | retirada anula deriva instantánea, pausa congela, nueva incursión resetea |
