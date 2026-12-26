# Implementation Plan: Deriva Inercial por Tilt y Penalización de Succión por Peso

**Branch**: `develop/sprint-2-006b` | **Date**: 2026-12-17 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/006b-ufo-tilt-beam-color/spec.md`

**Note**: Planificación técnica derivada directamente del `spec.md` aprobado y de la estructura actual del repositorio (`src/`, `tests/`), en estricto alineamiento con `.specify/memory/constitution.md` (`v1.1.0`) y como refinamiento de `006a-ufo-tilt-beam-color` sobre la base ya implementada en `002`/`006a`.

## Summary

Refinar la cinemática del OVNI (`006a`) y la física de abducción (`003`/`007a`) con dos mecánicas nuevas de dominio puro:

1. **Deriva inercial por tilt + sustentación + sobreimpulso** (US 1, Historia 2.2.3): sobre el tilt de casco ya definido en `006a` (`±0.35 rad`, `tilt_angle_rad`), añadir una **deriva lateral** proporcional a la inclinación por encima de `10°` (techo exacto `5%` del ancho visible, saturación en `±0.35 rad`), una **leve sustentación vertical** `∝ sin(inclinación)` (techo `10%` de la franja aérea) y un **sobreimpulso de inversión acotado a `≤20%`**, con doble compuerta de activación (velocidad horizontal `> umbral_deriva` **y** inclinación `> 10°`) y amortiguado completo en `<0.35 s`. Todo determinista (independiente de FPS) y acotado a `SimulationEngine.MAX_FRAME_DELTA = 0.25`.
2. **Penalización porcentual de `PotenciaSuccion` por relación de peso** (US 2, Historia 2.2.4): canonizar la curva lineal `penalización = 90% × ratio` (acotada a `[0, 90%]`) con suelo garantizado de `10%` de la velocidad base en `ratio = 1.0`, sustituyendo el `resistance_factor` de `003`/`007a` como definición autoritativa de la resistencia por peso. El `ratio` canónico se unifica como `weight_ratio / max_weight_capacity` en aritmética BigNumber determinista.

Todo el dominio permanece 100% puro (`RefCounted`) en `src/core/`, desacoplado de nodos visuales, con 100% de cobertura GUT headless y `.uid` comprometidos junto a cada `.gd`.

## Technical Context

**Language/Version**: GDScript `4.x` estrictamente tipado sobre **Godot Engine `4.4.1-stable`**. Cero `Variant` implícito; colecciones tipadas `Array[T]` / `Dictionary[K,V]`; warnings de tipado elevados a `ERROR` en `project.godot`; `gdlint` + `gdformat --check` limpios y `--warnings-as-error`.

**Primary Dependencies**: Binario oficial **Godot `4.4.1-stable`**, **GUT (Godot Unit Test)** (`res://addons/gut/`), `gdtoolkit` (`gdlint` + `gdformat --check`), verificación de cobertura `tests/tools/verify_core_coverage.gd`.

**Storage**: N/A para esta iteración. Deriva, sustentación, amortiguado y penalización son **estado volátil de la incursión activa** (FR-017): no añaden campos a `GameState`, no cambian `schema_version`, no requieren migración ni se ejecutan en progreso offline.

**Testing**: **TDD estricto (Red → Green → Refactor)** con **GUT** en `godot --headless`; **100% de cobertura en `res://src/core/`** verificada por `verify_core_coverage.gd`; equivalencia `30 FPS` vs `144 FPS` (desviación `<2%` del ancho visible, SC-003) y casos de `NaN`/`INF`/potencia `≤0` (SC-007).

**Target Platform**: Desktop PC (Steam: Windows/Linux·SteamOS), plano 2D lateral sobre renderizador `Forward+`, viewport base `1920x1080`.

**Project Type**: Desktop 2D Incremental / Active-Incursion Game (`desktop-game`).

**Performance Goals**: `60–144 FPS` estables con comportamiento cinemático equivalente (deriva, sustentación, amortiguado y ascenso penalizado con desviación `<2%` del ancho visible entre 30 y 144 FPS — SC-003).

