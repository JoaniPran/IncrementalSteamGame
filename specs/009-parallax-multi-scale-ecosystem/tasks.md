---
description: "Task list for 009-parallax-multi-scale-ecosystem (TDD estricto)"
---

# Tasks: Ecosistema Multi-Escala con Entidades Residuales y Paralaje 2.5D por Profundidad

**Input**: Design documents from `specs/009-parallax-multi-scale-ecosystem/` (`plan.md`, `spec.md`, `data-model.md`, `contracts/`, `research.md`, `quickstart.md`)

**Prerequisites**: plan.md (tech stack), spec.md (user stories P1), data-model.md (entities/constraints), contracts/ (interfaces)

**Tests**: **OBLIGATORIOS** — el spec exige TDD estricto (Constitución §III) con 100% de cobertura en `src/core/`.

**Rama activa**: `sprint-2/009-parallax-multi-scale-ecosystem`. Trabajo directo sobre esta rama; **sin sub-ramas por HU** (Constitución §VII).

**Estructura de fases (TDD estricto)**: Fase 1 = tests primero (Red) → Fase 2 = implementación pura de `src/core/` (Green, 100% cobertura) → Fase 3 = integración en escena Godot + datos + suite completa + commit `.uid`.

## Formato: `- [ ] [ID] [P?] [Story] Descripción con ruta`

- **[P]**: ejecutable en paralelo (archivos distintos, sin dependencias sobre tareas incompletas).
- **[Story]**: [US1] residuales, [US2] paralaje. Las tareas de fachada/presentación transversales no llevan etiqueta.
- **Lotes de 3**: las tareas `[P]` se ejecutan en lotes de 3 simultáneos (ver "Reglas de ejecución" al final).

---

## Fase 1: Tests unitarios GUT (Red) — lógica pura de `src/core/`

**Propósito**: Escribir primero toda la suite unitaria de dominio. Cada test DEBE fallar (compilación o aserción) hasta que exista la implementación de Fase 2. Las clases/ficheros referenciados aún no existen: el fallo de compilación es el estado *Red* esperado.

