---
description: "Task list for feature implementation — Deriva Inercial por Tilt y Penalización de Succión por Peso (SPEC-006B)"
---

# Tasks: Deriva Inercial por Tilt y Penalización de Succión por Peso

**Input**: Design documents from `specs/006b-ufo-tilt-beam-color/`

**Prerequisites**: `plan.md` (required), `spec.md` (user stories), `data-model.md`, `contracts/ufo-drift-weight-penalty-contract.md`

**Branch**: trabajo directo sobre la rama activa de este spec (`develop/sprint-2-006b`). **Sin sub-ramas por HU.**

**Tests**: **TDD estricto (Red → Green → Refactor)** — obligatorio por `constitution.md` §III y por el plan. Los tests de la Fase 1 se escriben primero y deben **fallar** contra el código actual (`006a`/`003`/`007a`) antes de implementar.

**Modo de ejecución**: tareas **atómicas 1:1** (una tarea = un archivo o una verificación), ejecutables en **lotes de hasta 3** sobre la rama activa del spec.

## Format: `[ID] [P?] [Story] Descripción`

- **[P]**: Puede ejecutarse en paralelo (archivos distintos, sin dependencias entre tareas incompletas).
- **[Story]**: Historia de usuario a la que pertenece la tarea (US1 = deriva inercial por tilt; US2 = penalización de succión por peso). Solo en tareas de las fases de dominio.
- Cada descripción incluye la **ruta exacta del archivo**.

## Path Conventions

- Dominio puro (`RefCounted`, cero `Node`/`SceneTree`/`Input`/`Time`/Autoloads): `src/core/simulation/`
- Tests GUT espejo (headless): `tests/unit/simulation/`
- Fachada delgada (`src/services/game_session.gd`): **sin cambios de firma** (Principio I / contrato §5).
- Verificación de cobertura: `tests/tools/verify_core_coverage.gd`
- Sin cambios en `.tscn` (Principio I); solo `.gd` + `.uid` nuevos/modificados.

---

## Fase 1: Tests Unitarios GUT (Red) — lógica pura de `src/core/`

**Propósito**: Escribir primero los tests que fijan los invariantes de `UfoDriftState`, `SuctionPenalty`, `UfoFlightState`, `AbductionLoopController` e `IncursionSession`. **Deben fallar** contra el código actual — `UfoDriftState`/`SuctionPenalty` inexistentes, `UfoFlightState` sin deriva (`position += velocity·dt`, G1), `AbductionLoopController` con `is_heavy` de dos caminos y `lift_speed ÷ resistance_factor` (G2/G3), `IncursionSession.finish()` sin anular deriva (G4) y sin inyectar ancho/franja (G5).

**Criterio de Red**: al ejecutar `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit`, las suites nuevas/extendidas reportan fallos (clase/método ausente o aserción en rojo).

