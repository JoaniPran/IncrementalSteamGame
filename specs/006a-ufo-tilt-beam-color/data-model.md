# Data Model: Dinámica de Vuelo & Rayo — Desplazamiento, Inclinación e Inercia del OVNI

**Feature**: `SPEC-006A (Dinámica de Vuelo & Rayo)` | **Date**: 2026-12-15 | **Spec**: [spec.md](./spec.md)

Todas las entidades residen en `res://src/core/simulation/` como clases puras `RefCounted` en GDScript 4.4+ estrictamente tipado (cero `Variant` implícito). Se documentan los **cambios** respecto al estado actual de `002` (brechas G1–G5 del `plan.md`).

---

## 1. `BeamPendulumState` (NUEVO — `RefCounted`)

Oscilador armónico amortiguado forzado de **2º orden** que modela la inercia pendular del haz al seguir el ángulo del casco. Sustituye el suavizado exponencial de primer orden (`BEAM_TILT_SMOOTHNESS`) de `TractorBeamState` (G1). Reside en `res://src/core/simulation/beam_pendulum_state.gd`.

**Modelo matemático** (para target constante `θ_t` en el paso):

```text
x = θ − θ_t  (error)
x'' + 2·ζ·ωₙ·x' + ωₙ²·x = 0   (homogéneo, subamortiguado ζ < 1)
```

Solución analítica de forma cerrada (semigrupo exacto, independiente de la subdivisión del tiempo):

```text
α = ζ·ωₙ ;  ω_d = ωₙ·√(1 − ζ²)
A = x(0) ;  B = (x'(0) + α·x(0)) / ω_d
x(t)  = e^(−αt)·(A·cos(ω_d·t) + B·sin(ω_d·t))
x'(t) = e^(−αt)·((B·ω_d − A·α)·cos(ω_d·t) − (A·ω_d + B·α)·sin(ω_d·t))
θ(t)  = clamp(θ_t + x(t), −MAX_ANGLE, MAX_ANGLE)
```

**Constantes de tuning** (valores por defecto, tunables preservando las invariancias):

| Constante | Tipo | Valor | Invariante |
|-----------|------|-------|------------|
| `DAMPING_RATIO` | `float` | `0.6` | `0 < ζ < 1` (subamortiguado → sobreimpulso ≈9.5% < 20%) |
| `NATURAL_FREQUENCY_RAD_PER_S` | `float` | `14.0` | `> 0` |
| `OVERSHOOT_FRACTION` | `float` | `0.20` | `> 0` (cota declarada, cumplida por ζ, verificada en tests) |
| `MIN_ANGLE_RAD` | `float` | `−0.18` | espejo de `TractorBeamState.MAX_BEAM_TILT_RAD` |
| `MAX_ANGLE_RAD` | `float` | `0.18` | espejo de `TractorBeamState.MAX_BEAM_TILT_RAD` |

**Campos de estado**:

| Campo | Tipo | Valor Inicial | Invariante |
|-------|------|---------------|------------|
| `angle_rad` | `float` | `0.0` | Siempre en `[MIN_ANGLE_RAD, MAX_ANGLE_RAD]`; finito |
| `angular_velocity_rad_per_s` | `float` | `0.0` | Finito |

**Operaciones**:

- `step(target_angle_rad: float, dt: float) -> void`: avanza el péndulo hacia `target` usando la forma cerrada. Sanea entradas: `dt` no finito o `≤0` → no-op; `dt` se acota a `SimulationEngine.MAX_FRAME_DELTA` (`0.25 s`); `target` no finito → se trata como `0.0`; `target` se acota a `[MIN_ANGLE_RAD, MAX_ANGLE_RAD]`. Tras integrar, `angle_rad` se **clampa duro** a `[MIN_ANGLE_RAD, MAX_ANGLE_RAD]` y, si el clamp se activó, `angular_velocity_rad_per_s` se fija a `0.0` (garantiza «sin oscilación sostenida» y sin re-inyección de energía en el tope).
- `reset() -> void`: `angle_rad = 0.0`, `angular_velocity_rad_per_s = 0.0` (nueva incursión).
- `level_to_zero(dt: float) -> void`: conveniencia `step(0.0, dt)` para la nivelación durante Retirada orbital.

