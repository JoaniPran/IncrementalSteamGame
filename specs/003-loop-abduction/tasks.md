# Tasks: Loop de Abducción Orgánica y HUD Base de Incursión

**Input**: Design documents from `/specs/003-loop-abduction/`
**Prerequisites**: `plan.md`, `spec.md`, `research.md`, `data-model.md`, `contracts/abduction-loop-and-hud-contract.md`, `quickstart.md`

**Tests**: Se sigue TDD estricto (Red → Green → Refactor) conforme al Principio III de la Constitución v1.1.0, con cobertura obligatoria del `100%` en `src/core/`.

**Organization**: Las tareas continúan la numeración global desde SPEC-002 (`T066` en adelante) y se agrupan por User Story (`US1`, `US2`, `US3`) para permitir implementación y verificación independiente de cada incremento.

**Constitution v1.1.0 Enforcement**:
- **Pureza en `src/core/`**: Solo `RefCounted` (cero `Node`, `Area2D`, `SceneTree`, `Input` o Autoloads).
- **Tipado estático estricto**: `Array[T]`, `Dictionary`, cero `get_node("../...")`, uso exclusivo de `@onready` + `%UniqueName` en escenas.
- **Higiene `.uid` (Godot 4.4+)**: Todo `.gd`, `.tscn` y `.tres` nuevo o modificado DEBE commitearse junto a su `.uid` emparejado en el mismo commit atómico.

---

## Phase 1: Setup (Static Data & Zone 1 Presets)

**Purpose**: Definir el recurso estático inmutable de especie y los presets `.tres` de Escala 1 (Zona 1) antes de cablear el dominio y la presentación.

- [x] T066 Crear el recurso estático inmutable `EntitySpeciesDefinition` (`extends Resource`) con conversión pura `to_config() -> EntitySpeciesConfig` en `src/data/entity_species_definition.gd` (junto a su `.uid`)
- [x] T067 [P] Crear el preset estático de presa estándar `src/data/entities/ant_standard.tres` (junto a su `.uid`) con `is_organic = true`, `base_biomass = 5`, `size_multiplier = 1.0` y `weight_ratio = 0.25` según `data-model.md`
- [x] T068 [P] Crear el preset estático de presa grande `src/data/entities/cow_large.tres` (junto a su `.uid`) con `is_organic = true`, `base_biomass = 25`, `size_multiplier = 2.0` y `weight_ratio = 1.0` según `data-model.md`
- [x] T069 [P] Crear el preset estático de presa pesada `src/data/entities/boulder_beast_heavy.tres` (junto a su `.uid`) con `is_organic = true`, `base_biomass = 50`, `size_multiplier = 2.5` y `weight_ratio = 1.25` según `data-model.md`
- [x] T070 [P] Crear el preset estático de Chatarra inorgánica `src/data/entities/scrap_pebble.tres` (junto a su `.uid`) con `is_organic = false`, `base_biomass = 0`, `size_multiplier = 1.0` y `weight_ratio = 0.5` según `data-model.md`

**Checkpoint**: Datos estáticos inmutables de Zona 1 listos sin dependencias de escena.

---

## Phase 2: Foundational (Pure Domain Models — TDD Red → Green)

**Purpose**: Modelos de dominio 100% puros (`RefCounted`) requeridos por todas las historias de usuario.

**⚠️ CRITICAL**: Ninguna historia de usuario puede comenzar hasta completar esta fase con tests en verde.

### Tests for Foundational Models (TDD — Red First) ⚠️

> **NOTE: Escribir estos tests PRIMERO y verificar que fallen antes de implementar**

- [x] T071 Escribir tests unitarios GUT (verificando fallo inicial) para `EntitySpeciesConfig`, `TerrainEntityState` (incluyendo `CycleState`, clamp en `ground_y`, invariantes de patrulla y `reset(...)` pool-ready), `IncursionAbductionParams` y `AbductionFrameEvents` en `tests/unit/simulation/test_terrain_entity_state.gd` (junto a su `.uid`)

### Implementation for Foundational Models (TDD — Green & Refactor)