- [x] T001 [P] [US1] Crear `tests/unit/simulation/test_ufo_drift_state.gd` (NUEVO, +`.uid`) con tests GUT para `UfoDriftState` según `data-model.md §1` y `contracts/ufo-drift-weight-penalty-contract.md §1`: constantes `UfoDriftState.DAMPING_RATIO=0.6` (`0<ζ<1`), `UfoDriftState.NATURAL_FREQUENCY_RAD_PER_S=20.0`, `UfoDriftState.OVERSHOOT_FRACTION=0.20`, `UfoDriftState.DRIFT_ANGLE_GATE_RAD=deg_to_rad(10.0)`, `UfoDriftState.MAX_TILT_ANGLE_RAD=0.35`, `UfoDriftState.MAX_DRIFT_LATERAL_FRACTION=0.05`, `UfoDriftState.MAX_DRIFT_LIFT_FRACTION=0.10`; estado inicial `UfoDriftState.drift_offset=Vector2.ZERO`, `UfoDriftState.drift_velocity=Vector2.ZERO`, `UfoDriftState.visible_width_px=1920.0`, `UfoDriftState.airspace_span_px=580.0`; `configure(w,s)` (no-op ante no-finitos/`≤0`, conserva vigente); `compute_target(tilt)` (compuerta `|tilt|≤10°→Vector2.ZERO`, saturación en `MAX_TILT_ANGLE_RAD`, `target.x=sign(tilt)·MAX_LATERAL_PX·clamp((|tilt|−GATE)/(MAX_TILT−GATE),0,1)`, `target.y=−MAX_LIFT_PX·clamp((sin|tilt|−sin(GATE))/(sin(MAX_TILT)−sin(GATE)),0,1)`, tilt no-finito→`Vector2.ZERO`); `step(target,dt)` por **forma cerrada de 2º orden** (espejo de `BeamPendulumState`), `dt` no-finito/`≤0`→no-op, `dt` acotado a `SimulationEngine.MAX_FRAME_DELTA`, target no-finito→`0.0` por componente, **clamp duro por eje** con `drift_velocity=0.0` en el eje clampeado; `level_to_zero(dt)`; `reset()`. Cubrir topes exactos `5%`/`10%` (FR-003/FR-005), sobreimpulso `≤OVERSHOOT_FRACTION` (FR-004), asentamiento `<0.35 s` (FR-007), determinismo 30 vs 144 FPS con desviación `<2%` (FR-009/SC-003) y saneo `NaN`/`INF` (SC-007). Invocar **todos** los métodos públicos (`configure`, `compute_target`, `step`, `level_to_zero`, `reset`) para satisfacer `verify_core_coverage.gd`. — Issue #290

- [x] T002 [P] [US2] Crear `tests/unit/simulation/test_suction_penalty.gd` (NUEVO, +`.uid`) con tests GUT para `SuctionPenalty` (estáticas puras) según `data-model.md §2` y `contracts/ufo-drift-weight-penalty-contract.md §2`: constantes `SuctionPenalty.PENALTY_SLOPE=0.90`, `SuctionPenalty.PENALTY_CAP=0.90`, `SuctionPenalty.MIN_LIFT_FRACTION=0.10`, `SuctionPenalty.LIGHT_RATIO_THRESHOLD=0.10`; `is_overloaded(w,c)` (`w` no-finito/negativo→`true`; `c` no-finito/`≤0`→`true`; si no → `w>c`, umbral binario SB-003); `compute_penalty_fraction(w,c)` (ratio BigNumber `w÷c`→float, `clampf(0.90·ratio,0.0,0.90)`, entradas inválidas→`0.90`); `lift_speed_multiplier(w,c)` (`clampf(1.0−0.90·ratio,0.10,1.0)`; `ratio≤0.10→≥0.91`; `ratio=1.0→exacto 0.10`). Cubrir fronteras `ratio=0.10/0.11/1.0/1.001` (SC-004), recálculo FR-014/SC-005 (mismo `weight_ratio` con `max_weight_capacity` creciente ⇒ `lift_speed_multiplier` creciente y penalización decreciente) y cero `NaN`/`INF`/negativos (SC-007). Invocar **todos** los métodos públicos (`is_overloaded`, `compute_penalty_fraction`, `lift_speed_multiplier`). — Issue #291

- [x] T003 [P] [US1] Extender `tests/unit/simulation/test_ufo_flight_state.gd` según `data-model.md §3` y `contracts/ufo-drift-weight-penalty-contract.md §3`: constantes nuevas `UfoFlightState.DRIFT_ACTIVATION_FRACTION=0.25`, `UfoFlightState.DRIFT_REST_FRACTION=0.05`, `UfoFlightState.DRIFT_ANGLE_GATE_RAD`; campos `UfoFlightState.drift` (`UfoDriftState`), `UfoFlightState.drift_activation_fraction=0.25`, `UfoFlightState.drift_rest_fraction=0.05`; `configure_drift(w,s)` delega en `drift.configure`; doble compuerta en `step` (`|velocity.x| > 0.25·(BASE_KEYBOARD_MAX_SPEED·framing_scale)` **y** `|tilt_angle_rad| > 10°`) con `position += (velocity + drift.drift_velocity)·dt` y trayectoria recta por debajo del umbral (FR-001/FR-002); `step_drift_leveling(dt)`; `reset_drift()`. Invocar `configure_drift`, `step_drift_leveling`, `reset_drift` para cobertura. — Issue #292

