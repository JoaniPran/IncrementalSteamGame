---
description: "Task list for feature implementation — Dinámica de Vuelo & Rayo (SPEC-006A)"
---

# Tasks: Dinámica de Vuelo & Rayo — Desplazamiento, Inclinación e Inercia del OVNI

**Input**: Design documents from `specs/SPEC-006A (Dinámica de Vuelo & Rayo)/`

**Prerequisites**: `plan.md` (required), `spec.md` (user stories), `data-model.md`, `contracts/flight-beam-dynamics-contract.md`

**Branch**: `SPEC-006A-dinamica-vuelo-rayo` (trabajo directo sobre la rama activa; **sin sub-ramas por HU**)

**Tests**: **TDD estricto (Red → Green → Refactor)** — obligatorio por `constitution.md` §III y por el plan. Los tests de la Fase 1 se escriben primero y deben **fallar** contra el código actual (`002`) antes de implementar.

**Modo de ejecución**: tareas **atómicas 1:1** (una tarea = un archivo o una verificación), ejecutables en **lotes de hasta 3** sobre la rama activa del spec.

## Format: `[ID] [P?] [Story] Descripción`

- **[P]**: Puede ejecutarse en paralelo (archivos distintos, sin dependencias entre tareas incompletas).
- **[Story]**: Historia de usuario a la que pertenece la tarea (US1 = desplazamiento; US2 = inclinación/inercia). Solo en tareas de las fases de dominio.
- Cada descripción incluye la **ruta exacta del archivo**.

## Path Conventions

- Dominio puro (`RefCounted`, cero `Node`/`SceneTree`/`Input`/Autoloads): `src/core/simulation/`
- Tests GUT espejo (headless): `tests/unit/simulation/`
- Fachada delgada (sin cambios de firma): `src/services/game_session.gd`
- Verificación de cobertura: `tests/tools/verify_core_coverage.gd`
- Sin cambios en `.tscn` (Principio I); solo `.gd` + `.uid` nuevos/modificados.

---

## Fase 1: Tests Unitarios GUT (Red) — lógica pura de `src/core/`

**Propósito**: Escribir primero los tests que fijan los invariantes de `BeamPendulumState`, `UfoFlightState`, `TractorBeamState` e `IncursionSession`. **Deben fallar** contra el código actual (`002`) — clase inexistente, clamp `0.6`, suavizado de 1er orden, pausa que pone `velocity = 0` y tilt que sigue suavizándose.

**Criterio de Red**: al ejecutar `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit`, las suites nuevas/extendidas reportan fallos (método/clase ausente o aserción en rojo).

- [x] T001 [P] [US2] Crear `tests/unit/simulation/test_beam_pendulum_state.gd` (NUEVO, +`.uid`) con tests GUT para `BeamPendulumState` según `data-model.md §1` y `contracts/flight-beam-dynamics-contract.md §1`: solución analítica de forma cerrada del oscilador subamortiguado, equivalencia 30 FPS vs 144 FPS (`BeamPendulumState.angle_rad` final idéntico dentro de tolerancia SC-001), sobreimpulso de escalón ≤ `OVERSHOOT_FRACTION` (FR-010), clamp duro a `[MIN_ANGLE_RAD, MAX_ANGLE_RAD]` con `angular_velocity_rad_per_s = 0.0` al activarse el clamp (FR-011), `reset()`, y saneo de `NaN`/`INF`/`dt <= 0` (no-op) y `dt` acotado a `SimulationEngine.MAX_FRAME_DELTA`. — Issue: #269
- [x] T002 [P] [US2] Extender `tests/unit/simulation/test_ufo_flight_state.gd` según `data-model.md §2`: `UfoFlightState.set_tilt_angle` y `UfoFlightState.derive_tilt_target` acotan estrictamente a ±`MAX_TILT_ANGLE_RAD` (`0.35` rad, G2 — hoy `0.6`/`0.35`), `UfoFlightState.step_tilt_leveling(dt)` converge `tilt_angle_rad → 0` **sin** mover `position`, y `NaN`/`INF` → no-op/`0.0` (FR-014). — Issue: #270
- [x] T003 [P] [US2] Extender `tests/unit/simulation/test_tractor_beam_state.gd` según `data-model.md §3`: `TractorBeamState.pendulum` (retardo + sobreimpulso ≤20%) es la fuente de `beam_tilt_angle_rad`, la geometría (`hatch_world_origin`, `beam_direction`, `beam_axis_ground_intersect`) sigue a `beam_tilt_angle_rad` con la sombra `ground_contact_point` anclada a la vertical (FR-012), `reset_pendulum()`, y los caminos freeze/level/normal de `step()`. — Issue: #271
- [x] T004 [P] [US1] Extender `tests/unit/simulation/test_incursion_session.gd` según `data-model.md §4` y `contracts/flight-beam-dynamics-contract.md §4`: Pausa **congela** `position`/`velocity`/`tilt_angle_rad`/péndulo exactos sin poner `velocity = Vector2.ZERO` (G3), Retirada orbital **nivela** casco y haz a `0` con velocidad `0` (G4), nueva incursión **resetea** `velocity`/`tilt`/péndulo (G5), y **Pausa en plena Retirada orbital** congela sin nivelar y detiene el ascenso (`step_retreat` no nivela si `is_paused`). — Issue: #272

