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
- [x] T060 [US2] Integrar `UfoFlightState` en `IncursionSession.step_frame()` y conectar su `position` y `tilt_angle_rad` como origen/rotación del `TractorBeamState` en `src/core/simulation/incursion_session.gd` (depende de T052, T057, T059)
- [x] T061 [US2] Conectar `step_incursion_controls`, `set_ufo_tilt_angle` y `set_incursion_framing_scale` con `UfoFlightState` y `SafeAirspaceBounds` en `src/services/game_session.gd` (depende de T053, T058, T060)
- [x] T062 [US2] Actualizar `src/ui/incursion/incursion_zone_1.gd` para proyectar el cursor al espacio del mundo (`get_global_mouse_position()`), leer el vector direccional (`move_left`, `move_right`, `move_up`, `move_down`), invocar `GameSession.step_incursion_controls(...)` y sincronizar `_ufo_node.position`, `_ufo_node.rotation` y `_zone_camera.zoom` (depende de T055, T061)

**Checkpoint**: User Stories 1 y 2 completas, integradas y verificables de forma independiente.

---

## Phase 5: Polish & Cross-Cutting Concerns

**Purpose**: Auditoría de calidad, cobertura 100% en dominio puro, formateo y validación de criterios de éxito.

- [x] T063 Ejecutar la suite completa GUT headless (`godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit`) y verificar `100%` de cobertura en `src/core/` mediante `godot --headless -s tests/tools/verify_core_coverage.gd`
- [x] T064 [P] Ejecutar `gdlint src/ tests/` y `gdformat --check src/ tests/` corrigiendo cualquier advertencia o desviación de formato
- [x] T065 [P] Auditar que todo archivo `.gd` y `.tscn` nuevo/modificado tiene su `.uid` emparejado en Git y ejecutar los escenarios manuales de `specs/002-ufo-flight-tractor-beam/quickstart.md`

---

## Phase 6: Fix Sprint 1 — Deadzone Horizontal de Cámara y Gate de Generación de Terreno

**Purpose**: Corregir la sensibilidad horizontal de la cámara aplicando una zona muerta central de un tercio del viewport (regla formal **FR-014**), de modo que la cámara permanezca fija y no dispare generación procedural de terreno mientras la nave maniobre dentro del tercio central, y solo siga/genera al cruzar los umbrales `1/3`/`2/3`.

### Tests for Fix (TDD — Red First) ⚠️

- [x] T066 [FIX] Escribir tests unitarios GUT (verificando fallo inicial) para `CameraHorizontalFollow` en `tests/unit/simulation/test_camera_horizontal_follow.gd` (junto a su `.uid`) cubriendo: cámara inmóvil (`camera_x` sin cambios) y `scroll_active == false` dentro del tercio central `[1/3, 2/3]` (umbrales inclusivos); desplazamiento proporcional y `scroll_active == true` al cruzar el borde izquierdo (`< 1/3`) o derecho (`> 2/3`); clamp a `[world_min_x + half_view, world_max_x − half_view]`; saneamiento de `NaN`/`INF`/`delta < 0`; convergencia suavizada al objetivo *rubber-band* y ausencia de regresión en el eje vertical (la clase solo opera sobre `x`).

### Implementation for Fix (TDD — Green & Refactor)

- [x] T067 [FIX] Implementar `CameraHorizontalFollow` (`RefCounted`) en `src/core/simulation/camera_horizontal_follow.gd` (junto a su `.uid`) cumpliendo `data-model.md` §5 (`viewport_half_width`, `smoothness`, `world_min_x`, `world_max_x`, `DEADZONE_CENTER_FRACTION = 1/3`, `StepResult.camera_x`, `StepResult.scroll_active`) (depende de T066)
- [x] T068 [FIX] Integrar `CameraHorizontalFollow` en `src/ui/incursion/incursion_zone_1.gd` reemplazando el lerp directo de `_update_camera_follow` por `follow.step(...)`; escribir `_zone_camera.position.x = result.camera_x` y exponer `result.scroll_active` como gate de generación procedural de terreno, sin tocar el eje vertical (depende de T067)
- [x] T069 [FIX] Ejecutar la suite GUT headless completa, `verify_core_coverage.gd` (`100%` en `src/core/`), `gdlint` y `gdformat --check`, y auditar el emparejado de `.uid` de los archivos nuevos/modificados