- [x] T004 [P] [US2] Extender `tests/unit/simulation/test_abduction_loop_controller.gd` según `data-model.md §4` y `contracts/ufo-drift-weight-penalty-contract.md §4`: `is_heavy` unificado vía `SuctionPenalty.is_overloaded(entity.config.weight_ratio, params.max_weight_capacity)` para orgánicas y chatarra (G2); `lift_speed = suction_power·(0.5+suction_eff)·SuctionPenalty.lift_speed_multiplier(weight_ratio, max_weight_capacity)` sustituye a `÷ resistance_factor` (G3), con `×INORGANIC_LIFT_SPEED_MULT` para inorgánico; fronteras `ratio=0.10` (≈100% base), `ratio=1.0` (10% base, suelo garantizado), `ratio=1.001` (no despega, sobrecarga); penalización individual (ligeras adelantan, FR-013), liberación→caída por gravedad (FR-015), pausa congelada. Actualizar los tests existentes que asumen `÷ resistance_factor` o `effective_mass.lte(max_suction_bn)` para inorgánico. — Issue #293

- [x] T005 [P] [US1] Extender `tests/unit/simulation/test_incursion_session.gd` según `data-model.md §5` y `contracts/ufo-drift-weight-penalty-contract.md §6`: `finish()` **anula instantáneamente** la deriva (`flight_state.reset_drift()`, `drift_velocity=0`, sin deslizamiento lateral) con posición lateral congelada y casco nivelado a `0°` (FR-008/G4); `set_framing_scale(scale)` reconfigura deriva (`visible_width_px=1920·scale`, `airspace_span_px=max_y−min_y`, G5); nueva incursión resetea deriva/sustentación a `0` sin estado residual (FR-008); Pausa congela deriva (incluso en plena Retirada, `step_retreat` no avanza si `is_paused`). — Issue #294

**Checkpoint**: Las 5 suites están en rojo (Red) y documentan el comportamiento objetivo.

---

## Fase 2: Implementación en `src/core/` (Green) + 100% cobertura + `gdlint`

**Propósito**: Implementar el dominio puro para que las suites de la Fase 1 pasen (Green), manteniendo 100% de cobertura en `src/core/` y `gdlint`/`gdformat --check` limpios.

**Criterio de Green**: suites de la Fase 1 en verde; `verify_core_coverage.gd` en PASS; `gdlint` y `gdformat --check` sin hallazgos.

- [x] T006 [P] [US1] Implementar `src/core/simulation/ufo_drift_state.gd` (NUEVO, `class_name UfoDriftState`, `extends RefCounted`, +`.uid`) según `data-model.md §1` y `contracts/ufo-drift-weight-penalty-contract.md §1`: constantes y campos (valores exactos de la tabla §1); `configure(visible_width_px, airspace_span_px)`; `compute_target(tilt_angle_rad)`; `step(target, dt)` por solución analítica de forma cerrada de 2º orden (ζ=0.6, ωₙ=20.0, espejo de `BeamPendulumState.step`) con clamp duro por eje (velocidad `0.0` en el eje clampeado); `level_to_zero(dt)`; `reset()`. — Issue #295

- [ ] T007 [P] [US2] Implementar `src/core/simulation/suction_penalty.gd` (NUEVO, `class_name SuctionPenalty`, `extends RefCounted`, +`.uid`) según `data-model.md §2` y `contracts/ufo-drift-weight-penalty-contract.md §2`: constantes; `static func is_overloaded(weight_ratio, max_weight_capacity) -> bool`; `static func compute_penalty_fraction(weight_ratio, max_weight_capacity) -> float` (ratio en `BigNumber.from_non_negative(w).div(BigNumber.from_non_negative(c))` → `mantissa·10^exponent` → `clampf(0.90·ratio,0.0,0.90)`); `static func lift_speed_multiplier(weight_ratio, max_weight_capacity) -> float` (`clampf(1.0−0.90·ratio,0.10,1.0)`). Saneo determinista sin `NaN`/`INF` (FR-012/FR-016). — Issue #296