**Checkpoint**: Las 4 suites están en rojo (Red) y documentan el comportamiento objetivo.

---

## Fase 2: Implementación en `src/core/` (Green) + 100% cobertura + `gdlint`

**Propósito**: Implementar el dominio puro para que las suites de la Fase 1 pasen (Green), manteniendo 100% de cobertura en `src/core/` y `gdlint`/`gdformat --check` limpios.

**Criterio de Green**: suites de la Fase 1 en verde; `verify_core_coverage.gd` en PASS; `gdlint` y `gdformat --check` sin hallazgos.

- [ ] T005 [P] [US2] Implementar `src/core/simulation/beam_pendulum_state.gd` (NUEVO, `class_name BeamPendulumState`, `extends RefCounted`, +`.uid`) según `data-model.md §1` y `contracts/flight-beam-dynamics-contract.md §1`: constantes `DAMPING_RATIO`, `NATURAL_FREQUENCY_RAD_PER_S`, `OVERSHOOT_FRACTION`, `MIN_ANGLE_RAD`, `MAX_ANGLE_RAD`; campos `angle_rad`, `angular_velocity_rad_per_s`; `step(target_angle_rad, dt)` por forma cerrada (clamp duro ±0.18, `ω=0` al activarse el clamp), `level_to_zero(dt)`, `reset()`. — Issue: #273
- [ ] T006 [P] [US2] Modificar `src/core/simulation/ufo_flight_state.gd` (+`.uid`) según `data-model.md §2`: unificar `UfoFlightState.MAX_TILT_ANGLE_RAD = 0.35` (eliminar `MAX_DERIVED_TILT_RAD` y el clamp `0.6`), actualizar `derive_tilt_target` y `set_tilt_angle`, y añadir `step_tilt_leveling(dt)` (avanza `_update_tilt` con objetivo `0` sin integrar `position`). — Issue: #274
- [ ] T007 [US2] Modificar `src/core/simulation/tractor_beam_state.gd` (+`.uid`) según `data-model.md §3`: añadir `TractorBeamState.pendulum: BeamPendulumState` (construido en `_init`), eliminar `BEAM_TILT_SMOOTHNESS`, añadir `reset_pendulum()`, y rutar `step()` por los caminos freeze (no avanza péndulo, `force_off()` sin reset)/level (`pendulum.level_to_zero`)/normal (`pendulum.step(coupled_beam_angle(tilt), dt)`). (depende de T005) — Issue: #275
- [ ] T008 [US1] Modificar `src/core/simulation/incursion_session.gd` (+`.uid`) según `data-model.md §4`: `set_paused(true)` **congela** sin poner `velocity = Vector2.ZERO` (apaga haz vía `force_off()` sin resetear péndulo), `step_frame` con dispatch freeze/retirada/normal, `finish`/`step_retreat` nivelan casco (`step_tilt_leveling`) y péndulo (`level_to_zero`) **solo si `is_paused == false`** (en Pausa durante retirada `step_retreat` no nivela ni avanza el ascenso), y nueva incursión arranca con `velocity`/`tilt`/péndulo a `0`. (depende de T005, T006, T007) — Issue: #276
- [ ] T009 Ejecutar `gdlint src/ scenes/ tests/` y `gdformat --check src/ scenes/ tests/` (gdtoolkit) y resolver todos los hallazgos en los archivos nuevos/modificados de esta iteración (Principio II). (requiere T005–T008; paralelo con T010) — Issue: #277
- [ ] T010 Ejecutar `godot --headless -s tests/tools/verify_core_coverage.gd` y confirmar PASS `100.0% coverage & purity` para `res://src/core/` (Principio III). — Issue: #278