- [x] T001 [P] [US1] Ampliar `tests/unit/simulation/test_terrain_entity_state.gd`: asertar `effective_visual_size()`/`effective_visual_scale()` reducen `visual_size` por `residual_visual_ratio` y sanean `NaN`/`INF`/negativos → `config.visual_size`; `config.base_biomass`/`scrap_base`/`size_multiplier`/`weight_ratio` intactos; `residual_visual_ratio ∈ (0.0, 1.0]` y `≤ 0.25` si `is_residual`; `CycleState.PURGED` terminal (sin recompensa/colisión/voz). Cita: `data-model.md` → `TerrainEntityState.origin_scale_tier`, `TerrainEntityState.is_residual`, `TerrainEntityState.residual_visual_ratio`, `TerrainEntityState.CycleState.PURGED`. — Issue: #305
- [x] T002 [P] [US1] Crear `tests/unit/simulation/test_residual_batch_controller.gd` (+ `.uid`): asertar `configure(prev_scale, prev_zone, active_scale)` fija `origin_scale_tier`/fuentes/topes; `step(delta, is_paused, camera_x, visible_half_width, active)` con `safe_dt = min(delta, SimulationEngine.MAX_FRAME_DELTA)` y subpaso `1/120 s`; lote `≤ batch_size(8)`, tope heredado `max_simultaneous(4/5)`; equivalencia 30/144 FPS; `is_paused`/`not active` no muta ni emite; reciclaje a `RECYCLE = visible_half_width × (1 + DEFAULT_RECYCLE_DISTANCE_SCREENS)`; `purge_older_than(S)` conserva `S−1`/depura `≤ S−2`; RNG seedable; saneamiento `NaN`/`INF`/negativos. Cita: `data-model.md` → `ResidualBatchController.*`, `ResidualFrameEvents.*`. — Issue: #306
- [x] T003 [P] [US2] Crear `tests/unit/simulation/test_parallax_hierarchy.gd` (+ `.uid`): asertar `sun_factor()==0.0`, `ground_factor()==1.0`; factores monótonos `far<mid<near<1.0` y no-decrecientes por escala; `active_layers(S)` conserva `{S−1,S}`, retira `≤ S−2`, promueve +1 slot, `retired=true` al superar `near`, fondo nuevo `origin=S` en slot 0. Cita: `data-model.md` → `ParallaxHierarchy.*`, `ParallaxHierarchy.DepthLayerSnapshot.*`, `ParallaxProfile.*`, `DepthSlotDefinition.*`. — Issue: #307
- [x] T004 [P] [US1] Ampliar `tests/unit/economy/test_mothership_upgrade_effects.gd`: asertar `resolve_params(base, suction_level, metabolism_level, scale_capacity_mult)` aplica el multiplicador a `max_weight_capacity` y `suction_power` (saneado `> 0.0` y finito); y con `ratio ≤ 0.10` vía `SuctionPenalty` (`tests/unit/simulation/test_suction_penalty.gd`) → `penalty ≤ 9%`, `lift ≥ 91%`. Cita: `data-model.md` → §5 `suction_capacity_mult`. — Issue: #308
- [x] T005 [P] [US1] Ampliar `tests/unit/simulation/test_tractor_beam_state.gd`: asertar `has_only_residual_prey` y `heaviest_abducting_weight_ratio`; FR-006 — solo residuales → `SUCTION_COLOR_GREEN`, mixto → color del `weight_ratio` mayor, sin abducidas → off. Cita: `data-model.md` → `TractorBeamState.has_only_residual_prey`, `TractorBeamState.heaviest_abducting_weight_ratio`. — Issue: #309
- [x] T006 [P] [US1] Ampliar `tests/unit/simulation/test_incursion_session.gd`: asertar `configure_residual_scale(prev_scale, prev_zone)` instala el `ResidualBatchController`; `purge_older_than(new_scale)` se invoca en `on_scale_level_changed`; y `ResidualFrameEvents` registra/elimina residuales en `abduction_controller`. Cita: `data-model.md` → §7 `IncursionSession`. — Issue: #310
- [x] T007 [P] [US1] Ampliar `tests/unit/simulation/test_abduction_polyphony_tracker.gd`: asertar que ráfagas de captura de entidades residuales (menos de 0.25 s) respetan el máximo de 3 voces simultáneas con política *drop-new* (FR-007, SC-005) sin saturar la mezcla de audio. Cita: `spec.md` → FR-007/SC-005; `quickstart.md` → §3 (US1-S4). — Issue: #311
- [x] T008 [P] [US1] Crear `tests/unit/simulation/test_residual_suspension_matrix.gd` (+ `.uid`): asertar la matriz de suspensión FR-008 — Pausa congela exactamente posición/velocidad/ascenso/audio y reanuda; Retirada orbital cesa la abducción, las ascendentes pasan a `FREE_FALL` y el audio se corta; retorno a Nave Nodriza limpia residuales y audio y regenera desde la Escala al desplegar; y verificar 0 ejecuciones de residuales/paralaje durante el progreso offline (FR-018, SC-008). Cita: `data-model.md` → §8 matriz de suspensión; `spec.md` → FR-008/FR-018/SC-008. — Issue: #312
- [x] T009 [P] [US1] Ampliar `tests/unit/simulation/test_scale_progression_config.gd`: asertar que `suction_capacity_mult(scale)` garantiza `ratio = weight_ratio / effective_max_weight_capacity ≤ 0.10` para las residuales más pesadas de cada salto (p. ej. `crushed_can` `1.1`, `cat` `0.85`) vía `SuctionPenalty`, cerrando SC-003 como testeable. Cita: `spec.md` → FR-004/SC-003; `data-model.md` → §5. — Issue: #313

---

## Fase 2: Implementación en `src/core/` (Green, 100% cobertura)

**Propósito**: Implementar el dominio puro hasta pasar la suite de Fase 1 con 100% de cobertura de `src/core/`. Todo hereda solo de `RefCounted`; cero `Node`/`SceneTree`/`Time`/Autoloads (Constitución §I). Todo archivo nuevo se commitea junto a su `.uid`.

> **Prerrequisito de tipo**: `ParallaxHierarchy.active_layers(active_scale, profile: ParallaxProfile)` y su test referencian `ParallaxProfile` (Resource estático). Por eso `parallax_profile.gd` (T010) se adelanta a esta fase aunque viva en `src/data/` (es dato estático, no escena).