- [x] T072 [P] Implementar `EntitySpeciesConfig` (`RefCounted` puro) en `src/core/simulation/entity_species_config.gd` (junto a su `.uid`) cumpliendo las restricciones de `data-model.md` para `EntitySpeciesConfig.species_id`, `EntitySpeciesConfig.species_category`, `EntitySpeciesConfig.is_organic`, `EntitySpeciesConfig.base_biomass`, `EntitySpeciesConfig.size_multiplier`, `EntitySpeciesConfig.weight_ratio`, `EntitySpeciesConfig.resistance_factor`, `EntitySpeciesConfig.patrol_speed`, `EntitySpeciesConfig.visual_size` y `EntitySpeciesConfig.display_color` (depende de T071)
- [x] T073 [P] Implementar `IncursionAbductionParams` (`RefCounted` puro) en `src/core/simulation/incursion_abduction_params.gd` (junto a su `.uid`) cumpliendo los valores base de Escala 1 y restricciones de `data-model.md` para `IncursionAbductionParams.suction_power`, `IncursionAbductionParams.min_suction_effectiveness`, `IncursionAbductionParams.metabolism_multiplier`, `IncursionAbductionParams.max_weight_capacity`, `IncursionAbductionParams.centering_stiffness`, `IncursionAbductionParams.gravity_accel`, `IncursionAbductionParams.hatch_capture_radius` y `IncursionAbductionParams.liftoff_vocal_threshold_px` (depende de T071)
- [x] T074 [P] Implementar `AbductionFrameEvents` (`RefCounted` puro) en `src/core/simulation/abduction_frame_events.gd` (junto a su `.uid`) cumpliendo las estructuras tipadas de `data-model.md` para `AbductionFrameEvents.captured_events`, `AbductionFrameEvents.released_entity_ids`, `AbductionFrameEvents.vocal_started`, `AbductionFrameEvents.vocal_stopped`, `AbductionFrameEvents.blender_bursts`, `AbductionFrameEvents.beam_overloaded` y `AbductionFrameEvents.streak_reset` (depende de T071)
- [x] T075 Implementar `TerrainEntityState` (`RefCounted` puro con método pool-ready `reset(...)`) en `src/core/simulation/terrain_entity_state.gd` (junto a su `.uid`) cumpliendo las restricciones de `data-model.md` para `TerrainEntityState.entity_id`, `TerrainEntityState.config`, `TerrainEntityState.is_active`, `TerrainEntityState.cycle_state`, `TerrainEntityState.position`, `TerrainEntityState.velocity`, `TerrainEntityState.patrol_min_x`, `TerrainEntityState.patrol_max_x`, `TerrainEntityState.patrol_dir`, `TerrainEntityState.ground_y`, `TerrainEntityState.is_overloaded`, `TerrainEntityState.overload_shake_phase`, `TerrainEntityState.panic_phase_rad`, `TerrainEntityState.visual_rotation_rad`, `TerrainEntityState.visual_scale` y `TerrainEntityState.active_voice_slot` (depende de T071, T072)

**Checkpoint**: Modelos puros de dominio compilados y validados en GUT headless (`100%` cobertura sobre modelos base).

---

## Phase 3: User Story 1 - Procesamiento en compuerta, recompensa de Biomasa y HUD base (Priority: P1) 🎯 MVP

**Goal**: Procesar cada entidad orgánica al alcanzar la compuerta inferior del OVNI, acreditar `BiomasaBase * MultiplicadorTamaño * MultiplicadorMetabolismo` en `BigNumber`, incrementar `manual_streak`, actualizar el HUD modular (`IncursionHud.tscn`) y disparar popup `+`, micro-impulso del casco (`< 0.12 s`), partículas respetando `Modo Gore Satírico` y SFX de licuadora.

**Independent Test**: Conducir presas estándar (`< 2.0`), grandes (`>= 2.0`) y valores acumulados `>= 10^6` hacia la compuerta inferior; verificar retiro limpio (`is_active = false`), cálculo exacto en `BigNumber`, formato `< 10^6` vs `>= 10^6`, `IncursionHud` (`Biomasa` y `Racha` oculta en `0`), popup `+`, impulso `< 0.12 s`, paleta `#39FF14` vs rojo y pool SFX de licuadora.

### Tests for User Story 1 (TDD — Red First) ⚠️

