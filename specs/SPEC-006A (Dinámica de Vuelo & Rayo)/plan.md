# Implementation Plan: Dinámica de Vuelo & Rayo — Desplazamiento, Inclinación e Inercia del OVNI

**Branch**: `SPEC-006A-dinamica-vuelo-rayo` | **Date**: 2026-12-15 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/SPEC-006A (Dinámica de Vuelo & Rayo)/spec.md`

**Note**: Planificación técnica derivada directamente del `spec.md` aprobado y de la estructura actual del repositorio (`src/`, `tests/`), en estricto alineamiento con `.specify/memory/constitution.md` (`v1.1.0`) y como refinamiento de la iteración `002-ufo-flight-tractor-beam` (enmienda 2026-12-13).

## Summary

Refinar la dinámica de vuelo del OVNI (`US 2.1.1`) y la inclinación física del casco con inercia pendular del rayo (`US 2.1.2`) sobre la base ya implementada en `002`. El código actual (`src/core/simulation/ufo_flight_state.gd`, `tractor_beam_state.gd`) **ya posee** la física unificada mouse+teclado, la zona muerta suave `2px→64px`, el umbral anti-vibración `4.5px` y el tilt derivado (±0.35 rad). Lo que `006A` introduce y formaliza es:

1. **Inercia pendular amortiguada del haz** (nuevo): sustituir el suavizado exponencial de primer orden (`BEAM_TILT_SMOOTHNESS = 10.0`) por un **péndulo/resorte amortiguado de 2º orden** (`BeamPendulumState`) con retardo y leve sobreimpulso (≤20% del ángulo objetivo acoplado, ≈0.036 rad en el tope, siempre dentro de ±0.18 rad).
2. **Acotado estricto del casco a ±0.35 rad**: unificar `MAX_TILT_ANGLE_RAD = 0.6` y `MAX_DERIVED_TILT_RAD = 0.35` en un único clamp `±0.35 rad` (FR-011).
3. **Semántica de congelación/nivelación/reset** (FR-007, FR-013): Pausa congela posición/velocidad/inclinación exactos (hoy el código **pone velocidad a 0** y deja que el tilt siga suavizándose); Retirada orbital nivela el casco y el haz a 0° con velocidad 0; nueva incursión arranca con velocidad 0, inclinación 0 y péndulo reset.
4. **Determinismo e invariancias** (FR-014, FR-015): saneo determinista de `NaN`/`INF`/escala `≤0` y cálculo dependiente solo del `delta` inyectado (tick acotado a `0.25 s`), con **solución analítica de forma cerrada** para el péndulo a fin de garantizar equivalencia 30 FPS vs 144 FPS.

Todo el dominio permanece 100% puro (`RefCounted`) en `src/core/`, desacoplado de nodos visuales, con 100% de cobertura GUT headless.

## Technical Context

**Language/Version**: GDScript `4.x` estrictamente tipado sobre **Godot Engine `4.4.1-stable`**. Cero `Variant` implícito; colecciones tipadas `Array[T]` / `Dictionary[K,V]`; warnings de tipado elevados a `ERROR` en `project.godot` (todos en `=2`); `gdlint` + `gdformat --check` limpios y `--warnings-as-error`.

**Primary Dependencies**: Binario oficial **Godot `4.4.1-stable`**, **GUT (Godot Unit Test)** (`res://addons/gut/`), `gdtoolkit` (`gdlint` + `gdformat --check`), verificación de cobertura `tests/tools/verify_core_coverage.gd`.

**Storage**: N/A para esta iteración. El estado de vuelo, inclinación y péndulo del haz es efímero por incursión y no altera `GameState`, el esquema de guardado (`schema_version`) ni la serialización canónica (coherente con `001`/`002`).

**Testing**: **TDD estricto (Red → Green → Refactor)** con **GUT** en `godot --headless`; **100% de cobertura en `res://src/core/`** verificada por `verify_core_coverage.gd`; equivalencia 30 FPS vs 144 FPS y casos de `NaN`/`INF`.

**Target Platform**: Desktop PC (Steam: Windows/Linux·SteamOS), plano 2D lateral sobre renderizador `Forward+`, viewport base `1920x1080`.

**Project Type**: Desktop 2D Incremental / Active-Incursion Game (`desktop-game`).