- [x] T010 [US2] Crear `src/data/parallax/parallax_profile.gd` (+ `.uid`): clase `ParallaxProfile` (Resource) con `profile_id`, `sun_factor`, `ground_factor`, `depth_slots` y clase interna `DepthSlotDefinition` (`slot_id`, `factors: Dictionary[int, float]`); implementar `sanitize()` con `sun_factor==0.0`, `ground_factor==1.0`, slots `far<mid<near`, factores finitos `>0.0` y `<1.0` monótonos por slot y por escala. Cita: `data-model.md` → `ParallaxProfile.*`, `DepthSlotDefinition.*`. — Issue: #314
- [x] T011 [US1] Modificar `src/core/simulation/terrain_entity_state.gd`: añadir `origin_scale_tier: int = 1` (1..4), `is_residual: bool = false`, `residual_visual_ratio: float = 1.0`, estado `CycleState.PURGED = 4`; implementar `effective_visual_size() -> Vector2` y `effective_visual_scale() -> Vector2` (= `visual_size`/`visual_scale` × ratio saneado); `PURGED` terminal sin recompensa/colisión/voz; `_compute_biomass_reward`/`_compute_scrap_reward` siguen leyendo `config.base_biomass`/`scrap_base`/`size_multiplier`/`weight_ratio` originales. Cita: `data-model.md` → `TerrainEntityState.*`. — Issue: #315
- [x] T012 [US1] Crear `src/core/simulation/residual_frame_events.gd` (+ `.uid`): clase `ResidualFrameEvents` (RefCounted) con `spawn_batch: Array[Dictionary]`, `recycled: Array[StringName]`, `purged: Array[StringName]`. Cita: `data-model.md` → `ResidualFrameEvents.*`. — Issue: #316
- [x] T013 [US1] Crear `src/core/simulation/residual_batch_controller.gd` (+ `.uid`): clase `ResidualBatchController` (RefCounted) con constantes `DEFAULT_BATCH_SIZE=8`, `DEFAULT_RECYCLE_DISTANCE_SCREENS=2.0`, campos `max_simultaneous`/`batch_size`/`respawn_interval_seconds`/`source_organic_configs`/`source_inorganic_configs`/`origin_scale_tier`/`_rng` seedable; métodos `configure()`, `retain_as_residual()` (marca `is_residual`/`residual_visual_ratio=0.25`, las `ABDUCTING` completan ciclo antes), `step()` (subpaso 1/120 s, spawn en lotes `≤ batch_size` si `active_count < max_simultaneous`, reciclaje espacial ~2 pantallas), `purge_older_than()`. Depende de T011, T012. Cita: `data-model.md` → `ResidualBatchController.*`. — Issue: #317
- [x] T014 [US2] Crear `src/core/simulation/parallax_hierarchy.gd` (+ `.uid`): clase `ParallaxHierarchy` (RefCounted) + clase interna `DepthLayerSnapshot` (`origin_scale`, `slot_index`, `factor`, `retired`); métodos `active_layers(active_scale, profile)` (retención `{S−1,S}`, retiro `≤ S−2`, promoción `slot_index = base_slot + (S − origin)`, `retired` al superar `near`, fondo nuevo `origin=S` slot 0), `sun_factor()`, `ground_factor()`. Depende de T010. Cita: `data-model.md` → `ParallaxHierarchy.*`, `ParallaxHierarchy.DepthLayerSnapshot.*`. — Issue: #318
- [x] T015 [US1] Modificar `src/core/economy/mothership_upgrade_effects.gd`: añadir parámetro `scale_capacity_mult: float = 1.0` a `resolve_params()` multiplicando `max_weight_capacity` y `suction_power` tras `weight_capacity_factor`/`suction_velocity_factor` (saneado `> 0.0` finito). Cita: `data-model.md` → §5 `suction_capacity_mult`. — Issue: #319
- [ ] T016 [US1] Modificar `src/core/simulation/tractor_beam_state.gd`: añadir `has_only_residual_prey: bool = false` y `heaviest_abducting_weight_ratio: float = 0.0`; método de actualización del estado de color FR-006 (solo residuales → `SUCTION_COLOR_GREEN`; mixto → `suction_color(heaviest_abducting_weight_ratio)`; sin abducidas → off). Cita: `data-model.md` → §6 `TractorBeamState`. — Issue: #320
- [ ] T017 [US1] Modificar `src/core/simulation/abduction_loop_controller.gd`: `_body_radius(config)` usa el tamaño efectivo (`effective_visual_size()`/`effective_visual_scale()`) para que el área de captura respete la razón `≤ 1/4`; `_update_beam_color_state` aplica FR-006 usando `TractorBeamState.has_only_residual_prey`/`heaviest_abducting_weight_ratio`. Depende de T011, T016. Cita: `data-model.md` → `TerrainEntityState.effective_visual_size`, §6 color FR-006. — Issue: #321
- [ ] T018 [US1] Modificar `src/core/simulation/incursion_session.gd`: instanciar `residual_batch_controller` en `_init`; añadir `configure_residual_scale(prev_scale, prev_zone)` (invocado desde `_evaluate_scale_progression` y arranque en Escala ≥ 2); en `step_frame` llamar `residual_batch_controller.step(...)` y registrar/eliminar residuales en `abduction_controller` según `ResidualFrameEvents` de modo que hereden el limitador de polifonía (FR-007) y la matriz de suspensión (FR-008, `FREE_FALL` en Retirada orbital); en `on_scale_level_changed(new_scale)` llamar `purge_older_than(new_scale)`. Depende de T013. Cita: `data-model.md` → §7 `IncursionSession`. — Issue: #322
- [ ] T019 [US1] Modificar `src/core/simulation/scale_progression_config.gd`: recalibrar `suction_capacity_mult` (heredados `{2.0, 4.5, 10.0}`) para que la evaluación de peso residual cumpla `ratio ≤ 0.10` en el salto más bajo (`1→2`) y mantenga monotonicidad por escala; conservar `get_suction_capacity_mult()` saneado (`> 0.0`, finito). Depende de T009, T015. Cita: `data-model.md` → §5; `plan.md` → Complexity Tracking. — Issue: #323
- [ ] T020 Verificar gate de Fase 2: suite unitaria verde (`godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit`), cobertura `100%` de `src/core/` (`tests/unit/setup/test_verify_core_coverage.gd`), `gdlint src/ tests/` y `gdformat --check src/ tests/` limpios. Cita: `quickstart.md` → §2. — Issue: #324