- [ ] T008 [US1] Modificar `src/core/simulation/ufo_flight_state.gd` (+`.uid`) según `data-model.md §3` y `contracts/ufo-drift-weight-penalty-contract.md §3` (depende de T006): añadir campo `drift: UfoDriftState` (construido en `_init`); constantes `DRIFT_ACTIVATION_FRACTION=0.25`, `DRIFT_REST_FRACTION=0.05`, `DRIFT_ANGLE_GATE_RAD=deg_to_rad(10.0)`; `configure_drift(visible_width_px, airspace_span_px)`; `_apply_drift(safe_dt, bounds)` (doble compuerta velocidad+tilt, `target = drift.compute_target(tilt)` o `Vector2.ZERO`, `drift.step(target, safe_dt)`, `position = bounds.clamp_position(position + drift.drift_velocity·safe_dt)`); `step_drift_leveling(dt)`; `reset_drift()`. Firma de `step` sin cambios. — Issue #297

- [ ] T009 [US2] Modificar `src/core/simulation/abduction_loop_controller.gd` (+`.uid`) según `data-model.md §4` y `contracts/ufo-drift-weight-penalty-contract.md §4` (depende de T007): en `_step_substep`, reemplazar `is_heavy` de dos caminos por `SuctionPenalty.is_overloaded(entity.config.weight_ratio, params.max_weight_capacity)` (G2); reemplazar `lift_speed = suction_power·(0.5+eff)/resistance` por `lift_speed = suction_power·(0.5+eff)·SuctionPenalty.lift_speed_multiplier(weight_ratio, max_weight_capacity)` conservando `×INORGANIC_LIFT_SPEED_MULT` para inorgánico (G3); eliminar `max_suction_bn = BigNumber.from_non_negative(params.max_weight_capacity)`; deprecar `resistance_factor` (dato inerte en `EntitySpeciesConfig`, sin eliminación masiva). — Issue #298

- [ ] T010 [US1] Modificar `src/core/simulation/incursion_session.gd` (+`.uid`) según `data-model.md §5` y `contracts/ufo-drift-weight-penalty-contract.md §5–§6` (depende de T006, T008): añadir `_configure_drift()` privado que invoca `flight_state.configure_drift(SafeAirspaceBounds.DEFAULT_VIEWPORT_SIZE.x·framing_scale, airspace_bounds.max_y − airspace_bounds.min_y)`; llamarlo en `_init`, al final de `set_framing_scale(scale)` y cuando la UI reescriba `airspace_bounds`/`framing_scale` (belt-scroller `_configure_belt_scroller_session` y `_update_camera_follow` mutan `airspace_bounds` directamente: exponer `reconfigure_drift()` público o enrutar por `set_framing_scale` para que `airspace_span_px`/`visible_width_px` no queden desactualizados); en `finish(reason)` añadir `flight_state.reset_drift()` (FR-008/G4). Sin cambios de firma en la API pública. — Issue #299

- [ ] T011 Ejecutar `gdlint src/ tests/` y `gdformat --check src/ tests/` (gdtoolkit) y resolver todos los hallazgos en los archivos nuevos/modificados de esta iteración (Principio II). (requiere T006–T010) — Issue #300

- [ ] T012 Ejecutar `godot --headless -s tests/tools/verify_core_coverage.gd` y confirmar PASS `100.0% coverage & purity` para `res://src/core/` (Principio III). (requiere T006–T010; paralelo con T011) — Issue #301

**Checkpoint**: dominio puro implementado, en verde, 100% cubierto y con lint/formato limpios.

---

## Fase 3: Integración en escena Godot + commit de `.uid` + suite GUT completa

**Propósito**: Validar que el dominio modificado compila e integra sin romper la escena/fachada existentes (sin cambios de `.tscn`), generar/emparejar los `.uid`, y correr la suite completa como gate final.