- [x] T076 [P] [US1] Crear tests unitarios GUT (verificando fallo inicial) en `tests/unit/simulation/test_abduction_loop_controller.gd` (junto a su `.uid`) cubriendo captura en compuerta (`ABDUCTING -> PROCESSED`), retiro pool-ready (`is_active = false`), fórmula `BiomasaBase * MultiplicadorTamaño * MultiplicadorMetabolismo` en `BigNumber` (`>= 0`, saneado ante `NaN`/`INF`/negativos), formato `< 10^6` vs `>= 10^6` (`+1.25e6`) e incremento de `manual_streak`
- [x] T077 [P] [US1] Extender tests unitarios GUT en `tests/unit/simulation/test_incursion_session.gd` cubriendo acreditación en `pending_biomass` al procesar en compuerta, `get_last_abduction_events()` y actualización de `manual_streak` dentro de `IncursionSession.step_frame(...)`
- [x] T078 [P] [US1] Extender tests de contrato GUT en `tests/unit/services/test_game_session_contract.gd` cubriendo las signals tipadas (`incursion_biomass_changed`, `incursion_streak_changed`, `entity_abducted_feedback`, `blender_sfx_triggered`) y comandos/getters (`spawn_incursion_entity`, `get_incursion_entities`, `get_incursion_biomass_display`, `get_incursion_manual_streak`, `set_incursion_abduction_params`)

### Implementation for User Story 1 (TDD — Green & Refactor)

- [x] T079 [US1] Implementar el núcleo de captura en compuerta de `AbductionLoopController` (`RefCounted` puro) en `src/core/simulation/abduction_loop_controller.gd` (junto a su `.uid`) con detección segmento-punto en compuerta, cálculo `BigNumber`, `AbductionLoopController.entities`, `AbductionLoopController.params` y `AbductionLoopController.manual_streak` (`data-model.md`), poblando `captured_events` y `blender_bursts` en `AbductionFrameEvents` (depende de T072, T073, T074, T075, T076)
- [x] T080 [US1] Integrar `AbductionLoopController` en `IncursionSession` en `src/core/simulation/incursion_session.gd` preservando el retorno `Array[StringName]` de `step_frame(...)` y exponiendo `abduction_controller` y `get_last_abduction_events()` conforme a `contracts/abduction-loop-and-hud-contract.md` (depende de T077, T079)
- [x] T081 [US1] Exponer signals tipadas y comandos/getters de captura y Biomasa en `src/services/game_session.gd` (`incursion_biomass_changed`, `incursion_streak_changed`, `entity_abducted_feedback`, `blender_sfx_triggered`, `spawn_incursion_entity`, `get_incursion_entities`, `get_incursion_biomass_display`, `get_incursion_manual_streak`, `set_incursion_abduction_params`), propagando eventos en `step_incursion_controls(...)` (depende de T066, T078, T080)
- [x] T082 [P] [US1] Crear la sub-escena modular `src/ui/incursion/IncursionHud.tscn` y su controlador `src/ui/incursion/incursion_hud.gd` (junto a sus `.uid`) usando exclusivamente `@onready` + `%UniqueName` (`%ZoneLabel`, `%AntimatterLabel`, `%IntegrityLabel`, `%BiomassLabel`, `%StreakLabel` oculto cuando `streak == 0`) y conectándose por signals tipadas a `GameSession` (depende de T081)
- [x] T083 [US1] Actualizar `src/ui/incursion/IncursionZone1.tscn` y `src/ui/incursion/incursion_zone_1.gd` migrando `%ZoneLabel` y `%AntimatterLabel` a `IncursionHud.tscn` instanciado bajo `HudLayer` (manteniendo `%IntegrityBar` sobre `%UfoNode`), añadiendo `%GroundEntities`, `%FloatingPopupLayer`, `%HatchParticles` y `%AudioPool` (bus `SFX`), spawneando los 4 presets iniciales (`ant_standard` x5, `cow_large` x2, `boulder_beast_heavy` x1, `scrap_pebble` x4) vía `GameSession.spawn_incursion_entity(...)` sobre `ground_y = 820.0`, e implementando popups `+`, micro-impulso `< 0.12 s` (amplificado si `size_multiplier >= 2.0`), partículas acordes a `SettingsState.satirical_gore_enabled` (rojo vs `#39FF14`) y pool SFX de licuadora (depende de T067, T068, T069, T070, T081, T082)