---

## Fase 3: Integración en escena Godot + datos + suite GUT completa + commit `.uid`

**Propósito**: Materializar datos estáticos, puente de fachada y presentación; ampliar tests de integración; cerrar con suite GUT completa y commit de `.uid` junto a cada `.gd`/`.tscn`/`.tres`.

- [ ] T021 [US2] Crear `src/data/parallax/garden_micro.tres` (+ `.uid`): `ParallaxProfile` inmutable `profile_id = &"garden_micro"`, `sun_factor = 0.0`, `ground_factor = 1.0`, `depth_slots` = `far {0.15,0.25,0.35,0.45}`, `mid {0.30,0.42,0.55,0.68}`, `near {0.50,0.62,0.75,0.88}`. Cita: `data-model.md` → §3 tabla base. — Issue: #325
- [ ] T022 [US2] Crear `src/data/parallax/farm_small.tres` (+ `.uid`): `ParallaxProfile` inmutable `profile_id = &"farm_small"` con la misma tabla base de factores por escala (afinable en balance). Cita: `data-model.md` → §3. — Issue: #326
- [ ] T023 Modificar `src/services/game_session.gd`: añadir señales tipadas `residual_batch_spawned(Array[Dictionary])`, `residual_recycled(Array[StringName])`, `residual_purged(Array[StringName])`, `parallax_hierarchy_changed(int, Array[ParallaxHierarchy.DepthLayerSnapshot])`; getters `get_active_residual_batch_controller()`, `get_active_parallax_layers()`, `get_effective_suction_capacity_mult()` (ahora efectivo en física); configuración al arrancar en Escala ≥ 2 y restauración en Nueva Partida/Prestigio. Cita: `contracts/facade_and_presentation_contracts.md` → §1. — Issue: #327
- [ ] T024 [US2] Modificar `src/ui/incursion/IncursionZone1.tscn`: añadir nodo `%ForegroundParallax` (capa `near`) sin tocar `project.godot`/`Main.tscn`; committear `.tscn` con su `.uid`. Cita: `contracts/facade_and_presentation_contracts.md` → §3. — Issue: #328
- [ ] T025 [US2] Modificar `src/ui/incursion/incursion_zone_1.gd`: mapear `far`/`mid`/`near` a `%FarHorizonParallax`/`%MidgroundParallax`/`%ForegroundParallax` vía `_register_tiled_layer(layer, factor)`; consumir `parallax_hierarchy_changed` para reasignar factores y `z_index` (`sky < far < mid < near < ground < sombra < anillo < rayo < OVNI`); congelar paralaje en Pausa/Retirada y limpiar en Nave Nodriza. Cita: `contracts/facade_and_presentation_contracts.md` → §3. — Issue: #329
- [ ] T026 [US1] Modificar `src/ui/incursion/incursion_zone_1.gd`: consumir `residual_batch_spawned`/`residual_recycled`/`residual_purged`; renderizar residuales con `effective_visual_scale()`/`effective_visual_size()` (≤ 1/4) y anillo/sombra con tamaño efectivo; orgánicas con IA plena inofensiva y chatarra estática; liberar/reciclar nodos sin huérfanos. Cita: `contracts/facade_and_presentation_contracts.md` → §3. — Issue: #330
- [ ] T027 [US1] Modificar `src/ui/incursion/incursion_zone_1.gd`: leer `beam_state.has_only_residual_prey`/`heaviest_abducting_weight_ratio` para pintar verde brillante (solo residuales) o color del objetivo más pesado (mixto). Cita: `data-model.md` → §6 FR-006. — Issue: #331
- [ ] T028 Ampliar `tests/integration/test_scrap_scale_progression_cycle.gd`: evolucionar `1→2→3` y verificar residuales de Escala 1 persisten reducidas en Escala 2 y se depuran en Escala 3. Cita: `quickstart.md` → §4. — Issue: #332
- [ ] T029 Verificar `tests/integration/test_prestige_reset_cycle.gd`: Cosecha Total restaura proporciones/hitboxes/tablas de peso originales y jerarquía de Escala 1 (`residual_visual_ratio=1.0`, `is_residual=false`). Cita: `quickstart.md` → §4. — Issue: #333
- [ ] T030 Gate final: suite GUT completa headless (`-gdir=res://tests/unit -gexit` y `-gdir=res://tests/integration -gexit`), `test_verify_core_coverage.gd` 100%, `gdlint src/ tests/` y `gdformat --check src/ tests/` limpios; confirmar que todo archivo nuevo (`.gd`/`.tres`/`.tscn`) commitea junto a su `.uid` en el mismo commit (Constitución §VII). — Issue: #334