- [ ] T013 Ejecutar `godot --headless --import` y luego `godot --headless --quit` para compilar estrictamente (warnings de tipado en ERROR), validar el grafo de escenas y generar los `.uid` de los archivos nuevos (`src/core/simulation/ufo_drift_state.gd.uid`, `src/core/simulation/suction_penalty.gd.uid`, `tests/unit/simulation/test_ufo_drift_state.gd.uid`, `tests/unit/simulation/test_suction_penalty.gd.uid`). — Issue #302

- [ ] T014 Ejecutar la suite GUT completa headless: `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit` y confirmar 0 fallos. — Issue #303

- [ ] T015 Commit atómico (Conventional Commits) sobre la rama activa del spec (`develop/sprint-2-006b`, **sin sub-ramas por HU**): emparejar cada `.gd` nuevo/modificado con su `.uid` (`ufo_drift_state.gd`, `suction_penalty.gd`, `ufo_flight_state.gd`, `abduction_loop_controller.gd`, `incursion_session.gd`, y sus tests); si Godot reescribiera algún `.tscn`, commitarlo junto a su `.uid` (Principio VII). — Issue #304

**Checkpoint**: feature integrada, `.uid` comprometidos, suite GUT completa en verde.

---

## User Stories: metas y criterios de test independiente

| Historia | Prioridad | Meta | Test independiente |
|---|---|---|---|
| **US1 — Deriva inercial por tilt (sustentación + sobreimpulso)** | P1 | Desvío lateral `≤5%` del ancho visible, sustentación `∝ sin(inclinación)` `≤10%` de la franja, sobreimpulso `≤20%`, doble compuerta (velocidad `>25%` **y** tilt `>10°`), asentamiento `<0.35 s`, determinismo 30/144 FPS y anulación instantánea en Retirada (FR-001..FR-009, G1/G4/G5). | `test_ufo_drift_state.gd` + `test_ufo_flight_state.gd` + `test_incursion_session.gd`: forma cerrada, topes exactos, sobreimpulso, doble compuerta, congelación/reset. |
| **US2 — Penalización porcentual de `PotenciaSuccion` por peso** | P1 | Curva canónica `penalización = 90%·ratio` (acotada `[0,90%]`), suelo `10%` en `ratio=1.0`, umbral binario `≤1.0`/`>1.0` preservado, saneo de potencia `≤0`/`NaN`/`INF`, penalización individual (FR-010..FR-016, G2/G3). | `test_suction_penalty.gd` + `test_abduction_loop_controller.gd`: fronteras `0.10/1.0/1.001`, suelo `10%`, sobrecarga unificada, caída por gravedad. |

> Nota de mapeo: las dos historias son **independientes** (US1 toca `UfoDriftState` + `UfoFlightState` + `IncursionSession`; US2 toca `SuctionPenalty` + `AbductionLoopController`) y comparten la frontera de saneo determinista (FR-012/FR-016) y la ausencia de persistencia (FR-017).

---

## Dependencies & Execution Order

### Fase Dependencies

- **Fase 1 (Tests)**: sin dependencias — puede arrancar de inmediato (Red).
- **Fase 2 (Implementación)**: depende de la Fase 1 (los tests fijan el contrato). Dentro de la fase: T008 depende de T006; T009 depende de T007; T010 depende de T006+T008; T011/T012 dependen de T006–T010.
- **Fase 3 (Integración)**: depende de la Fase 2 completa (Green + cobertura + lint).

### User Story Dependencies

- **US1 (deriva)**: `UfoDriftState` (T006) antes que `UfoFlightState` (T008) y `IncursionSession` (T010). Sin dependencia sobre US2.
- **US2 (penalización)**: `SuctionPenalty` (T007) antes que `AbductionLoopController` (T009). Sin dependencia sobre US1.
- Ambas historias pueden avanzar en paralelo; convergen solo en las verificaciones cruzadas (T011/T012) y la integración (T013–T015).

### Within Each Story

- Tests (Fase 1) **antes** que implementación (Fase 2), fallando en rojo.
- `UfoDriftState` antes que `UfoFlightState` antes que `IncursionSession` (cableado ascendente).
- `SuctionPenalty` antes que `AbductionLoopController`.
- Implementación antes de verificación (cobertura + lint) e integración (Fase 3).

### Parallel Opportunities (lotes de ≤3)