---

## Phase 7: Fix Sprint 1 (Parte 2) — Vuelo Horizontal Ilimitado y Tiling Infinito de Capas

**Purpose**: Extender el fix de cámara (**FR-014**) con vuelo horizontal ilimitado y repetición infinita de las capas visuales (regla formal **FR-015**), de modo que la nave pueda volar indefinidamente a izquierda o derecha sin quedarse sin fondo ni suelo, sin construir aún un generador procedural de biomas/entidades.

### Tests for Fix (TDD — Red First) ⚠️

- [x] T070 [FIX] Extender `tests/unit/simulation/test_safe_airspace_bounds.gd` cubriendo `horizontal_bounded = false` (`clamp_position` deja pasar `x`, `contains` ignora `x`, `from_viewport` preserva el flag)
- [x] T071 [FIX] Extender `tests/unit/simulation/test_camera_horizontal_follow.gd` cubriendo `world_bounded = false` (`get_clamped_camera_x` no acota, `step` no clampa el objetivo lateral)
- [x] T072 [FIX] Escribir tests unitarios GUT (verificando fallo inicial) para `HorizontalTiler` en `tests/unit/simulation/test_horizontal_tiler.gd` (junto a su `.uid`) cubriendo `wrap_offset` (`[0, tile_width)`, `NaN`/`INF` → `0`), `tile_positions` para `factor = 0` (anclado al mundo) y `factor ∈ (0,1)` (paralaje), y cobertura sin huecos del rectángulo visible

### Implementation for Fix (TDD — Green & Refactor)

- [x] T073 [FIX] Extender `SafeAirspaceBounds` (`horizontal_bounded`) en `src/core/simulation/safe_airspace_bounds.gd` y `CameraHorizontalFollow` (`world_bounded`) en `src/core/simulation/camera_horizontal_follow.gd` (depende de T070, T071)
- [x] T074 [FIX] Implementar `HorizontalTiler` (`RefCounted`) en `src/core/simulation/horizontal_tiler.gd` (junto a su `.uid`) cumpliendo `data-model.md` §6 (`tile_width`, `wrap_offset`, `tile_positions`) (depende de T072)
- [x] T075 [FIX] Integrar en `src/ui/incursion/incursion_zone_1.gd` y `src/ui/incursion/IncursionZone1.tscn`: construir `SafeAirspaceBounds(horizontal_bounded = false)` y `CameraHorizontalFollow(world_bounded = false)`, eliminar `limit_left`/`limit_right` de `%ZoneCamera`, y aplicar tiling infinito de las 4 capas visuales con `HorizontalTiler` (depende de T073, T074)
- [x] T076 [FIX] Ejecutar la suite GUT headless completa, `verify_core_coverage.gd` (`100%` en `src/core/`), y auditar el emparejado de `.uid` de los archivos nuevos/modificados

---

## Phase 8: Fix #2 — Hitbox Ampliada, Tilt del Rayo, Frenado y Gradiente Radial (rama `fix/tractor-beam-hitbox-and-drag`)

**Purpose**: Ampliar la hitbox del rayo (ancho por defecto `180 px` + captura por cuerpo), derivar el tilt del casco del desplazamiento horizontal y acoplar suavemente el rayo a él (`×0.5`, tope `±0.18 rad`, sombra/anillo verticales), frenar la nave `×0.40` durante abducción activa y aplicar un gradiente radial de fuerza de succión (cuadrático, piso `0.25`). Se implementa sobre la rama activa `fix/tractor-beam-hitbox-and-drag` con TDD estricto (Red → Green).