**Constraints**: Cero `extends Node`, `SceneTree`, `Input`, `Time` directo o Autoloads en `res://src/core/`; `delta` acotado a `SimulationEngine.MAX_FRAME_DELTA = 0.25`; el cálculo de deriva/sustentación/penalización depende **solo del delta inyectado** (FR-009); commit obligatorio de cada `.uid` junto a su `.gd`/`.tscn` (Principio VII).

**Scale/Scope**: Iteración `006b` (refinamiento de `2.2.3` + `2.2.4`), tocando `UfoFlightState`, `AbductionLoopController`, `IncursionSession` y añadiendo `UfoDriftState` + `SuctionPenalty`, sin cambios de firma en la fachada `GameSession` ni en las escenas `.tscn` existentes.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principio Constitucional | Evaluación Pre-Fase 0 | Reevaluación Post-Fase 1 | Evidencia en Artefactos de Diseño |
| ------------------------ | --------------------- | ------------------------ | --------------------------------- |
| **I. Separación Estricta: Lógica Pura vs. Escenas** | PASS | PASS | `UfoDriftState` y `SuctionPenalty` son `RefCounted` puros; `UfoFlightState`, `AbductionLoopController` e `IncursionSession` siguen siendo `RefCounted` sin `Node`/`Input`/`SceneTree`. Toda I/O pasa por `GameSession` ([ufo-drift-weight-penalty-contract.md](./contracts/ufo-drift-weight-penalty-contract.md)). |
| **II. Estándares Estrictos de GDScript 4.4+** | PASS | PASS | Tipado estático completo (`float`, `Vector2`, `BigNumber`, `bool`), sin `Variant` implícito; `gdlint` + `gdformat --check` limpios y warnings de tipado en `ERROR`. |
| **III. Precisión Matemática, Números Grandes y TDD** | PASS | PASS | `ratio` en aritmética BigNumber (`SuctionPenalty`); saneo determinista de `NaN`/`INF`/potencia `≤0` (FR-012/FR-016); TDD con cobertura 100% en `src/core/`; deriva/sustentación/velocidades finitas y acotadas. |
| **IV. Determinismo Temporal y Progreso Offline** | PASS | PASS | Deriva integrada por **solución analítica de forma cerrada** de 2º orden (semigrupo exacto, espejo de `BeamPendulumState`), acotada a `MAX_FRAME_DELTA = 0.25`; sin consulta al reloj del sistema (FR-009); equivalencia 30/144 FPS; no se ejecuta en offline (FR-017). |
| **V. Persistencia Local, Integridad y Steam Cloud** | PASS | PASS | Sin cambios en `GameState`, `schema_version` ni serialización; deriva/sustentación/penalización efímeras por incursión (FR-017). |
| **VI. Desacoplamiento del SDK (`PlatformService`)** | PASS | PASS | Sin acoplamiento a Steamworks; 100% ejecutable en headless CI. |
| **VII. Flujo en Pareja (Git + Godot 4.4+) y CI/CD** | PASS | PASS | Trabajo directo sobre `develop/sprint-2-006b` con commits atómicos Conventional Commits; emparejamiento estricto `.uid` por cada `.gd` nuevo/modificado. |

**Resultado del Gate Constitucional**: **APROBADO (7/7 Principios en PASS, 0 violaciones)**. Sin entradas en *Complexity Tracking*.

## Project Structure

### Documentation (this feature)

```text
specs/006b-ufo-tilt-beam-color/
├── plan.md                                              # Este documento
├── data-model.md                                        # Fase 1: UfoDriftState, SuctionPenalty, UfoFlightState, AbductionLoopController, IncursionSession
├── contracts/
│   └── ufo-drift-weight-penalty-contract.md             # Fase 1: API pura de deriva y penalización, comandos/signals y transiciones de estado
└── checklists/
    └── requirements.md                                  # (existente) checklist de calidad del spec
```

> Nota de alcance: esta iteración genera `plan.md`, `data-model.md` y `contracts/`; `tasks.md` se produce posteriormente con `/speckit-tasks`. `research.md` y `quickstart.md` quedan fuera de esta entrega; las decisiones técnicas que normalmente irían en `research.md` se consolidan aquí en la sección **Technical Decisions**.