**Checkpoint**: User Story 1 (MVP) completa, funcional y verificable de forma independiente.

---

## Phase 4: User Story 2 - Elevación audiovisual satírica y control de polifonía (Priority: P1)

**Goal**: Aplicar animación de pataleo/pánico (`-15°..+15°` + estiramiento vertical) al despegar, disparar vocalizaciones de especie (`0.9x–1.15x`) al superar `10 px` con tope estricto de `3` voces bajo política *drop-new*, detener voces al liberar/capturar/pausar y restablecer escala/rotación al volver al suelo.

**Independent Test**: Capturar ráfagas de `8+` entidades en `< 0.25 s` verificando `<= 3` voces activas (*drop-new*), variación de pitch `0.9x–1.15x`, oscilación `-15°..+15°`, corte inmediato en captura/liberación/pausa y restablecimiento visual en suelo.

### Tests for User Story 2 (TDD — Red First) ⚠️

- [x] T084 [P] [US2] Crear tests unitarios GUT (verificando fallo inicial) en `tests/unit/simulation/test_abduction_polyphony_tracker.gd` (junto a su `.uid`) cubriendo `<= 3` voces activas bajo política *drop-new* para `8+` entidades cruzando `10 px` en `< 0.25 s`, pitch `0.9x–1.15x`, tope de capas blender (`<= 3`), liberación de cupo en captura/suelta y `stop_all_vocals()` en Pausa
- [x] T085 [P] [US2] Extender tests unitarios GUT en `tests/unit/simulation/test_incursion_session.gd` cubriendo disparo vocal al superar `10 px` sobre `ground_y`, detención inmediata al liberar/capturar y congelamiento total de oscilación/voces al invocar `set_paused(true)`
- [x] T086 [P] [US2] Extender tests de contrato GUT en `tests/unit/services/test_game_session_contract.gd` cubriendo `abduction_vocal_started`, `abduction_vocal_stopped` y silenciamiento inmediato al invocar `set_incursion_paused(true)`

### Implementation for User Story 2 (TDD — Green & Refactor)

- [x] T087 [US2] Implementar `AbductionPolyphonyTracker` (`RefCounted` puro) en `src/core/simulation/abduction_polyphony_tracker.gd` (junto a su `.uid`) cumpliendo `data-model.md` para `AbductionPolyphonyTracker.MAX_PANIC_VOICES`, `AbductionPolyphonyTracker.MAX_BLENDER_LAYERS`, `AbductionPolyphonyTracker.BLENDER_BURST_DURATION_SEC`, `AbductionPolyphonyTracker.MIN_VOCAL_PITCH`, `AbductionPolyphonyTracker.MAX_VOCAL_PITCH`, `AbductionPolyphonyTracker._voice_slots` y `AbductionPolyphonyTracker._blender_timers` (depende de T084)
- [x] T088 [US2] Integrar `AbductionPolyphonyTracker` (`AbductionLoopController.polyphony` en `data-model.md`) en `src/core/simulation/abduction_loop_controller.gd` y `src/core/simulation/incursion_session.gd` para gestionar oscilación pendular (`panic_phase_rad`, `visual_rotation_rad` en `-15°..+15°`, `visual_scale`), disparo vocal `>= 10 px` (`liftoff_vocal_threshold_px`), corte en captura/liberación y congelamiento de presas en `ABDUCTING` (silenciando voces y oscilación) durante `set_paused(true)` (depende de T079, T080, T085, T087)
- [x] T089 [US2] Conectar `abduction_vocal_started` y `abduction_vocal_stopped` (incluyendo corte en `set_incursion_paused(true)`) en `src/services/game_session.gd` (depende de T081, T086, T088)
- [x] T090 [US2] Actualizar `src/ui/incursion/incursion_zone_1.gd` para sincronizar pataleo/pánico (`-15°..+15°` + estiramiento vertical, restablecido en suelo) y reproducir/detener las `3` voces indexadas por `slot_index` en `%AudioPool` (bus `SFX`), congelando oscilación y voces en `Paused` (depende de T083, T089)