**Performance Goals**: `60–144 FPS` estables con comportamiento cinemático equivalente (desviación `< 2%` del ancho visible entre 30 y 144 FPS — SC-001) y tiempo de cruce constante por escala (±5%, SC-003).

**Constraints**: Cero `extends Node`, `SceneTree`, `Input`, `Time` directo o Autoloads en `res://src/core/`; cero `get_node("../...")` en UI; `delta` acotado a `SimulationEngine.MAX_FRAME_DELTA = 0.25`; commit obligatorio de cada `.uid` junto a su `.gd`/`.tscn` (Principio VII).

**Scale/Scope**: Iteración `SPEC-006A` (refinamiento de `2.1.1` + `2.1.2`), tocando `UfoFlightState`, `TractorBeamState`, `IncursionSession` y añadiendo `BeamPendulumState`, sin cambios de firma en la fachada `GameSession` ni en las escenas `.tscn` existentes.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principio Constitucional | Evaluación Pre-Fase 0 | Reevaluación Post-Fase 1 | Evidencia en Artefactos de Diseño |
| ------------------------ | --------------------- | ------------------------ | --------------------------------- |
| **I. Separación Estricta: Lógica Pura vs. Escenas** | PASS | PASS | `BeamPendulumState` es `RefCounted` puro; las extensiones de `UfoFlightState`, `TractorBeamState` e `IncursionSession` siguen siendo `RefCounted` sin `Node`/`Input`/`SceneTree`. Toda I/O pasa por `GameSession` ([flight-beam-dynamics-contract.md](./contracts/flight-beam-dynamics-contract.md)). |
| **II. Estándares Estrictos de GDScript 4.4+** | PASS | PASS | Tipado estático completo (`float`, `Vector2`, `bool`, enums tipados), sin `Variant` implícito; `gdlint` + `gdformat --check` limpios y warnings de tipado en `ERROR`. |
| **III. Precisión Matemática, Números Grandes y TDD** | PASS | PASS | Saneo determinista de `NaN`/`INF`/escala `≤0` (FR-014); TDD con cobertura 100% en `src/core/`; invariancias de ángulo/velocidad acotadas y finitas. |
| **IV. Determinismo Temporal y Progreso Offline** | PASS | PASS | Péndulo integrado por **solución analítica de forma cerrada** (semigrupo exacto del oscilador amortiguado), acotado a `MAX_FRAME_DELTA = 0.25`, garantizando equivalencia 30/144 FPS sin consultar el reloj del sistema (FR-015). |
| **V. Persistencia Local, Integridad y Steam Cloud** | PASS | PASS | Sin cambios en `GameState`, `schema_version` ni serialización; estado de vuelo/péndulo efímero por incursión. |
| **VI. Desacoplamiento del SDK (`PlatformService`)** | PASS | PASS | Sin acoplamiento a Steamworks; 100% ejecutable en headless CI. |
| **VII. Flujo en Pareja (Git + Godot 4.4+) y CI/CD** | PASS | PASS | Trabajo directo sobre `SPEC-006A-dinamica-vuelo-rayo` con commits atómicos Conventional Commits; emparejamiento estricto `.uid` por cada `.gd` nuevo/modificado. |

**Resultado del Gate Constitucional**: **APROBADO (7/7 Principios en PASS, 0 violaciones)**. Sin entradas en *Complexity Tracking*.

## Project Structure

### Documentation (this feature)

```text
specs/SPEC-006A (Dinámica de Vuelo & Rayo)/
├── plan.md                                      # Este documento
├── data-model.md                                # Fase 1: BeamPendulumState, UfoFlightState, TractorBeamState, IncursionSession
├── tasks.md                                     # (generado por /speckit-tasks) tareas T001–T013 con issues vinculados
├── contracts/
│   └── flight-beam-dynamics-contract.md         # Fase 1: API pura del péndulo, comandos/signals y transiciones de estado
└── checklists/
    ├── requirements.md                          # (existente) checklist de calidad del spec
    └── constitution.md                          # (existente) checklist de cumplimiento constitucional (CHK001–CHK038)
```

> Nota de alcance: la Fase 0/1 de esta iteración generó `plan.md`, `data-model.md` y `contracts/`; `tasks.md` se produce posteriormente con `/speckit-tasks`. `research.md` y `quickstart.md` quedan fuera de esta entrega; las decisiones técnicas que normalmente irían en `research.md` se consolidan aquí en la sección **Technical Decisions**.