**Invariancias verificables**:
- **Sobreimpulso** (FR-010): ante un cambio escalón de target, la desviación del pico respecto al target cumple `|pico − target| ≤ OVERSHOOT_FRACTION·|target|` (simétrico para targets positivos y negativos); con `ζ = 0.6` el sobreimpulso intrínseco es `e^(−πζ/√(1−ζ²)) ≈ 9.5%` (< 20%), verificado por test.
- **Tope absoluto** (FR-011): `|angle_rad| ≤ 0.18` en todo paso.
- **Determinismo temporal** (FR-015): dos secuencias con el mismo target por tramos y el mismo tiempo acumulado producen el mismo estado final, independientemente de cuántos pasos `dt` las compongan (30 FPS vs 144 FPS), dentro de la tolerancia `<2%` de SC-001.
- **Sin oscilación sostenida**: el término `e^(−ζωₙt)` garantiza decaimiento; el test verifica asentamiento (sin cruces de cero de velocidad tras el transitorio).

---

## 2. `UfoFlightState` (MODIFICADO — `RefCounted`)

Estado espacial y cinemático del OVNI. La física unificada (mouse+teclado → misma tubería) **ya existe** y se conserva; solo cambian el clamp de tilt (G2) y la nivelación (G4).

| Campo | Tipo | Valor Inicial | Invariante |
|-------|------|---------------|------------|
| `position` | `Vector2` | `IncursionSession.ZONE_1_UFO_SPAWN_ANCHOR` `(960.0, 140.0)` | Siempre dentro de `SafeAirspaceBounds`; congelada en Pausa/Retirada |
| `velocity` | `Vector2` | `Vector2.ZERO` | `Vector2.ZERO` si `distance < 2.0 px` (mouse) o tras desacelerar (teclado); **congelada exacta** en Pausa, `0` en Retirada/nueva incursión |
| `control_mode` | `ControlMode` (`MOUSE=0`, `KEYBOARD=1`) | `ControlMode.MOUSE` | Cambia a `KEYBOARD` ante vector `!= ZERO`; vuelve a `MOUSE` solo si el cursor supera `4.5 px` desde `keyboard_entry_mouse_pos` |
| `target_world_pos` | `Vector2` | `position` | Último objetivo acotado del cursor |
| `keyboard_entry_mouse_pos` | `Vector2` | `position` | Referencia del umbral `4.5 px` |
| `tilt_angle_rad` | `float` | `0.0` | **Acotado estricto a ±0.35 rad** (unificado, G2); derivado de `velocity.x` con suavizado exponencial `k≈8`; **congelado exacto en Pausa**, nivelado a `0` en Retirada, `0` en nueva incursión |
| `framing_scale` | `float` | `1.0` | `> 0.0` (contrato US 3.2.4); escala inválida `≤0` conserva la vigente |
| `speed_multiplier` | `float` | `1.0` | `0.40` en `ABDUCTING`, `1.0` en reposo |

**Constantes de tuning** (tras G2):