**Checkpoint**: User Stories 1 y 2 completas, integradas y verificables de forma independiente.

---

## Phase 5: User Story 3 - Detección en haz, elevación física, sobrecarga y caída libre (Priority: P2)

**Goal**: Completar la física determinista sub-paso (`30 FPS` vs `144 FPS` + `MAX_FRAME_DELTA`) de patrulla terrestre, detección OBB en haz con piso mínimo `0.20`, elevación con centrado suave, sobrecarga (`weight_ratio > 1.0` sin bloquear presas válidas), inmunidad total de Chatarra inorgánica y caída libre bajo gravedad con reinicio de `manual_streak` a `0`.

**Independent Test**: Proyectar el haz sobre presas estándar (`<= 1.0`), frontera (`1.0` vs `1.001`), pesadas (`> 1.0`) y Chatarra (`is_organic == false`); validar elevación simultánea de válidas, vibración y sobrecarga en pesadas, inmunidad de Chatarra, caída libre sin penetración de suelo (`0`) y equivalencia `30 FPS` vs `144 FPS` + `0.25 s` spikes.

### Tests for User Story 3 (TDD — Red First) ⚠️

- [x] T091 [P] [US3] Extender tests unitarios GUT en `tests/unit/simulation/test_tractor_beam_state.gd` cubriendo `min_suction_effectiveness = 0.20` dentro del haz a máxima altitud del OVNI, `0.0` fuera del OBB y el flag `TractorBeamState.is_overloaded`
- [x] T092 [P] [US3] Extender tests unitarios GUT en `tests/unit/simulation/test_abduction_loop_controller.gd` cubriendo patrulla acotada, detección en haz, centrado suave, frontera exacta `weight_ratio == 1.0` vs `1.001` sin bloquear válidas, inmunidad de Chatarra (`is_organic == false`), caída libre al apagar haz/antimateria `0`/integridad `0`/salir del haz, reinicio de `manual_streak` a `0`, y equivalencia `30 FPS` vs `144 FPS` + `MAX_FRAME_DELTA` (`0` penetraciones y `0` capturas omitidas)

### Implementation for User Story 3 (TDD — Green & Refactor)

- [x] T093 [US3] Actualizar `src/core/simulation/tractor_beam_state.gd` aplicando el piso mínimo `min_floor = 0.20` en `get_suction_effectiveness_at(...)` y añadiendo `TractorBeamState.is_overloaded` conforme a `contracts/abduction-loop-and-hud-contract.md` (depende de T091)
- [x] T094 [US3] Completar la física sub-paso (`MAX_SUBSTEP_DT = 1.0 / 120.0`) de patrulla terrestre, detección OBB, sobrecarga (`is_overloaded`, `overload_shake_phase`), elevación modulada por `resistance_factor` + centrado suave, inmunidad inorgánica y caída libre bajo gravedad (incluyendo transición `ABDUCTING -> FREE_FALL` en el primer frame al reanudar tras `Paused` con el rayo apagado) con clamp en `ground_y` y reinicio de `manual_streak` en `src/core/simulation/abduction_loop_controller.gd` e `src/core/simulation/incursion_session.gd` (depende de T088, T092, T093)
- [x] T095 [US3] Conectar `tractor_beam_overload_changed` en `src/services/game_session.gd` y sincronizar en `src/ui/incursion/incursion_zone_1.gd` el tinte/pulso de sobrecarga en `%TractorBeam` / `%BeamGroundRing` y la vibración en suelo de entidades sobrecargadas (depende de T089, T090, T094)

**Checkpoint**: Las 3 User Stories (`US1`, `US2`, `US3`) están completas, integradas y verificables de forma independiente.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Verificación de cobertura `100%` en dominio puro, calidad estática GDScript, auditoría `.uid` y validación integral del quickstart.

- [x] T096 Ejecutar la suite completa GUT headless (`godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit`) y verificar `100%` de cobertura en `src/core/` mediante `godot --headless -s tests/tools/verify_core_coverage.gd`
- [x] T097 [P] Ejecutar `gdlint src/ tests/` y `gdformat --check src/ tests/` corrigiendo cualquier advertencia o desviación de formato
- [x] T098 [P] Auditar que todo archivo `.gd`, `.tscn` y `.tres` nuevo o modificado tenga su `.uid` emparejado en Git (Principio VII) y validar los escenarios de `specs/003-loop-abduction/quickstart.md`