### Source Code (repository root)

```text
res://
├── src/
│   └── core/
│       └── simulation/
│           ├── beam_pendulum_state.gd          # (+ .uid) NUEVO: oscilador amortiguado 2º orden (forma cerrada)
│           ├── ufo_flight_state.gd             # (+ .uid) MODIFICADO: clamp tilt unificado ±0.35, step_tilt_leveling()
│           ├── tractor_beam_state.gd           # (+ .uid) MODIFICADO: usa BeamPendulumState (reemplaza BEAM_TILT_SMOOTHNESS)
│           └── incursion_session.gd            # (+ .uid) MODIFICADO: congelación/nivelación/reset de vuelo+tilt+péndulo
└── tests/
    └── unit/
        └── simulation/
            ├── test_beam_pendulum_state.gd     # (+ .uid) NUEVO: forma cerrada, 30 vs 144 FPS, sobreimpulso, clamp, reset, NaN/INF
            ├── test_ufo_flight_state.gd        # (+ .uid) MODIFICADO: clamp ±0.35 estricto, nivelación, congelación
            ├── test_tractor_beam_state.gd      # (+ .uid) MODIFICADO: acople pendular (retardo+sobreimpulso), geometría
            └── test_incursion_session.gd       # (+ .uid) MODIFICADO: pausa congela, retirada nivela, nueva incursión resetea
```

**Structure Decision**: se mantiene la frontera física de `constitution.md`: todo el dominio puro en `src/core/simulation/`, tests GUT espejo en `tests/unit/simulation/`, fachada delgada en `src/services/game_session.gd` (sin cambios de firma) y presentación en `src/ui/incursion/` (sin cambios de `.tscn`).

## Architecture & Testing Strategy

- **Flujo conceptual**: `IncursionZone1` (captura cursor/teclado y proyección pantalla→mundo) → `GameSession.step_incursion_controls(...)` → `IncursionSession.step_frame(...)` → `UfoFlightState.step(...)` (cinemática unificada + tilt derivado) y `TractorBeamState.step(...)` → `BeamPendulumState.step(...)` (ángulo del haz) → signals tipadas + lectura de estado → actualización visual de `%UfoNode` (`rotation = flight_state.tilt_angle_rad`), `%TractorBeam` y `%BeamGroundRing` (siguen el eje inclinado, sombra anclada a la vertical).
- **Cadena de tilt**: `velocity.x → derive_tilt_target` (clamp ±0.35, 1er orden exponencial `k=8`) → `tilt_angle_rad` → `coupled_beam_angle = clamp(tilt·0.5, ±0.18)` → `BeamPendulumState` (2º orden amortiguado, ζ=0.6, sobreimpulso ≤20%) → `beam_tilt_angle_rad` → geometría del haz.
- **Estrategia TDD**: `BeamPendulumState` se implementa primero con tests GUT fallando (Red) que verifican la solución analítica, la equivalencia 30/144 FPS, el sobreimpulso acotado y el clamp duro; luego las extensiones de `UfoFlightState`/`TractorBeamState`/`IncursionSession`; cierre con `100%` de cobertura en `src/core/` (`verify_core_coverage.gd`), `gdlint` y `gdformat --check`.

## Technical Decisions

1. **Péndulo del haz como clase pura dedicada** — *Decisión (confirmada con el usuario)*: nueva `BeamPendulumState` (`RefCounted`) en `src/core/simulation/`, encapsulando estado de 2º orden (ángulo + velocidad angular) y consumida por `TractorBeamState`. *Racional*: aísla la matemática no trivial del oscilador, permite 100% de cobertura unitaria sin acoplar `TractorBeamState`, y mantiene un único dueño del estado pendular. *Alternativas descartadas*: integrar el estado inline en `TractorBeamState` (menos modular, más difícil de testear en aislamiento).

2. **Acotado estricto del casco a ±0.35 rad** — *Decisión (confirmada)*: eliminar `MAX_TILT_ANGLE_RAD = 0.6` y `MAX_DERIVED_TILT_RAD = 0.35`, unificando en `MAX_TILT_ANGLE_RAD = 0.35` usado por el tilt derivado y por el setter manual `set_tilt_angle`. *Racional*: FR-011 exige el acotado estricto a ±0.35 en todo momento; el clamp 0.6 era un punto de inyección que ya no tiene cabida. *Alternativas descartadas*: conservar 0.6 solo para inyección futura (dejaría FR-011 sin garantía estricta en el setter).