| Constante | Tipo | Valor | Nota |
|-----------|------|-------|------|
| `CURSOR_STOP_THRESHOLD_PX` | `float` | `2.0` | zona muerta anti-*jitter* (FR-004) |
| `CURSOR_SOFT_ZONE_PX` | `float` | `64.0` | rampa suave `2px→64px` (FR-003) |
| `MOUSE_RETAKE_THRESHOLD_PX` | `float` | `4.5` | umbral para retomar modo mouse (FR-005) |
| `BASE_KEYBOARD_MAX_SPEED` | `float` | `760.0` | px/s en `framing_scale=1`, escalada por `1/framing_scale` (FR-006) |
| `BASE_KEYBOARD_ACCEL` | `float` | `6000.0` | px/s² (contra-giro en X cuando `desired_velocity.x · velocity.x < 0` usa `decel + accel · 0.5`) |
| `BASE_KEYBOARD_DECEL` | `float` | `4200.0` | px/s² |
| `TILT_PER_SPEED` | `float` | `0.00045` | rad por px/s de `velocity.x` |
| `MAX_TILT_ANGLE_RAD` | `float` | `0.35` | **unificado** (reemplaza a `MAX_DERIVED_TILT_RAD` y elimina el clamp `0.6`) |
| `TILT_SMOOTHNESS` | `float` | `8.0` | tasa exponencial del tilt (1er orden; el casco sigue siendo 1er orden) |

**Operaciones**:
- `step(dt, mouse_world_pos, keyboard_dir, bounds) -> void` (sin cambios de firma): física unificada + `_update_tilt`; `dt` saneado y acotado a `MAX_FRAME_DELTA`.
- `compute_mouse_input_direction(target_pos) -> Vector2`: zona muerta `<2px → ZERO`, rampa `2→64px → strength∈[0,1]`, dirección normalizada (FR-003/FR-004).
- `derive_tilt_target(velocity_x) -> float`: `clampf(velocity_x·TILT_PER_SPEED, −MAX_TILT_ANGLE_RAD, MAX_TILT_ANGLE_RAD)`; `NaN`/`INF → 0.0` (FR-008, FR-014).
- `set_tilt_angle(angle_rad) -> void`: **clamp duro ±0.35 rad** (antes ±0.6); `NaN`/`INF → no-op` (FR-011, G2).
- `set_framing_scale(scale) -> void`: escala `≤0`/no finita conserva la vigente (FR-014).
- `step_tilt_leveling(dt: float) -> void` (**NUEVO**): avanza `_update_tilt` con `velocity = ZERO` (target `0`), **sin mover** `position`. Uso: Retirada orbital (G4).

**Semántica por estado de sesión** (FR-007/FR-013):

| Estado | `position` | `velocity` | `tilt_angle_rad` |
|--------|-----------|-----------|------------------|
| Activa | integra | integra | integra (derivado) |
| Pausa | **congelada** | **congelada exacta** | **congelada exacta** |
| Retirada orbital | **congelada** (asciende visualmente fuera de cuadro) | `0` | **nivelada suave a 0** (`step_tilt_leveling`) |
| Nueva incursión | ancla | `0` | `0` |

---

## 3. `TractorBeamState` (MODIFICADO — `RefCounted`)

Se conserva intacta la máquina de fases, la detección, los colores y la geometría de `002`. Solo cambia el acople del ángulo del haz (G1) y el estado pendular (G5).

**Cambios**:
- Se elimina `BEAM_TILT_SMOOTHNESS = 10.0` (1er orden) y se añade `pendulum: BeamPendulumState` (NUEVO campo).
- `beam_tilt_angle_rad` permanece como campo cacheado (espejo de `pendulum.angle_rad`) y **sigue siendo la fuente de verdad de la geometría** (`_update_geometry`).
- `coupled_beam_angle(tilt: float) -> float` (sin cambios): `clampf(tilt·BEAM_TILT_COUPLING, −MAX_BEAM_TILT_RAD, MAX_BEAM_TILT_RAD)` con `BEAM_TILT_COUPLING = 0.5`, `MAX_BEAM_TILT_RAD = 0.18`.
- `step(dt, input_held, blocked, ufo_pos, tilt_angle_rad, ground_y) -> Array[StringName]` (misma firma, flujo interno actualizado):