### Tests for Fix #2 (TDD — Red First) ⚠️

- [x] T077 [FIX2] Extender `tests/unit/simulation/test_tractor_beam_state.gd` (junto a su `.uid`) cubriendo: `effective_width` por defecto `180`, `is_point_in_beam` con `body_radius` (enganche por cuerpo, no solo centro), `coupled_beam_angle` (acople `0.5`, tope `±0.18`), geometría tilt (`beam_direction`/`hatch_world_origin` rotados, `ground_contact_point` vertical, `beam_axis_ground_intersect` en el eje inclinado), `radial_efficiency` (cuadrática, piso `0.25`), `get_radial_effort`, `get_radial_effectiveness_at` y `suction_color` (gradiente 3 puntos naranja→amarillo→verde sobre eficiencia radial)
- [x] T078 [P] [FIX2] Extender `tests/unit/simulation/test_ufo_flight_state.gd` cubriendo `derive_tilt_target` (`±0.35 rad`, proporcional a `velocity.x`), suavizado de `tilt_angle_rad` en `step()`, y frenado `speed_multiplier` (`0.40` reduce velocidad en ambos modos, `1.0` la restaura)
- [x] T079 [P] [FIX2] Extender `tests/unit/simulation/test_terrain_entity_state.gd` cubriendo los nuevos parámetros `abduction_speed_multiplier`/`drag_response`/`lateral_speed_cap_factor` (defaults + sanitize) (sin campo `abduction_tint`: las presas no se tiñen)

### Implementation for Fix #2 (TDD — Green & Refactor)

- [x] T080 [FIX2] Actualizar `src/core/simulation/tractor_beam_state.gd` aplicando hitbox ampliada, acople de tilt (`beam_tilt_angle_rad`, `beam_axis_ground_intersect`) y gradiente radial + color (`coupled_beam_angle`, `radial_efficiency`, `suction_color`, `get_radial_effort`, `get_radial_effectiveness_at`) (depende de T077)
- [x] T081 [FIX2] Actualizar `src/core/simulation/ufo_flight_state.gd` derivando `tilt_angle_rad` del `velocity.x` (`derive_tilt_target`) y aplicando `speed_multiplier` al mouse/teclado (depende de T078)
- [x] T082 [FIX2] Actualizar `src/core/simulation/incursion_abduction_params.gd` (`abduction_speed_multiplier = 0.40`, `drag_response = 20.0`, `lateral_speed_cap_factor = 1.25` + sanitize), `src/core/simulation/abduction_loop_controller.gd` (damping exponencial + tope lateral) y `src/core/simulation/incursion_session.gd` (fijar `speed_multiplier` según `has_active_abduction()`), copiando los nuevos campos en `MothershipUpgradeEffects.resolve_params` (depende de T079)
- [x] T083 [FIX2] Actualizar `src/ui/incursion/incursion_zone_1.gd`: usar `beam_axis_ground_intersect` para el polígono del haz, mantener `ground_contact_point` vertical para sombra/anillo y **colorear el haz/anillo desde `beam_state`** (gradiente + sobrecarga + reposo), sin aplicar `modulate` a las presas (depende de T080, T081, T082)
- [x] T084 [FIX2] Ejecutar `godot --headless --import --path .`, la suite GUT completa y `verify_core_coverage.gd` (`100%` en `src/core/`), auditar el emparejado de `.uid`

---

## Phase 9: Fix #3 — Haz Visual Trapezoidal (Cono Truncado)

**Purpose**: Cambiar la forma del nodo visual `%TractorBeam` de rectángulo a **trapecio (cono/pirámide truncada)** para que la base superior no sobresalga por los costados del casco inferior de la nave (regla formal **FR-018**). Se añade un helper puro `TractorBeamState.get_beam_trapezoid_vertices()` (base superior `top_width = 44.0` centrada en `hatch_world_origin` perpendicular a `beam_direction`, base inferior `bottom_width = effective_width` centrada en `beam_axis_ground_intersect` con borde horizontal), se centra el anillo en `beam_axis_ground_intersect` (solo la sombra permanece vertical) y la hitbox física rectangular uniforme permanece sin cambios. Se implementa sobre la rama activa `fix/tractor-beam-hitbox-and-drag` con TDD estricto.