**Checkpoint**: dominio puro implementado, en verde, 100% cubierto y con lint/formato limpios.

---

## Fase 3: Integración en escena Godot + commit de `.uid` + suite GUT completa

**Propósito**: Validar que el dominio modificado se integra sin romper la escena/fachada existentes (sin cambios de `.tscn`), generar/emparejar los `.uid`, y correr la suite completa como gate final.

- [ ] T011 Ejecutar `godot --headless --import` y luego `godot --headless --quit` para compilar estrictamente (warnings de tipado en ERROR), validar el grafo de escenas y generar los `.uid` de los archivos nuevos (`beam_pendulum_state.gd.uid`, `test_beam_pendulum_state.gd.uid`). — Issue: #279
- [ ] T012 Ejecutar la suite GUT completa headless: `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit` y confirmar 0 fallos. — Issue: #280
- [ ] T013 Commit atómico (Conventional Commits) sobre `SPEC-006A-dinamica-vuelo-rayo`: emparejar cada `.gd` nuevo/modificado con su `.uid` (`beam_pendulum_state.gd`, `ufo_flight_state.gd`, `tractor_beam_state.gd`, `incursion_session.gd`, y sus tests); si Godot reescribiera algún `.tscn`, commitarlo junto a su `.uid` (Principio VII). — Issue: #281

**Checkpoint**: feature integrada, `.uid` comprometidos, suite GUT completa en verde.

---

## User Stories: metas y criterios de test independiente

| Historia | Prioridad | Meta | Test independiente |
|---|---|---|---|
| **US1 — Desplazamiento físico unificado (mouse + WASD/Flechas)** | P2 | Congelación exacta de vuelo en Pausa (sin `velocity = 0`), bloqueo de entradas en Pausa/Nodriza/Retirada, sin desplazamientos pendientes al reanudar (FR-007, G3). | `test_incursion_session.gd`: pausa congela posición/velocidad exactas, reanudar no acumula, nueva incursión parte de ancla con velocidad `0`. |
| **US2 — Inclinación "tilt/inercia" del casco y desvío pendular del haz** | P2 | Casco acotado a ±0.35 rad (G2), haz con péndulo amortiguado (retardo + sobreimpulso ≤20%, clamp ±0.18), nivelación en retirada y reset en nueva incursión (FR-008..FR-011, FR-013, G1, G4, G5). | `test_beam_pendulum_state.gd` + `test_ufo_flight_state.gd` + `test_tractor_beam_state.gd` + nivelación/reset en `test_incursion_session.gd`. |

> Nota de mapeo: la física de desplazamiento de US1 **ya existe** en `002` y no se reimplementa; `006A` solo refina su semántica de congelación (G3). La inercia pendular (US2) es el trabajo nuevo dominante. Los escenarios de Pausa/Retirada/nueva incursión son compartidos entre ambas historias (US1·AS5, US2·AS6).

---

## Dependencies & Execution Order

### Fase Dependencies

- **Fase 1 (Tests)**: sin dependencias — puede arrancar de inmediato.
- **Fase 2 (Implementación)**: depende de la Fase 1 (los tests fijan el contrato). Dentro de la fase: T007 depende de T005; T008 depende de T005+T006+T007; T010 depende de T005–T008.
- **Fase 3 (Integración)**: depende de la Fase 2 completa (Green + cobertura + lint).

### User Story Dependencies

- **US2 (péndulo)**: requiere `BeamPendulumState` (T005) antes de `TractorBeamState` (T007). Sin dependencia sobre US1.
- **US1 (congelación)**: requiere el cableado de `IncursionSession` (T008) que, a su vez, depende de `UfoFlightState` (T006) y `TractorBeamState` (T007).

### Within Each Story

- Tests (Fase 1) **antes** que implementación (Fase 2), fallando en rojo.
- `BeamPendulumState` antes que `TractorBeamState` (el haz consume el péndulo).
- `UfoFlightState` + `TractorBeamState` antes que `IncursionSession` (la sesión cablea ambos).
- Implementación antes de verificación (cobertura + lint) e integración (Fase 3).