3. **Integración por solución analítica de forma cerrada** — *Decisión (confirmada)*: el péndulo se avanza por la solución exacta del oscilador armónico amortiguado forzado (subamortiguado ζ<1), no por Euler. *Racional*: la solución homogénea compone exactamente entre pasos (propiedad de semigrupo), por lo que 30 FPS y 144 FPS producen la misma trayectoria para un mismo target por tramos; Euler semi-implícito sería dependiente del FPS y violaría SC-007. *Alternativas descartadas*: integración semi-implícita de Euler por frame (FPS-dependiente); dos filtros exponenciales en cascada (no producen sobreimpulso, que es un requisito explícito de FR-010).

4. **Sobreimpulso acotado por diseño del amortiguamiento** — el sobreimpulso de la respuesta escalón de un sistema subamortiguado es `e^(−πζ/√(1−ζ²))`; con `ζ = 0.6` resulta ≈9.5% (< 20%), cumpliendo FR-010 **por construcción** y verificable en tests. El tope absoluto `±0.18 rad` se garantiza con un clamp duro determinista. *Racional*: evita clamps post-hoc que introducirían discontinuidades en la derivada; la cota es una propiedad matemática estable, no un parche.

5. **Sintonía de constantes del péndulo** — `DAMPING_RATIO = 0.6`, `NATURAL_FREQUENCY_RAD_PER_S = 14.0` (valores por defecto, marcados como tunables). *Racional*: ζ=0.6 da "ligero retardo + leve sobreimpulso" (primer pico ≈0.28 s, asentamiento ≈0.48 s) sin oscilación sostenida (decaimiento exponencial `e^(−ζωₙt)`), coherente con "barrido por delante/detrás de la vertical" de US 2.1.2.

## Brechas frente al código actual (`002`)

Estas son las diferencias concretas que la implementación debe cerrar (referencia cruzada con `data-model.md`):

| # | Código actual (`002`) | Requerido por `006A` |
|---|---|---|
| G1 | `TractorBeamState` suaviza el ángulo con `lerpf(..., 1−exp(−BEAM_TILT_SMOOTHNESS·dt))` (1er orden, sin sobreimpulso) | Sustituir por `BeamPendulumState` (2º orden, retardo + sobreimpulso ≤20%, clamp ±0.18) |
| G2 | `MAX_TILT_ANGLE_RAD = 0.6` (setter manual) / `MAX_DERIVED_TILT_RAD = 0.35` (derivado) | Unificar en un único clamp `±0.35 rad` |
| G3 | `set_paused(true)` hace `flight_state.velocity = Vector2.ZERO` y el tilt sigue suavizándose en pasos posteriores | Pausa debe **congelar** posición/velocidad/tilt/péndulo exactos (sin pasos) |
| G4 | `finish()`/`step_retreat()` no nivelan el tilt (queda congelado en su último valor) | Retirada orbital nivela casco y péndulo suavemente a 0°, con velocidad 0 y posición congelada |
| G5 | El péndulo no existe; el estado de tilt del haz se hereda por el suavizado continuo | Nueva incursión debe resetear ángulo+velocidad angular del péndulo a 0 |

## Scope Control

- **Incluido**: `BeamPendulumState` (nuevo), acotado estricto del casco ±0.35, inercia pendular del haz (retardo + sobreimpulso ≤20% dentro de ±0.18), congelación/nivelación/reset de vuelo+tilt+péndulo en Pausa/Retirada/nueva incursión, saneo determinista (FR-014) y determinismo temporal por forma cerrada (FR-015), con tests GUT 100% y `.uid` comprometidos.
- **Excluido** (por SB-001/SB-002, sin cambios): la activación/proyección/detección del rayo tractor en sí (US 2.2.1, de `002`), la máquina de fases del haz, colores/gradiente radial, física de elevación/abducción y liquidación (US 3.1.1/3.2.2), evolución de escala/cámara (US 3.2.4), disparo automático (US 5.3.1), mejoras de propulsores/ancho/alcance (US 6.1.1/6.1.2) y remapeo de teclas (SB-002). Todos se conectan mediante los contratos parametrizados ya existentes.
