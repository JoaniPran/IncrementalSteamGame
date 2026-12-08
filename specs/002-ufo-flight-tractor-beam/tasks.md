---
description: "Task list for Desplazamiento del OVNI y Proyección del Rayo Tractor (002-ufo-flight-tractor-beam)"
---

# Tasks: Desplazamiento del OVNI y Proyección del Rayo Tractor

**Input**: Design documents from `/specs/002-ufo-flight-tractor-beam/`

**Prerequisites**: [plan.md](./plan.md) (required), [spec.md](./spec.md) (required for user stories), [research.md](./research.md), [data-model.md](./data-model.md), [incursion-flight-beam-facade.md](./contracts/incursion-flight-beam-facade.md), [quickstart.md](./quickstart.md)

**Tests**: **OBLIGATORIOS (TDD estricto Red → Green → Refactor)** conforme al Principio III de `.specify/memory/constitution.md` (`v1.1.0`): `100%` de cobertura unitaria GUT en `src/core/` auditada por `tests/tools/verify_core_coverage.gd` y pruebas de contrato GUT en `tests/unit/services/`, escritas y fallando antes de implementar cada módulo.

**Organization & Branching Rule (`Constitution §VII v1.1.0`)**: Todas las tareas se implementan directamente sobre la rama activa `002-ufo-flight-tractor-beam` mediante commits atómicos siguiendo Conventional Commits por tarea/Historia de Usuario.

**Mandatory Cross-Cutting `.uid` Rule (`Constitution §VII`)**: En **TODAS** las tareas que creen o muevan archivos `.gd` o `.tscn`, el desarrollador DEBE incluir y commitear en el **mismo commit atómico** su archivo `.uid` asociado generado por Godot `4.4.1-stable`.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Ejecutable en paralelo (archivos disjuntos sin dependencias pendientes dentro de su etapa)
- **[Story]**: Trazabilidad directa a Historia de Usuario (`[US1]` = US `2.2.1` Rayo Tractor P1, `[US2]` = US `2.1.1` Vuelo 2D del OVNI P2; exclusivo de Fases 3–4)
- Todas las tareas incluyen rutas exactas relativas a la raíz del repositorio

---

## Phase 1: Setup (Shared Input Actions)

**Purpose**: Registrar las acciones de entrada configurables en `project.godot` de forma aislada conforme a la regla de «un solo dueño» (`Constitution §VII`).

- [x] T045 Registrar las acciones de entrada `[input]` en `project.godot` (`move_left` = `A`/`Flecha Izquierda`, `move_right` = `D`/`Flecha Derecha`, `move_up` = `W`/`Flecha Arriba`, `move_down` = `S`/`Flecha Abajo`, y `tractor_beam` = `Clic Izquierdo`/`Espacio`) en un commit atómico dedicado

---

## Phase 2: Foundational (Blocking Prerequisites — Franja Aérea Segura)

**Purpose**: Infraestructura espacial pura compartida por el vuelo del OVNI y el recorte del rayo tractor en el suelo.

**⚠️ CRITICAL**: Ninguna tarea de Historia de Usuario (Fase 3+) puede comenzar hasta completar esta fase con todos sus tests GUT en verde.

### Tests for Foundational Phase (TDD — Red First) ⚠️

- [x] T046 [P] Escribir tests unitarios GUT (verificando fallo inicial) para `SafeAirspaceBounds` cubriendo límites de `min_x`, `max_x`, `min_y`, `max_y < ground_y`, clamping de posiciones fuera de ventana o bajo tierra, rechazo de `NaN`/`INF` y recálculo ante `framing_scale` en `tests/unit/simulation/test_safe_airspace_bounds.gd` (commitear junto a su `.uid`)

### Implementation for Foundational Phase (TDD — Green & Refactor)

- [x] T047 Implementar `SafeAirspaceBounds` (`RefCounted`) en `src/core/simulation/safe_airspace_bounds.gd` (commitear junto a su `.uid`) cumpliendo las restricciones de `data-model.md` para `SafeAirspaceBounds.min_x`, `SafeAirspaceBounds.max_x`, `SafeAirspaceBounds.min_y`, `SafeAirspaceBounds.max_y` y `SafeAirspaceBounds.ground_y` (depende de T046)

**Checkpoint**: Franja aérea segura verificada al 100% en GUT; las historias `[US1]` y `[US2]` pueden proceder.

---

## Phase 3: User Story 1 - Proyectar el rayo atractor vertical hacia el suelo al mantener presionado el clic izquierdo o la barra espaciadora (Priority: P1) 🎯 MVP

**Goal**: Activar, proyectar en columna rectangular uniforme rotada y desactivar el rayo tractor anclado a la compuerta inferior del OVNI, con contacto limpio en la línea del suelo, anillo de contacto proporcional, bucle SFX y bloqueo seguro en Pausa/Nave Nodriza/Fin de Ronda.

**Independent Test**: Iniciar incursión activa en `IncursionZone1.tscn`, mantener clic izquierdo o espacio para verificar despliegue `< 0.1 s`, contacto limpio en `y = 820`, anillo acorde a `effective_width`, bucle SFX, liberación de entidades y apagado `< 0.08 s` al soltar o pausar.