### Parallel Opportunities

- **Fase 1**: T001, T002, T003, T004 — todos `[P]` (archivos de test distintos).
- **Fase 2**: T005 y T006 en paralelo (archivos de dominio distintos, sin dependencia mutua); T009 en paralelo con T010 una vez implementado.
- **Fase 3**: T011–T013 secuenciales (cada uno depende del anterior).

---

## Parallel Example

```bash
# Fase 1 — lote 1 (3 tests en paralelo):
Task: "Crear tests/unit/simulation/test_beam_pendulum_state.gd ..."            # T001
Task: "Extender tests/unit/simulation/test_ufo_flight_state.gd ..."            # T002
Task: "Extender tests/unit/simulation/test_tractor_beam_state.gd ..."          # T003

# Fase 1 — lote 2:
Task: "Extender tests/unit/simulation/test_incursion_session.gd ..."           # T004

# Fase 2 — lote 1 (2 en paralelo):
Task: "Implementar src/core/simulation/beam_pendulum_state.gd ..."             # T005
Task: "Modificar src/core/simulation/ufo_flight_state.gd ..."                  # T006

# Fase 2 — lotes dependientes:
Task: "Modificar src/core/simulation/tractor_beam_state.gd ..."                # T007 (tras T005)
Task: "Modificar src/core/simulation/incursion_session.gd ..."                 # T008 (tras T005-T007)
```

---

## Implementation Strategy

### MVP First

1. **Fase 1 completa** (tests en rojo que fijan el contrato).
2. **Fase 2**: T005 + T006 → T007 → T008 (dominio verde), luego T009 + T010 (calidad).
3. **STOP y VALIDAR**: suite GUT + cobertura + lint.
4. **Fase 3**: integración headless + commit de `.uid`.

### Incremental Delivery

- **Entrega única conjunta (US1 + US2)**: ambas historias se entregan integradas sobre la misma rama `SPEC-006A-dinamica-vuelo-rayo` sin sub-ramas por HU, porque la congelación de `IncursionSession` (US1) depende del péndulo y la nivelación del haz (US2) vía `T008` (depende de `T005+T006+T007`).
- **Hitos internos de validación** (no entregables separados): (1) acotado ±0.35 del casco (`T002 → T006`), (2) péndulo del haz (`T001 → T005 → T007`), (3) congelación/nivelación/reset de sesión (`T004 → T008`). Cada hito cierra con su suite GUT en verde antes de continuar.

### Ejecución en lotes de 3

Todas las tareas son atómicas (1 archivo o 1 verificación) y se ejecutan sobre la rama activa del spec en lotes de hasta 3 tareas `[P]` por tanda, respetando las dependencias `T005 → T007 → T008`.

---

## Notes

- **[P]** = archivos distintos, sin dependencias entre tareas incompletas; no marcar `[P]` en tareas que comparten archivo o dependen de una pendiente.
- **[Story]** mapea cada tarea a US1/US2 para trazabilidad; la Fase 3 (integración/commit) no lleva etiqueta de historia.
- **Citas a `data-model.md`**: cada campo restringido (`BeamPendulumState.angle_rad`, `UfoFlightState.tilt_angle_rad`/`MAX_TILT_ANGLE_RAD`, `TractorBeamState.pendulum`/`beam_tilt_angle_rad`, `IncursionSession.set_paused`/`step_retreat`) se referencia por su `Entidad.campo` canónico en la tarea implementadora; no se duplican las restricciones.
- **Trazabilidad de criterios heredados**: `SC-003` (tiempo de cruce ±5%, FR-006) queda cubierto por el test existente de `002` `test_ufo_flight_state.gd::test_framing_scale_scales_keyboard_speed_proportionally_and_clamps_tilt`, que `006A` conserva y solo actualiza en su parte de clamp de tilt (de `0.6` a `0.35`, T002/T006); no se reimplementa.
- Verificar que los tests fallen antes de implementar (Red) y que el péndulo use **solución analítica de forma cerrada** (no Euler) para la equivalencia 30/144 FPS (FR-015).
- Commit tras cada tarea o lote lógico; detenerse en cualquier checkpoint para validar independientemente.