### Tests for Fix #3 (TDD — Red First) ⚠️

- [x] T085 [FIX3] Extender `tests/unit/simulation/test_tractor_beam_state.gd` (junto a su `.uid`) cubriendo: `top_width` por defecto `44.0` con `top_width < effective_width`; `get_beam_trapezoid_vertices()` con `4` vértices, base superior centrada en `hatch_world_origin` (perpendicular a `beam_direction`, semiancho `top_width/2`), base inferior centrada en `beam_axis_ground_intersect` (borde horizontal, semiancho `effective_width/2`); alineación de ambas bases bajo `beam_angle = 0` y `beam_angle ≠ 0` (eje inclinado, anillo en `beam_axis_ground_intersect` ≠ `ground_contact_point`); interpolación del despliegue según `phase_progress`; y `PackedVector2Array` vacío cuando `beam_length <= 0` o anchos inválidos.
- [x] T086 [P] [FIX3] Extender `tests/unit/services/test_game_session_contract.gd` cubriendo `set_tractor_beam_params(effective_width, vertical_reach, top_width)` (el 3er parámetro sanitiza `NaN`/`INF`/`<= 0` y persiste `top_width`).

### Implementation for Fix #3 (TDD — Green & Refactor)

- [x] T087 [FIX3] Actualizar `src/core/simulation/tractor_beam_state.gd`: añadir `DEFAULT_TOP_WIDTH = 44.0`, campo `top_width` y el método puro `get_beam_trapezoid_vertices()` (depende de T085)
- [x] T088 [FIX3] Actualizar `src/services/game_session.gd` (`set_tractor_beam_params` con parámetro `top_width`) y `src/ui/incursion/incursion_zone_1.gd` (asignar `%TractorBeam.polygon = beam.get_beam_trapezoid_vertices()`, centrar `%BeamGroundRing` en `beam_axis_ground_intersect`, mantener `%UfoGroundShadow` en `ground_contact_point` y el `z_index` del haz por detrás del casco) (depende de T086, T087)
- [x] T089 [FIX3] Ejecutar `godot --headless --import --path .`, la suite GUT completa y `verify_core_coverage.gd` (`100%` en `src/core/`), `gdlint`/`gdformat --check` y auditar el emparejado de `.uid`

---

## Phase 10: Fix #4 — Eliminar tintado de presas y pasar el gradiente al haz (rama `fix/tractor-beam-hitbox-and-drag`)

**Purpose**: Eliminar **por completo** el tintado de entidades (campo `TerrainEntityState.abduction_tint`, `TractorBeamState.suction_tint_color`, constantes `SUCTION_TINT_*`/`OVERLOAD_TINT_COLOR`, y `modulate` sobre las presas en `incursion_zone_1.gd`) y trasladar todo el feedback de color al **propio haz y anillo** del rayo tractor mediante un gradiente continuo de 3 puntos claveado en la eficiencia radial (`naranja Color(1.0,0.45,0.10)` en `0.25` → `amarillo Color(1.0,0.90,0.15)` en `0.625` → `verde Color(0.20,0.95,0.55)` en `1.0`), con `rojo Color(1.0,0.25,0.18)` en sobrecarga y color base suave en reposo. Las presas permanecen **siempre** en `Color.WHITE`. Se implementa con TDD estricto (Red → Green) sobre la rama activa.

### Tests for Fix #4 (TDD — Red First) ⚠️