```text
safe_dt = saneado/acotado
si congelado (pausa):            # G3 — no avanza el péndulo
    (sin step del péndulo, sin _update_geometry)
    return force_off()            # apaga el haz (comportamiento 002) SIN resetear el péndulo
si retirada orbital:             # G4 — nivela el haz a 0
    pendulum.level_to_zero(safe_dt)
    beam_tilt_angle_rad = pendulum.angle_rad
    _update_geometry(ufo_pos, ground_y)
    return force_off()
si no:                           # camino normal
    pendulum.step(coupled_beam_angle(tilt_angle_rad), safe_dt)
    beam_tilt_angle_rad = pendulum.angle_rad
    _update_geometry(ufo_pos, ground_y)
    ... máquina de fases (DEPLOYING/ACTIVE/RETRACTING/OFF) ...
```

- `force_off() -> Array[StringName]`: **no resetea** el péndulo (solo fase OFF + liberar entidades + `require_fresh_press = true`), para que el ángulo del haz no salte al re-desplegar.
- `reset_pendulum() -> void` (**NUEVO**): `pendulum.reset()` (nueva incursión, G5).

**Constantes vigentes** (alineadas con US 5.1.2): `DEPLOY_DURATION_SEC = 0.06`, `RETRACT_DURATION_SEC = 0.05`, `DEFAULT_HATCH_LOCAL_OFFSET = (0,24)`, `DEFAULT_TOP_WIDTH = 88.0`, `DEFAULT_EFFECTIVE_WIDTH = 88.0`, `DEFAULT_TOP_DEPTH = 72.0`, `DEFAULT_EFFECTIVE_VERTICAL_REACH = 720.0`, `BEAM_TILT_COUPLING = 0.5`, `MAX_BEAM_TILT_RAD = 0.18`, gradiente y colores por peso.

**Transiciones de estado del haz** (sin cambios de `002`):
```text
OFF ──(input_valid && !blocked)──> DEPLOYING (<0.1s) ──(progress>=1)──> ACTIVE
ACTIVE/DEPLOYING ──(input_released && !auto_fire)──> RETRACTING (<0.08s) ──(progress<=0)──> OFF
CUALQUIERA ──(blocked: pause/mothership/antimatter==0/integrity==0)──> OFF (require_fresh_press=true)
```

---

## 4. `IncursionSession` (MODIFICADO — `RefCounted`)

Cablea el nuevo péndulo y corrige la semántica de congelación/nivelación/reset (G3–G5). Sin cambios de firma en su API pública.

**Cambios de estado y cableado**:

- `_init` / `create_zone_1()`: `TractorBeamState.new()` construye internamente su `BeamPendulumState` con estado `0` (satisfecho el reset de nueva incursión, G5).
- `set_paused(paused: bool) -> Array[StringName]`:
  - `paused == true`: **congela** (no se pone `velocity = Vector2.ZERO`, G3); apaga el haz vía `force_off()` (comportamiento `002`) **sin resetear el péndulo**; congela `tilt_angle_rad` (no hay `step` mientras `is_paused`).
  - `paused == false`: reanuda desde el estado congelado sin desplazamientos acumulados.
- `step_frame(dt, mouse_world_pos, keyboard_dir, beam_held) -> Array[StringName]` (dispatch corregido):

```text
safe_dt = saneado/acotado a MAX_FRAME_DELTA
si is_paused:
    # congela vuelo+tilt; el haz se apaga sin mover el péndulo
    beam_state.step(safe_dt, beam_held, true, flight_state.position, flight_state.tilt_angle_rad, ground_y)  # freeze path
si is_finished (retirada):
    flight_state.velocity = Vector2.ZERO                       # FR-007: velocidad 0 en retirada
    flight_state.step_tilt_leveling(safe_dt)                   # G4: nivelar casco a 0
    beam_state.step(safe_dt, beam_held, true, ...)             # G4: nivelar haz a 0 + apagado
si no:
    ... camino normal (física + tilt + péndulo + máquina de fases) ...
```