---

## Phase 7: Fix #2 — Gradiente Radial de Succión, Retención y Frenado (rama `fix/tractor-beam-hitbox-and-drag`)

**Purpose**: Aplicar un gradiente radial de fuerza de succión (cuadrático, piso `0.25`), amortiguar la velocidad lateral de la presa para evitar el efecto honda/catapulta (damping exponencial + tope lateral) y el frenado de la nave durante abducción activa (`×0.40`). *(El tintado por esfuerzo de la presa, originalmente previsto aquí, queda eliminado y sustituido por el gradiente de color del haz en Fix #4.)* Se implementa sobre la rama activa `fix/tractor-beam-hitbox-and-drag` con TDD estricto.

### Tests for Fix #2 (TDD — Red First) ⚠️

- [ ] T099 [FIX2] Extender `tests/unit/simulation/test_abduction_loop_controller.gd` (junto a su `.uid`) cubriendo: mayor fuerza de succión cerca del eje central que en los bordes (gradiente radial), retención sin catapulta al mover la nave (velocidad lateral acotada a `suction_power · 1.25` y damping) y `has_active_abduction()`
- [ ] T100 [P] [FIX2] Extender `tests/unit/simulation/test_terrain_entity_state.gd` cubriendo los nuevos parámetros `abduction_speed_multiplier`/`drag_response`/`lateral_speed_cap_factor` (defaults + sanitize)

### Implementation for Fix #2 (TDD — Green & Refactor)

- [ ] T101 [FIX2] Actualizar `src/core/simulation/incursion_abduction_params.gd` (`abduction_speed_multiplier`, `drag_response`, `lateral_speed_cap_factor` + sanitize) y `src/core/simulation/abduction_loop_controller.gd` (damping exponencial, tope lateral y `has_active_abduction()`) (depende de T099, T100)
- [ ] T102 [FIX2] Actualizar `src/core/simulation/incursion_session.gd` (fijar `flight_state.speed_multiplier = params.abduction_speed_multiplier` si `has_active_abduction()`, `1.0` en caso contrario) y `src/core/economy/mothership_upgrade_effects.gd` (copiar los nuevos campos en `resolve_params`) (depende de T101)
- [ ] T103 [FIX2] Actualizar `src/ui/incursion/incursion_zone_1.gd` para colorear `%TractorBeam`/`%BeamGroundRing` desde `beam_state` (sobrecarga → gradiente → reposo), sin aplicar `modulate` a las presas (depende de T101)
- [ ] T104 [FIX2] Ejecutar `godot --headless --import --path .`, la suite GUT completa y `verify_core_coverage.gd` (`100%` en `src/core/`), auditar el emparejado de `.uid`

---

## Phase 8: Fix #4 — Eliminar tintado de presas, gradiente en el haz y aterrizaje exacto (rama `fix/tractor-beam-hitbox-and-drag`)

**Purpose**: Eliminar **por completo** el tintado de entidades (campo `TerrainEntityState.abduction_tint` y los `entity.abduction_tint = ...` del controlador), trasladar el color al haz (`beam_state.has_active_prey` / `beam_state.active_radial_efficiency` alimentando `TractorBeamState.suction_color`) y, al aterrizar tras una caída/eyección, **re-centrar** `[patrol_min_x, patrol_max_x]` alrededor del punto de contacto para reanudar la caminata exactamente desde el punto y eje vertical de aterrizaje (sin salto horizontal ni vertical). TDD estricto sobre la rama activa.

### Tests for Fix #4 (TDD — Red First) ⚠️

- [ ] T105 [FIX4] Reemplazar `test_us3_abduction_tint_celeste_center_orange_edge_and_overload_red` en `tests/unit/simulation/test_abduction_loop_controller.gd` por tests que afirmen: (a) las presas **no** poseen tintado (sin campo `abduction_tint`; sprite siempre `Color.WHITE`) en borde/centro/sobrecarga; (b) `beam_state.has_active_prey` y `beam_state.active_radial_efficiency` reflejan la **mínima** eficiencia radial entre presas en `ABDUCTING`.
- [ ] T106 [FIX4] Añadir un test GUT en `tests/unit/simulation/test_abduction_loop_controller.gd` que simule una entidad levantada, eyectada lateralmente y cayendo hasta tocar el suelo, verificando que al pasar a `GROUND_PATROL` su `position` (x, y) y `ground_y` coinciden exactamente con el punto de aterrizaje (sin offset residual) y que `[patrol_min_x, patrol_max_x]` se re-centran alrededor del `x` de aterrizaje cuando este cae fuera del rango original.
- [ ] T107 [FIX4] Quitar las aserciones de `abduction_tint` en `tests/unit/simulation/test_terrain_entity_state.gd` (el campo ya no existe).

### Implementation for Fix #4 (TDD — Green & Refactor)

- [ ] T108 [FIX4] Eliminar `abduction_tint` de `src/core/simulation/terrain_entity_state.gd` y los `entity.abduction_tint = ...` de `src/core/simulation/abduction_loop_controller.gd`; en `step()` fijar `beam_state.has_active_prey` y `beam_state.active_radial_efficiency` (mínima eficiencia entre `ABDUCTING`) (depende de T105, T107)
- [ ] T109 [FIX4] En `_step_free_fall` (transición `FREE_FALL → GROUND_PATROL`) re-centrar `[patrol_min_x, patrol_max_x]` alrededor de `position.x` cuando el aterrizaje cae fuera del rango (conservando el ancho), garantizando `position.y == ground_y` exacto (depende de T106)
- [ ] T110 [FIX4] Ejecutar `godot --headless --import --path .`, la suite GUT completa y `verify_core_coverage.gd` (`100%` en `src/core/`), auditar el emparejado de `.uid`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Phase 1 (Setup)** → sin dependencias; `T067`–`T070` pueden ejecutarse en paralelo tras `T066`.
- **Phase 2 (Foundational)** → depende de `T066` (estructura compatible); bloquea `US1`, `US2` y `US3`.
- **Phase 3 (`[US1]` - P1 MVP)** → depende de Phase 2.
- **Phase 4 (`[US2]` - P1)** → depende de Phase 2 y extiende `AbductionLoopController`/`IncursionSession`/`GameSession`/`IncursionZone1` sobre `US1`.
- **Phase 5 (`[US3]` - P2)** → depende de Phase 2 y completa la física sub-paso y sobrecarga sobre `US1` y `US2`.
- **Phase 6 (Polish)** → depende de Phases 3, 4 y 5 completas.

### Parallel Opportunities

- **Phase 1**: `T067`, `T068`, `T069` y `T070` en paralelo tras `T066`.
- **Phase 2**: `T072`, `T073` y `T074` en paralelo tras `T071`.
- **Phase 3 (`[US1]`)**: `T076`, `T077` y `T078` (tests TDD) en paralelo; `T082` en paralelo con la preparación de assets de `T083` tras `T081`.
- **Phase 4 (`[US2]`)**: `T084`, `T085` y `T086` (tests TDD) en paralelo antes de `T087`.
- **Phase 5 (`[US3]`)**: `T091` y `T092` (tests TDD) en paralelo antes de `T093`.
- **Phase 6**: `T097` y `T098` en paralelo tras `T096`.

---

## Implementation Strategy

1. **MVP primero (`Phase 1 → Phase 2 → Phase 3 [US1]`)**: Entrega el procesamiento en compuerta, recompensa exacta en `BigNumber`, `IncursionHud.tscn` y feedback audiovisual completo.
2. **Identidad satírica y polifonía (`Phase 4 [US2]`)**: Añade oscilación pendular `-15°..+15°`, vocalizaciones por especie con tope *drop-new* `<= 3` y congelamiento en `Paused`.
3. **Física completa y táctica (`Phase 5 [US3]`)**: Añade piso de succión `0.20`, sobrecarga `> 1.0`, inmunidad de Chatarra y caída libre sub-paso determinista (`30 FPS` vs `144 FPS`).
4. **Gate de calidad (`Phase 6`)**: Suite GUT `100%` cobertura en `src/core/`, `gdlint`, `gdformat --check` y `.uid` emparejados.