- **Fase 1 — Lote 1**: T001, T002, T003 (3 archivos de test distintos). **Lote 2**: T004, T005 (2 archivos de test distintos).
- **Fase 2 — Lote 3**: T006, T007 (2 archivos de dominio nuevos, sin dependencia mutua). **Lote 4**: T008, T009 (dependen de T006/T007 respectivamente). **Lote 5**: T010 (depende de T006+T008). **Lote 6**: T011, T012 (verificación paralela).
- **Fase 3**: T013 → T014 → T015 (secuenciales).

---

## Parallel Example

```bash
# Fase 1 — Lote 1 (3 tests en paralelo):
Task: "Crear tests/unit/simulation/test_ufo_drift_state.gd ..."      # T001 [US1]
Task: "Crear tests/unit/simulation/test_suction_penalty.gd ..."     # T002 [US2]
Task: "Extender tests/unit/simulation/test_ufo_flight_state.gd ..." # T003 [US1]

# Fase 1 — Lote 2 (2 tests en paralelo):
Task: "Extender tests/unit/simulation/test_abduction_loop_controller.gd ..." # T004 [US2]
Task: "Extender tests/unit/simulation/test_incursion_session.gd ..."         # T005 [US1]

# Fase 2 — Lote 3 (2 dominios nuevos en paralelo):
Task: "Implementar src/core/simulation/ufo_drift_state.gd ..."    # T006 [US1]
Task: "Implementar src/core/simulation/suction_penalty.gd ..."    # T007 [US2]

# Fase 2 — Lote 4 (2 integraciones en paralelo):
Task: "Modificar src/core/simulation/ufo_flight_state.gd ..."           # T008 [US1]
Task: "Modificar src/core/simulation/abduction_loop_controller.gd ..."  # T009 [US2]
```

---

## Implementation Strategy

### MVP First

1. Completar Fase 1 (T001–T005) → todo en rojo (Red).
2. Completar Fase 2 (T006–T012) → todo en verde + 100% cobertura + lint.
3. **US1 (deriva)** es entregable como primer incremento standalone (T001/T003/T005 → T006/T008/T010).
4. **US2 (penalización)** se suma como segundo incremento (T002/T004 → T007/T009), independiente de US1.
5. Completar Fase 3 (T013–T015) → integración + `.uid` + suite completa.

> Ambas historias son **P1**; pueden entregarse en cualquier orden (independientes) o en paralelo por dos developers.

### Incremental Delivery

1. Fase 1 (Red) → contrato fijado por tests.
2. US1 Green (deriva) → test independiente en verde → primer incremento.
3. US2 Green (penalización) → test independiente en verde → segundo incremento.
4. Cobertura 100% + lint (T011/T012) → dominio blindado.
5. Integración + commit de `.uid` (T013–T015) → feature lista.

### Parallel Team Strategy

Con dos developers (tras Fase 1):

- **Developer A**: US1 — T006 → T008 → T010.
- **Developer B**: US2 — T007 → T009.
- Ambos convergen en T011/T012 y luego T013–T015 en la rama activa.

---

## Notes

- [P] tasks = archivos distintos, sin dependencias.
- [Story] label mapea la tarea a su historia para trazabilidad.
- TDD estricto: verificar que los tests **fallen** (Red) antes de implementar (Green).
- Cada tarea atómica se ejecuta sobre la rama activa del spec, **sin sub-ramas por HU**.
- Commit tras cada tarea o grupo lógico (Conventional Commits); `.uid` emparejado con su `.gd` (Principio VII).
- `verify_core_coverage.gd` exige que **toda** función pública (no `_`) de `src/core/` esté invocada en `tests/unit` y que no exista `extends Node/SceneTree` en `src/core/`.
- FR-006 (haz + proyección pendular siguen la nave durante la deriva) se cumple **por construcción**: `TractorBeamState` lee `flight_state.position` (que ya incluye la deriva), cubierto por `test_tractor_beam_state.gd` existente; sin tarea dedicada.
- Evitar: tareas vagas, conflictos en el mismo archivo, dependencias cruzadas que rompan la independencia de las historias.