- `finish(reason)`: mantiene `velocity = Vector2.ZERO`, `is_retreating = true`, `beam_state.force_off()`, y **deja** que `step_retreat` nivele tilt y péndulo a 0 (G4).
- `step_retreat(delta) -> void`: además del avance de `retreat_progress`, ejecuta `flight_state.step_tilt_leveling(delta)` y `beam_state.pendulum.level_to_zero(delta)` (nivelación suave durante la retirada **no pausada**). **Si `is_paused == true` (Pausa en plena retirada), `step_retreat` no nivela ni avanza el ascenso** (congelación exacta, G3).
- `set_ufo_tilt_angle(angle_rad)`: delega en `flight_state.set_tilt_angle` (ahora clamp ±0.35).

**Invariancias de sesión** (FR-007/FR-013/SC-008):

| Evento | `velocity` | `tilt_angle_rad` | `beam_state.pendulum` | posición |
|--------|-----------|------------------|-----------------------|----------|
| Pausa (aun en retirada) | congelada | congelada | congelado | congelada (ascenso detenido) |
| Reanudar | continúa | continúa | continúa | continúa |
| Retirada orbital (no pausada) | `0` | nivela a `0` | nivela a `0` | congelada + ascenso fuera de cuadro |
| Nueva incursión | `0` | `0` | reset (`angle=0`, `ω=0`) | ancla |

---

## 5. Entidades de soporte (sin cambios, referenciadas)

- **`SafeAirspaceBounds`** (`res://src/core/simulation/safe_airspace_bounds.gd`): franja aérea segura; `horizontal_bounded = false` para vuelo horizontal ilimitado en Zona 1 (FR-002). Sin cambios.
- **`SimulationEngine`** (`res://src/core/simulation/simulation_engine.gd`): provee `MAX_FRAME_DELTA = 0.25` (techo por cuadro) y `FIXED_TICK_SECONDS`. Sin cambios.
- **Intención de movimiento unificada** (FR-001): **no** es una entidad nueva; es el `input_direction: Vector2` normalizado calculado por `compute_mouse_input_direction` (mouse) o `keyboard_dir.normalized()` (teclado) y consumido por `_apply_movement_physics`. Componentes opuestas se anulan (`+1` y `−1` → `0`) y la diagonal se normaliza a longitud `≤1` (FR-005, Edge Cases).

---

## 6. Resumen de archivos y deltas

| Archivo (`src/core/simulation/`) | Acción | Deltas clave |
|----------------------------------|--------|--------------|
| `beam_pendulum_state.gd` | **NUEVO** (+`.uid`) | oscilador 2º orden, forma cerrada, clamp ±0.18, `reset`/`level_to_zero` |
| `ufo_flight_state.gd` | MODIFICADO | unificar `MAX_TILT_ANGLE_RAD=0.35`, añadir `step_tilt_leveling`, doc. de congelación |
| `tractor_beam_state.gd` | MODIFICADO | `pendulum` + `reset_pendulum`; eliminar `BEAM_TILT_SMOOTHNESS`; `step` con freeze/level/normal |
| `incursion_session.gd` | MODIFICADO | `set_paused` congela (sin zero), `step_retreat` nivela, dispatch de `step_frame` |

| Archivo (`tests/unit/simulation/`) | Acción | Foco |
|------------------------------------|--------|------|
| `test_beam_pendulum_state.gd` | **NUEVO** (+`.uid`) | forma cerrada, 30 vs 144 FPS, sobreimpulso ≤20%, clamp ±0.18, reset, `NaN`/`INF` |
| `test_ufo_flight_state.gd` | MODIFICADO | clamp ±0.35 estricto, `step_tilt_leveling`, congelación |
| `test_tractor_beam_state.gd` | MODIFICADO | acople pendular (retardo+sobreimpulso), geometría sigue `beam_tilt_angle_rad` |
| `test_incursion_session.gd` | MODIFICADO | pausa congela, retirada nivela, nueva incursión resetea |