### Source Code (repository root)

```text
res://
├── src/
│   └── core/
│       └── simulation/
│           ├── ufo_drift_state.gd               # (+ .uid) NUEVO: deriva lateral + sustentación + sobreimpulso (2º orden, forma cerrada)
│           ├── suction_penalty.gd               # (+ .uid) NUEVO: curva canónica ratio=weight_ratio/max_weight_capacity → 90%×ratio
│           ├── ufo_flight_state.gd              # (+ .uid) MODIFICADO: integra UfoDriftState, umbrales 25%/5%, freeze/level/reset
│           ├── abduction_loop_controller.gd     # (+ .uid) MODIFICADO: is_heavy unificado + lift_speed = base×(1−0.9×ratio)
│           └── incursion_session.gd             # (+ .uid) MODIFICADO: inyecta ancho visible/franja al drift; finish() resetea deriva
└── tests/
    └── unit/
        └── simulation/
            ├── test_ufo_drift_state.gd          # (+ .uid) NUEVO: forma cerrada, 30 vs 144 FPS, topes 5%/10%, sobreimpulso ≤20%, reset, NaN/INF
            ├── test_suction_penalty.gd          # (+ .uid) NUEVO: ratio=0.10/1.0/1.001, potencia ≤0, NaN/INF, suelo 10%
            ├── test_ufo_flight_state.gd         # (+ .uid) MODIFICADO: doble compuerta, umbrales, integración de deriva, congelación
            ├── test_abduction_loop_controller.gd # (+ .uid) MODIFICADO: penalización individual, adelantamiento, caída por gravedad
            └── test_incursion_session.gd        # (+ .uid) MODIFICADO: retirada anula deriva, nueva incursión resetea
```

**Structure Decision**: se mantiene la frontera física de `constitution.md`: todo el dominio puro en `src/core/simulation/`, tests GUT espejo en `tests/unit/simulation/`, fachada delgada en `src/services/game_session.gd` (sin cambios de firma) y presentación en `src/ui/incursion/` (sin cambios de `.tscn`).

## Architecture & Testing Strategy

- **Flujo conceptual (US 1 — deriva)**: `IncursionZone1` (captura cursor/teclado) → `GameSession.step_incursion_controls(...)` → `IncursionSession.step_frame(...)` → `UfoFlightState.step(...)` (cinemática unificada + tilt derivado) → `UfoDriftState.step(target, dt)` (deriva lateral + sustentación + sobreimpulso) → `position += (velocity + drift.drift_velocity)·dt` → signals tipadas + lectura de estado → actualización visual de `%UfoNode`. El haz (`TractorBeamState`) ya lee `flight_state.position`, por lo que FR-006 (acompañamiento continuo) se cumple por construcción.
- **Flujo conceptual (US 2 — penalización)**: `AbductionLoopController._step_substep(...)` por entidad → `SuctionPenalty.is_overloaded(weight_ratio, max_weight_capacity)` (umbral binario preservado `>1.0`) → si abducible, `lift_speed = suction_power·(0.5+suction_eff) · SuctionPenalty.lift_speed_multiplier(weight_ratio, max_weight_capacity)` (sustituye a `÷ resistance_factor`).
- **Cadena de deriva**: `velocity.x → derive_tilt_target` (clamp ±0.35, 1er orden `k=8`) → `tilt_angle_rad` → `UfoDriftState.compute_target(tilt)` (compuerta `10°`, saturación `±0.35`) → `UfoDriftState.step` (2º orden amortiguado, ζ=0.6, ωₙ=20) → `drift_velocity` → integración en `position`.
- **Estrategia TDD**: `UfoDriftState` y `SuctionPenalty` se implementan primero con tests GUT fallando (Red) que verifican la solución analítica, la equivalencia 30/144 FPS, los topes exactos `5%`/`10%`, el sobreimpulso acotado y el suelo `10%`; luego las extensiones de `UfoFlightState`/`AbductionLoopController`/`IncursionSession`; cierre con `100%` de cobertura en `src/core/` (`verify_core_coverage.gd`), `gdlint` y `gdformat --check`.