### Tests for User Story 1 (TDD — Red First) ⚠️

- [x] T048 [P] [US1] Escribir tests unitarios GUT (verificando fallo inicial) para `TractorBeamState` cubriendo fases (`OFF`, `DEPLOYING < 0.1 s`, `ACTIVE`, `RETRACTING < 0.08 s`), columna rectangular uniforme de ancho `effective_width`, rotación exacta según `tilt_angle_rad`, recorte limpio en `ground_y`, `is_point_in_beam`, `get_suction_effectiveness_at` con `effective_vertical_reach`, liberación de `captured_entity_ids`, bloqueos y `require_fresh_press` en `tests/unit/simulation/test_tractor_beam_state.gd` (commitear junto a su `.uid`)
- [x] T049 [P] [US1] Extender tests unitarios GUT en `tests/unit/simulation/test_incursion_session.gd` cubriendo la integración de `TractorBeamState` en `IncursionSession` (`step_frame` con `beam_held`, `set_paused`, `antimatter == 0`, `integrity == 0`, sincronización de `tractor_beam_active` y retorno de entidades liberadas)
- [x] T050 [P] [US1] Extender tests de contrato GUT en `tests/unit/services/test_game_session_contract.gd` cubriendo `step_incursion_controls`, `set_incursion_paused`, `set_tractor_beam_auto_fire`, `set_tractor_beam_params`, bloqueos fuera de `Screen.INCURSION_ZONE_1` y las signals `tractor_beam_phase_changed`, `tractor_beam_entities_released` e `incursion_pause_changed`

### Implementation for User Story 1 (TDD — Green & Refactor)

- [x] T051 [US1] Implementar `TractorBeamState` (`RefCounted`) en `src/core/simulation/tractor_beam_state.gd` (commitear junto a su `.uid`) cumpliendo las restricciones de `data-model.md` para `TractorBeamState.phase`, `TractorBeamState.phase_progress`, `TractorBeamState.auto_fire_enabled`, `TractorBeamState.require_fresh_press`, `TractorBeamState.hatch_local_offset`, `TractorBeamState.effective_width`, `TractorBeamState.effective_vertical_reach`, `TractorBeamState.hatch_world_origin`, `TractorBeamState.beam_direction`, `TractorBeamState.ground_contact_point`, `TractorBeamState.beam_length` y `TractorBeamState.captured_entity_ids` (depende de T047, T048)
- [x] T052 [US1] Integrar `TractorBeamState`, `is_paused`, `set_paused()` y `step_frame()` (parte de rayo tractor y contratos de detección/liberación) en `src/core/simulation/incursion_session.gd` (depende de T049, T051)
- [x] T053 [US1] Exponer comandos y signals tipadas del rayo tractor y pausa en `src/services/game_session.gd` conforme a `contracts/incursion-flight-beam-facade.md`, garantizando apagado inmediato ante `antimatter == 0`, `integrity == 0` o cambio de pantalla (depende de T050, T052)
- [x] T054 [US1] Actualizar `src/ui/incursion/IncursionZone1.tscn` agregando `%BeamGroundRing` (anillo/resplandor de contacto sobre el suelo) y `%TractorBeamSfx` (`AudioStreamPlayer` asignado al bus `SFX`), asegurando nombres únicos `%UniqueName`
- [x] T055 [US1] Actualizar `src/ui/incursion/incursion_zone_1.gd` para leer `tractor_beam`, proyectar dinámicamente el polígono `%TractorBeam` desde la compuerta hasta `ground_contact_point`, escalar `%BeamGroundRing` según `effective_width` y controlar el bucle de `%TractorBeamSfx` (depende de T053, T054)

**Checkpoint**: User Story 1 (`US 2.2.1`) funcional y verificable de forma independiente como MVP.

---

## Phase 4: User Story 2 - Desplazar el OVNI libremente por el cielo 2D mediante seguimiento suave del cursor y teclado alternativo (Priority: P2)

**Goal**: Controlar el desplazamiento libre del OVNI en la franja aérea segura mediante interpolación exponencial independiente de FPS hacia el cursor del mouse, con transición dinámica a `WASD`/Flechas normalizadas, zona muerta `< 2 px` sin *jitter*, umbral anti-vibración (`4.5 px`) y escalado de velocidad ante cambios de zoom (`framing_scale`).

**Independent Test**: Mover el cursor dentro y fuera de la ventana, verificar parada exacta en `0` por debajo de `2 px`, alternar con `WASD`/Flechas verificando desaceleración en posición actual y umbral `4.5 px`, validar consistencia entre `30 FPS` y `144 FPS` y congelamiento en Pausa.

### Tests for User Story 2 (TDD — Red First) ⚠️