---

## Mapeo a Historias de Usuario y criterios de prueba independiente

| Historia | Prioridad | Tareas | Prueba independiente |
|---|---|---|---|
| **US1** — Conservar entidades de escala anterior en tamaño reducido y depurarlas tras dos saltos | P1 | T001, T002, T004, T005, T006, T007, T008, T009, T011, T012, T013, T015, T016, T017, T018, T019, T026, T027 | Evolucionar `1→2` en Zona 1: entidades Escala 1 reducidas (`≤ 1/4`), captura casi instantánea (velocidad `≥ 91%`, ratio `≤ 0.10`), haz verde brillante, valor íntegro sin truncar, polifonía ≤ 3 voces y matriz de suspensión; luego `→3`: Escala 1 desaparece y solo persisten Escala 2 reducidas. |
| **US2** — Proyectar capas de profundidad paralaje 2.5D y promover planos lejanos al subir de escala | P1 | T003, T010, T014, T021, T022, T024, T025 | Desplazar el OVNI: cada capa a velocidad ∝ su factor (`far<mid<near<1.0`, suelo 1:1, sol 0.0); `N→N+1` promueve planos +1 slot; `N+2` retira planos de N y libera jerarquía. |
| **Transversal** (fachada + suite) | — | T020, T023, T028, T029, T030 | Suite GUT completa verde, cobertura 100% `src/core/`, `gdlint`/`gdformat` limpios, `.uid` emparejados. |

**MVP sugerido**: US1 + US2 son ambas P1 y comparten el mismo núcleo de simulación; el entregable mínimo viable funcional es Fase 1 + Fase 2 completas (dominio puro 100% cubierto) — el bucle residual completo (US1) es la primera historia verificable de extremo a extremo.

---

## Dependencies & Execution Order

### Dependencias de fase

- **Fase 1 (Tests)**: sin dependencias entre tareas `[P]`; escribir todo primero (Red).
- **Fase 2 (Implementación)**: depende de Fase 1 (los tests definen el contrato). Orden interno:
  - T010 (`parallax_profile.gd`) antes de T014 (`parallax_hierarchy.gd`).
  - T011 (`terrain_entity_state.gd`) y T012 (`residual_frame_events.gd`) antes de T013 (`residual_batch_controller.gd`).
  - T011 y T016 (`tractor_beam_state.gd`) antes de T017 (`abduction_loop_controller.gd`).
  - T013 antes de T018 (`incursion_session.gd`).
  - T009 y T015 (`mothership_upgrade_effects.gd`) antes de T019 (`scale_progression_config.gd`).
  - T015 y T016 son independientes.