## Technical Decisions

1. **Ratio canónico unificado `weight_ratio / max_weight_capacity`** — *Decisión (confirmada con el usuario)*: `weight_ratio` (float, ya normalizado con umbral `1.0` en datos: hormiga `0.25`, vaca `1.0`, roca `1.25`, chatarra `= effective_mass`) es el peso efectivo estático a capacidad base `1.0`; `max_weight_capacity = 1.0 × weight_capacity_factor(nivel)` es la potencia de succión de peso vigente. `ratio = weight_ratio / max_weight_capacity` (BigNumber). *Racional*: sin tocar datos `.tres`, preserva el umbral binario `≤1.0/>1.0` (sobrecarga ⇔ `weight_ratio > max_weight_capacity`, idéntico al código actual orgánico y, por `weight_ratio == effective_mass` en chatarra, al inorgánico) y satisface FR-014 (el ratio baja al subir `max_weight_capacity` con el nivel de succión). *Alternativas descartadas*: `effective_mass/max_weight_capacity` (obliga a repoblar `effective_mass` en `.tres` orgánicos, hoy default `0.5`); `effective_mass/suction_power(320)` (reescala todas las magnitudes y reinterpreta `suction_power`).

2. **La penalización `90%×ratio` REEMPLAZA a `resistance_factor`** — *Decisión (confirmada)*: `velocidad_base = suction_power·(0.5+suction_eff)`; `lift_speed = base × (1 − 0.9×ratio)`. `resistance_factor` se deprecia del cálculo de elevación (queda como dato inerte en `.tres`, sin eliminación masiva). *Racional*: SB-002 y la clarificación 4 establecen que `006b` canoniza el «factor de resistencia según tamaño/peso» de `003`/`007a`; mantener ambos sería doble penalización por el mismo concepto. *Alternativa descartada*: composición `÷resistance_factor × (1−0.9×ratio)` (duplica el efecto de peso).

3. **Deriva como clase pura dedicada `UfoDriftState` con integración de 2º orden de forma cerrada** — *Decisión (confirmada)*: nueva `RefCounted` (espejo de `BeamPendulumState`) que modela `drift_offset` + `drift_velocity` hacia un `target` derivado del tilt, con solución analítica del oscilador subamortiguado (ζ=0.6). *Racional*: aísla la matemática no trivial, permite 100% de cobertura unitaria aislada, y el sobreimpulso ≤20% surge **por diseño** (ζ=0.6 → ≈9.5% < 20%), garantizando determinismo 30/144 FPS (semigrupo exacto) sin Euler FPS-dependiente. *Alternativas descartadas*: inline 1er orden en `UfoFlightState` (sin sobreimpulso natural, requiere clamp discontinuo y determinismo solo dentro de tolerancia); inline 2º orden (acopla la matemática a la cinemática).

4. **Sobreimpulso acotado por diseño del amortiguamiento** — el sobreimpulso de la respuesta escalón de un sistema subamortiguado es `e^(−πζ/√(1−ζ²))`; con `ζ = 0.6` resulta ≈9.5% (< 20%), cumpliendo FR-004 **por construcción** y verificable en tests. Los topes exactos `5%`/`10%` se garantizan con clamp duro determinista por eje (si el clamp se activa, la velocidad de ese eje se fija a `0`). *Racional*: evita clamps post-hoc que introducirían discontinuidades; las cotas son propiedades matemáticas estables.

5. **Sintonía de constantes de deriva** — `DAMPING_RATIO = 0.6`, `NATURAL_FREQUENCY_RAD_PER_S = 20.0` (tiempo de asentamiento ≈ `4/(ζ·ωₙ) ≈ 0.33 s < 0.35 s`, FR-007), `DRIFT_ANGLE_GATE_RAD = deg_to_rad(10.0)`, `MAX_DRIFT_LATERAL_FRACTION = 0.05`, `MAX_DRIFT_LIFT_FRACTION = 0.10`. Valores por defecto, marcados como tunables preservando las invariancias.