- [x] T056 [P] [US2] Escribir tests unitarios GUT (verificando fallo inicial) para `UfoFlightState` cubriendo interpolación exponencial (`30 FPS` vs. `144 FPS` con `< 2%` desviación), acotamiento de `delta` (`MAX_FRAME_DELTA`), zona muerta `< 2 px` con velocidad `0` sin *jitter*, teclado normalizado, teclas opuestas simultáneas (`A+D`, `W+S`), desaceleración sin volver al cursor, umbral `4.5 px` para retomar mouse y escalado proporcional por `framing_scale` en `tests/unit/simulation/test_ufo_flight_state.gd` (commitear junto a su `.uid`)
- [x] T057 [P] [US2] Extender tests unitarios GUT en `tests/unit/simulation/test_incursion_session.gd` cubriendo `UfoFlightState` dentro de `IncursionSession.step_frame()` (congelamiento de posición/velocidad en Pausa, fin de ronda y actualización de `tilt_angle_rad` / `framing_scale`)
- [x] T058 [P] [US2] Extender tests de contrato GUT en `tests/unit/services/test_game_session_contract.gd` cubriendo bloqueo de vuelo en Pausa/`Mothership` y los comandos futuros `set_ufo_tilt_angle` y `set_incursion_framing_scale`

### Implementation for User Story 2 (TDD — Green & Refactor)

- [x] T059 [US2] Implementar `UfoFlightState` (`RefCounted`) en `src/core/simulation/ufo_flight_state.gd` (commitear junto a su `.uid`) cumpliendo las restricciones de `data-model.md` para `UfoFlightState.position`, `UfoFlightState.velocity`, `UfoFlightState.control_mode`, `UfoFlightState.target_world_pos`, `UfoFlightState.keyboard_entry_mouse_pos`, `UfoFlightState.tilt_angle_rad` y `UfoFlightState.framing_scale` (depende de T047, T056)
- [ ] T060 [US2] Integrar `UfoFlightState` en `IncursionSession.step_frame()` y conectar su `position` y `tilt_angle_rad` como origen/rotación del `TractorBeamState` en `src/core/simulation/incursion_session.gd` (depende de T052, T057, T059)
- [ ] T061 [US2] Conectar `step_incursion_controls`, `set_ufo_tilt_angle` y `set_incursion_framing_scale` con `UfoFlightState` y `SafeAirspaceBounds` en `src/services/game_session.gd` (depende de T053, T058, T060)
- [ ] T062 [US2] Actualizar `src/ui/incursion/incursion_zone_1.gd` para proyectar el cursor al espacio del mundo (`get_global_mouse_position()`), leer el vector direccional (`move_left`, `move_right`, `move_up`, `move_down`), invocar `GameSession.step_incursion_controls(...)` y sincronizar `_ufo_node.position`, `_ufo_node.rotation` y `_zone_camera.zoom` (depende de T055, T061)

**Checkpoint**: User Stories 1 y 2 completas, integradas y verificables de forma independiente.

---

## Phase 5: Polish & Cross-Cutting Concerns

**Purpose**: Auditoría de calidad, cobertura 100% en dominio puro, formateo y validación de criterios de éxito.

- [ ] T063 Ejecutar la suite completa GUT headless (`godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit`) y verificar `100%` de cobertura en `src/core/` mediante `godot --headless -s tests/tools/verify_core_coverage.gd`
- [ ] T064 [P] Ejecutar `gdlint src/ tests/` y `gdformat --check src/ tests/` corrigiendo cualquier advertencia o desviación de formato
- [ ] T065 [P] Auditar que todo archivo `.gd` y `.tscn` nuevo/modificado tiene su `.uid` emparejado en Git y ejecutar los escenarios manuales de `specs/002-ufo-flight-tractor-beam/quickstart.md`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Phase 1 (Setup)** → sin dependencias, commit aislado para `project.godot`.
- **Phase 2 (Foundational)** → depende de Phase 1; bloquea `[US1]` y `[US2]`.
- **Phase 3 (`[US1]` - P1 MVP)** → depende de Phase 2.
- **Phase 4 (`[US2]` - P2)** → depende de Phase 2 (y `T060`/`T062` se acoplan limpiamente sobre `T052`/`T055` de `[US1]`).
- **Phase 5 (Polish)** → depende de Phase 3 y Phase 4 completas.

### Parallel Opportunities

- En **Phase 3 (`[US1]`)**: `T048`, `T049` y `T050` (tests TDD) pueden escribirse en paralelo antes de `T051`.
- En **Phase 4 (`[US2]`)**: `T056`, `T057` y `T058` (tests TDD) pueden escribirse en paralelo antes de `T059`.
- En **Phase 5**: `T064` y `T065` pueden ejecutarse en paralelo tras `T063`.

## Implementation Strategy

1. **MVP primero (`Phase 1 → Phase 2 → Phase 3 [US1]`)**: Entrega el rayo tractor vertical completo y testeable de forma independiente con `100%` cobertura en `src/core/`.
2. **Incremento de vuelo (`Phase 4 [US2]`)**: Añade seguimiento suave del cursor, teclado alternativo `WASD`/Flechas y escalado por zoom sobre el rayo ya funcional.
3. **Gate de calidad (`Phase 5`)**: Cobertura `100%` GUT + `gdlint` + `gdformat --check` + `.uid` emparejados antes de abrir PR a `sprint-1/develop` o `main`.