- [x] T090 [FIX4] Reemplazar `test_suction_tint_color_lerps_celeste_to_orange` en `tests/unit/simulation/test_tractor_beam_state.gd` por tests de `suction_color(efficiency)` (3 puntos: naranja en `0.25`, amarillo en `0.625`, verde en `1.0`, con clamp fuera de `[0.25, 1.0]`) y por tests de los nuevos campos `has_active_prey` / `active_radial_efficiency`.

### Implementation for Fix #4 (TDD — Green & Refactor)

- [x] T091 [FIX4] Actualizar `src/core/simulation/tractor_beam_state.gd`: reemplazar `suction_tint_color`/constantes de tinte por `suction_color` + `SUCTION_COLOR_ORANGE`/`SUCTION_COLOR_YELLOW`/`SUCTION_COLOR_GREEN`/`OVERLOAD_COLOR`, y añadir `has_active_prey` + `active_radial_efficiency` (depende de T090)
- [x] T092 [FIX4] Actualizar `src/ui/incursion/incursion_zone_1.gd`: colorear `%TractorBeam`/`%BeamGroundRing` desde `beam_state` (sobrecarga → gradiente → reposo) y eliminar `visual.modulate = entity.abduction_tint` (depende de T091)
- [x] T093 [FIX4] Ejecutar `godot --headless --import --path .`, la suite GUT completa y `verify_core_coverage.gd` (`100%` en `src/core/`), auditar el emparejado de `.uid`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Phase 1 (Setup)** → sin dependencias, commit aislado para `project.godot`.
- **Phase 2 (Foundational)** → depende de Phase 1; bloquea `[US1]` y `[US2]`.
- **Phase 3 (`[US1]` - P1 MVP)** → depende de Phase 2.
- **Phase 4 (`[US2]` - P2)** → depende de Phase 2 (y `T060`/`T062` se acoplan limpiamente sobre `T052`/`T055` de `[US1]`).
- **Phase 5 (Polish)** → depende de Phase 3 y Phase 4 completas.
- **Phase 6 (Fix Sprint 1)** → depende de Phase 4 (`[US2]`); corrige el seguimiento horizontal de cámara de `incursion_zone_1.gd` sin alterar `[US1]`.
- **Phase 7 (Fix Sprint 1, Parte 2)** → depende de Phase 6; extiende el vuelo horizontal a ilimitado (`horizontal_bounded = false`, `world_bounded = false`) y aplica tiling infinito de las capas visuales.
- **Phase 8 (Fix #2)** → depende de Phase 4 y de SPEC-003 (`abduction_loop_controller.gd`); amplía hitbox, acopla el rayo al tilt, frena durante abducción y aplica gradiente radial de fuerza/color.
- **Phase 9 (Fix #3)** → depende de Phase 8; cambia la forma visual del haz a trapecio (`get_beam_trapezoid_vertices`, `top_width`), centra el anillo en `beam_axis_ground_intersect` y mantiene la hitbox rectangular uniforme.

### Parallel Opportunities

- En **Phase 3 (`[US1]`)**: `T048`, `T049` y `T050` (tests TDD) pueden escribirse en paralelo antes de `T051`.
- En **Phase 4 (`[US2]`)**: `T056`, `T057` y `T058` (tests TDD) pueden escribirse en paralelo antes de `T059`.
- En **Phase 5**: `T064` y `T065` pueden ejecutarse en paralelo tras `T063`.

## Implementation Strategy

1. **MVP primero (`Phase 1 → Phase 2 → Phase 3 [US1]`)**: Entrega el rayo tractor vertical completo y testeable de forma independiente con `100%` cobertura en `src/core/`.
2. **Incremento de vuelo (`Phase 4 [US2]`)**: Añade seguimiento suave del cursor, teclado alternativo `WASD`/Flechas y escalado por zoom sobre el rayo ya funcional.
3. **Gate de calidad (`Phase 5`)**: Cobertura `100%` GUT + `gdlint` + `gdformat --check` + `.uid` emparejados antes de abrir PR a `sprint-1/develop` o `main`.