6. **Inyección explícita de ancho visible y franja aérea** — *Decisión (confirmada)*: `IncursionSession` calcula `visible_width_px = 1920 × framing_scale` y `airspace_span_px = bounds.max_y − bounds.min_y` y los inyecta vía `UfoFlightState.configure_drift(...) → UfoDriftState.configure(...)`. *Racional*: `UfoFlightState` no conoce el viewport; la inyección explícita evita acoplar el dominio a `SafeAirspaceBounds.DEFAULT_VIEWPORT_SIZE` y mantiene «ancho visible» = ancho real de viewport (no el navegable con márgenes). *Alternativa descartada*: derivar de `bounds.max_x−min_x` (con márgenes → 1728 en vez de 1920).

7. **Umbrales de deriva sobre la velocidad máxima del vehículo (sin el freno de abducción)** — *Decisión (confirmada)*: `umbral_deriva = 25%` y `umbral_reposo = 5%` de `BASE_KEYBOARD_MAX_SPEED × framing_scale` (760 px/s en escala 1 → 190 y 38 px/s), ignorando `speed_multiplier` (0.40 temporal durante abducción). *Racional*: «velocidad máxima vigente» es la del vehículo (propulsores + zoom), no el freno transitorio de la mecánica de abducción.

## Brechas frente al código actual (`006a`/`003`/`007a`)

Diferencias concretas que la implementación debe cerrar (referencia cruzada con `data-model.md`):

| # | Código actual | Requerido por `006b` |
|---|---|---|
| G1 | `UfoFlightState` no tiene deriva; `position += velocity·dt` y `tilt` derivado de `velocity.x` | Integrar `UfoDriftState`: `position += (velocity + drift.drift_velocity)·dt`, con doble compuerta (velocidad >25% **y** tilt >10°) y topes `5%`/`10%` |
| G2 | `AbductionLoopController.is_heavy` usa dos caminos: `effective_mass.lte(max_suction_bn)` (inorgánico) vs `weight_ratio > max_weight_capacity` (orgánico) | Unificar en `SuctionPenalty.is_overloaded(weight_ratio, max_weight_capacity)` |
| G3 | `lift_speed = suction_power·(0.5+eff) / resistance_factor` | `lift_speed = suction_power·(0.5+eff) · (1 − 0.9×ratio)`; `resistance_factor` deprecado |
| G4 | `finish()` no anula deriva (no existe); `step_retreat` nivela tilt y péndulo gradualmente | `finish()` DEBE anular la deriva residual instantáneamente (`drift.reset()`), posición lateral congelada, casco nivelado a 0° (FR-008) |
| G5 | Sin configuración de ancho visible/franja en el dominio de vuelo | `IncursionSession` inyecta `visible_width_px` y `airspace_span_px` al drift en `_init` y `set_framing_scale` |

## Scope Control

- **Incluido**: `UfoDriftState` (nuevo), `SuctionPenalty` (nuevo), integración de deriva/sustentación/sobreimpulso en `UfoFlightState`, unificación de `is_heavy` y curva de penalización en `AbductionLoopController`, inyección de parámetros y anulación de deriva en `IncursionSession`, saneo determinista (FR-012/FR-016) y determinismo temporal por forma cerrada (FR-009), con tests GUT 100% y `.uid` comprometidos.
- **Excluido** (por SB-001/SB-002/SB-003, sin cambios): combate/daño/Integridad y Aborto por Integridad 0 (`4.3.3`, contrato futuro neutro), catálogo definitivo e interfaz de mejoras de la Nave Nodriza (`5.1.1`/`3.2.4`), máquina de fases/colores del haz (`2.2.1`/`2.2.2`), física completa de elevación/sobrecarga de `003`/`007a` (más allá de consumir `max_weight_capacity`/`suction_power` como contratos parametrizados), variante Grande (`5.6.2`) como dato, y el umbral binario `≤1.0/>1.0` (SB-003: inalterado). Todos se conectan mediante los contratos parametrizados ya existentes.