- **Fase 3 (Integración)**: depende de Fase 2 completa (Green + 100%). Orden interno:
  - T021/T022 (`.tres`) y T023 (`game_session.gd`) antes de T025/T026/T027 (UI).
  - T024 (`IncursionZone1.tscn`) antes de T025 (cableado de capas).
  - T028/T029 (integración) antes de T030 (gate final).

### Oportunidades de paralelismo

- Fase 1: las 9 tareas de test son `[P]` (archivos distintos).
- Fase 2: T011, T012, T015, T016 (y T010) son independientes entre sí; T013/T014/T017/T018/T019 dependen de sus prerrequisitos.
- Fase 3: T021 y T022 (`[P]`, archivos `.tres` distintos); T023 independiente de T024.

### Ejemplo de ejecución paralela (Fase 2)

```bash
# Lote A (3 tareas independientes):
Task: "T010 [US2] Crear src/data/parallax/parallax_profile.gd"
Task: "T011 [US1] Modificar src/core/simulation/terrain_entity_state.gd"
Task: "T015 [US1] Modificar src/core/economy/mothership_upgrade_effects.gd"

# Lote B (depende de A):
Task: "T012 [US1] Crear src/core/simulation/residual_frame_events.gd"
Task: "T014 [US2] Crear src/core/simulation/parallax_hierarchy.gd"
Task: "T016 [US1] Modificar src/core/simulation/tractor_beam_state.gd"
```

---

## Implementation Strategy

### TDD estricto (Red → Green → Refactor)

1. **Fase 1**: escribir toda la suite unitaria (T001–T009). Verificar que FALLA (Red).
2. **Fase 2**: implementar `src/core/` (T010–T019) hasta que la suite unitaria pase (Green) con 100% de cobertura; refactorizar solo tras verde (T020).
3. **Fase 3**: integrar datos/fachada/presentación y cerrar con suite completa + lint/format + commit `.uid` (T021–T030).

### Reglas de ejecución (lotes de 3, rama activa)

- **Atómicas 1:1**: cada tarea produce exactamente un cambio de archivo (o un gate verificable) con ruta explícita.
- **Lotes de 3**: ejecutar las tareas `[P]` en grupos de 3 simultáneos para respetar el flujo de trabajo en pareja sin colisiones de archivo.
- **Rama activa**: trabajar directamente sobre `sprint-2/009-parallax-multi-scale-ecosystem`; NO crear sub-ramas por HU (Constitución §VII).
- **Commits atómicos**: Conventional Commits con alcance de US/tarea (ej. `feat(us-01): residual batch controller`, `test(us-02): parallax hierarchy GUT cases`).
- **`.uid` emparejados**: todo archivo nuevo `.gd`/`.tres`/`.tscn` se commitea junto a su `.uid` en el mismo commit.
- **Sin conflictos**: no tocar `project.godot` ni `Main.tscn` (la capa `%ForegroundParallax` vive en la sub-escena aislada `IncursionZone1.tscn`).

### MVP primero

1. Fase 1 + Fase 2 → núcleo puro residual/paralaje 100% cubierto y testeable headless.
2. Fase 3 (US1 primero: `residual_batch_controller` → `game_session` → render residual) → bucle residual verificable end-to-end.
3. Fase 3 (US2: `.tres` → `parallax_hierarchy` → capas `%ForegroundParallax`) → paralaje verificable.
4. Gate final (T030) → demo/entrega.

---

## Notas

- **[P]** = archivos distintos sin dependencias; ejecutable en lotes de 3.
- **[US1]/[US2]** mapean la tarea a la historia para trazabilidad; las tareas transversales (fachada, integración, gates) no llevan etiqueta.
- Los tests de Fase 1 son *Red* por diseño hasta que exista su implementación de Fase 2.
- `SuctionPenalty` (`src/core/simulation/suction_penalty.gd`) no cambia; su curva canónica 006b se aserta vía T004 + `test_suction_penalty.gd`.
- La nota de balance del `plan.md` sobre el **ratio de peso residual ≤ 0.10** queda CERRADA por T009 + T019 (recalibración de `suction_capacity_mult` con test GUT). La nota sobre **factores de profundidad exactos** permanece como calibración de balance posterior (la arquitectura de 3 slots + promoción + retiro + fondo nuevo no cambia) y NO bloquea la implementación.
