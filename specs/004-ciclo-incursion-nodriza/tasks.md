# Tasks: Ciclo Incursión y Nodriza MVP

**Input**: Design documents from `/specs/004-ciclo-incursion-nodriza/`
**Prerequisites**: `plan.md`, `spec.md`, `research.md`, `data-model.md`, `contracts/incursion-cycle-mothership-contract.md`, `quickstart.md`, `.specify/memory/constitution.md` (`v1.1.0`)

**Tests**: TDD estricto obligatorio (Red → Green → Refactor) con GUT. Cobertura del `100 %` de métodos/caminos públicos en `src/core/` verificada por `tests/tools/verify_core_coverage.gd`. Las tareas de integración se ejecutan al final de cada historia, tal como exige la secuencia de esta iteración.

**Organization**: Tareas agrupadas por Historia de Usuario: `[US1]` HU 4.1.1 (Barra de Antimateria), `[US2]` HU 4.1.2 (Fin de incursión y liquidación), `[US3]` HU 5.1.1 (Fuerza de Succión) y `[US4]` HU 5.4.1 (Metabolismo). Dentro de cada historia se respeta el orden obligatorio: **1) recursos/tests unitarios → 2) lógica pura `src/core/` → 3) servicios/escenas/HUD/UI → 4) tests de integración GUT**.

**Constitution v1.1.0 Enforcement**:
- **Pureza**: `src/core/` solo `RefCounted`; cero `Node`, `SceneTree`, `Time` directo o Autoloads.
- **Tipado estricto**: parámetros/retornos explícitos, `Array[T]`, `Dictionary[K, V]`, cero `Variant` implícito fuera del borde JSON.
- **BigNumber**: toda magnitud económica usa `BigNumber` inmutable; `NaN`/`INF`/negativos se sanean o rechazan explícitamente.
- **`.uid`**: cada `.gd`/`.tscn`/`.tres` nuevo o modificado se commitea con su `.uid` o atributo `uid` generado por Godot `4.4.1-stable` en el **mismo commit atómico**.
- **Rama y commits**: toda la implementación se hace directamente sobre la rama activa `004-ciclo-incursion-nodriza`; **sin sub-ramas por US**; **1 tarea = 1 commit atómico** con Conventional Commits (`test(us-01): ...`, `feat(us-01): ...`).
- **Archivos de alto conflicto**: no tocar `project.godot`, `Main.tscn` ni `export_presets.cfg` salvo tarea dedicada; esta iteración no requiere cambios en ellos.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: puede ejecutarse en paralelo (archivo distinto, sin dependencia de una tarea incompleta).
- **[Story]**: `[US1]`–`[US4]`; las fases Setup/Foundational/Polish no llevan etiqueta.
- Toda tarea incluye la ruta exacta del archivo que modifica o crea.

---

## Phase 1: Setup (Rama y Baseline)

**Purpose**: Preparar la rama activa y confirmar que el baseline actual está verde antes de introducir cambios.

- [x] T099 Verificar que la rama activa sea `004-ciclo-incursion-nodriza` (crearla desde `sprint-1/develop` si no existe), confirmar baseline GUT verde en `tests/unit/` con `.gutconfig.json` y descartar del staging cambios ajenos como `project.godot`/`index.html`

**Checkpoint**: Rama correcta y baseline verde.

---

## Phase 2: Foundational (Harness de Integración y Runner GUT)

**Purpose**: Dejar operativo el aislamiento de guardados y el runner de integración que consumirán `[US1]`–`[US4]`.

**⚠️ CRITICAL**: Ninguna tarea de integración puede ejecutarse hasta completar T100–T103. Las tareas unitarias de `src/core/` pueden comenzar tras T099.

- [x] T100 [P] Crear el helper GUT `tests/integration/helpers/save_sandbox.gd` (junto a su `.uid`) que gestione un directorio temporal `user://test_saves_<usec>`, exponga `make_store() -> SaveStore`, `get_dir() -> String` y `cleanup() -> void` para validar el guardado atómico sin tocar `user://saves/`
- [ ] T101 Crear el helper GUT `tests/integration/helpers/cycle_harness.gd` (junto a su `.uid`) que componga `SaveSandbox` + `SettingsStore` temporal + `ClockProvider.MockClockProvider` + una instancia de `GameSession` (`preload("res://src/services/game_session.gd")`), con `attach(parent: Node) -> GameSession` para insertarla en el árbol GUT, `advance(frames: int, delta: float) -> void` y `cleanup() -> void` (depende de T100)
- [x] T102 [P] Añadir `res://tests/integration` a `dirs` en `.gutconfig.json` manteniendo `include_subdirs: true`, `prefix: "test_"` y `should_exit: true`
- [ ] T103 [P] Actualizar el comando de suite GUT en `specs/004-ciclo-incursion-nodriza/quickstart.md` para incluir `tests/integration` además de `tests/unit`

**Checkpoint**: Foundation ready; los tests de integración pueden crear/limpiar `user://test_saves_*` y disponer de una `GameSession` con reloj mock.

---

## Phase 3: User Story 1 - Barra de combustible de Antimateria en el HUD (Priority: P1) 🎯 MVP

**Goal**: Mostrar una barra de Antimateria que arranca al `100 %`, desciende de forma continua y determinista, se congela exactamente en Pausa, acota picos de `delta`, fija suelo exacto `0` y activa el indicador de combustible crítico.

**Independent Test**: Iniciar una incursión y verificar barra al `100 %`, descenso lineal, congelación exacta en Pausa, equivalencia `30 FPS` vs `144 FPS` + spike, `0` valores negativos y señal de crítico al cruzar el `25 %`.

### 1. Recursos de datos y tests unitarios (Red)

> No hay `.tres` nuevos en US1: el recurso de dominio es la clase pura `AntimatterReserve`. Escribir primero los tests y verificar que fallen.

- [ ] T104 [P] [US1] Crear `tests/unit/simulation/test_antimatter_reserve.gd` (junto a su `.uid`) con carga dinámica/guardas para fallar limpiamente antes de existir la clase; cubrir `AntimatterReserve.max_seconds` (`BigNumber` `20`, `<= 0`/`NaN`/`INF` saneados), `remaining_seconds` (`BigNumber.zero() <= remaining <= max_seconds`), `drain_state` (`ACTIVE`/`PAUSED`), `is_depleted()`, `percent()`, `percent_100()`, `FUEL_CRITICAL_THRESHOLD_PERCENT = 25.0` e `is_critical()` según `data-model.md` §1.1; incluir `delta <= 0`, `NaN`, `INF`, pausa exacta, suelo `0` y frontera exacta `25.0 %`
- [ ] T105 [P] [US1] Extender `tests/unit/simulation/test_incursion_session.gd` (junto a su `.uid`) con tests Red de composición `IncursionSession.antimatter` (`data-model.md` §1.2), delegación de `apply_antimatter_tick(...)`, congelación en `set_paused(true)`, duplicado independiente y eliminación de las fuentes duplicadas `antimatter_seconds`/`max_antimatter_seconds`

### 2. Lógica pura y determinista en `src/core/` (Green)

- [ ] T106 [US1] Implementar `AntimatterReserve` (`RefCounted` puro) en `src/core/simulation/antimatter_reserve.gd` (junto a su `.uid`) cumpliendo `data-model.md` §1.1 para `AntimatterReserve.max_seconds`, `AntimatterReserve.remaining_seconds`, `AntimatterReserve.drain_state`, `AntimatterReserve.is_depleted()`, `AntimatterReserve.percent()`, `AntimatterReserve.percent_100()`, `AntimatterReserve.FUEL_CRITICAL_THRESHOLD_PERCENT` y `AntimatterReserve.is_critical()`; `apply_drain(delta)` retorna `true` solo al alcanzar `BigNumber.zero()` (suelo exacto) y `set_paused(paused)` no acumula tiempo pendiente (depende de T104)
- [ ] T107 [US1] Refactorizar `src/core/simulation/incursion_session.gd` (junto a su `.uid`) para componer `IncursionSession.antimatter` como única fuente de verdad (`data-model.md` §1.2), delegar tick/pausa/duplicado en `AntimatterReserve` y conservar `apply_antimatter_tick(...)`/`set_paused(...)` sin `Node`/`SceneTree` (depende de T105, T106)

**Checkpoint**: Núcleo puro de US1 en verde y con cobertura de caminos de `AntimatterReserve`.

### 3. Servicios, HUD y señales tipadas

- [ ] T108 [US1] Extender `tests/unit/services/test_game_session_contract.gd` (junto a su `.uid`) con tests Red de `incursion_antimatter_changed(remaining_seconds, max_seconds, percent)`, `incursion_fuel_critical_changed(is_critical)`, `get_tracked_antimatter_seconds()` respaldado por la reserva y emisión en `start_incursion`/`_process`/`set_incursion_paused` según `contracts/incursion-cycle-mothership-contract.md` §1
- [ ] T109 [US1] Consolidar la Antimateria en `src/services/game_session.gd` (junto a su `.uid`): eliminar `_antimatter_seconds`/`_antimatter_max_seconds`, usar `_active_incursion.antimatter`, emitir las dos señales nuevas y mantener `get_tracked_antimatter_seconds()` como alias de la reserva (depende de T107, T108)
- [ ] T110 [P] [US1] Añadir a `src/ui/incursion/IncursionHud.tscn` (guardado desde el editor para incluir su `uid` real embebido) los nodos `%AntimatterBar: ProgressBar` (`max_value = 100.0`, `value = 100.0`) y `%FuelCriticalLabel: Label` (`visible = false`) bajo `%TopHudHBox`
- [ ] T111 [US1] Actualizar `src/ui/incursion/incursion_hud.gd` (junto a su `.uid`) con `@onready` tipados de `%AntimatterBar`/`%FuelCriticalLabel`, sincronización de `AntimatterReserve.percent_100()` e `is_critical()` y conexión/desconexión de `incursion_antimatter_changed`/`incursion_fuel_critical_changed` (depende de T109, T110)

### 4. Tests de integración GUT

- [ ] T112 [US1] Crear `tests/integration/test_antimatter_timer_cycle.gd` (junto a su `.uid`) usando `CycleHarness`: barra al `100 %`, descenso `30 FPS` vs `144 FPS` con spike `0.25 s`, congelación exacta en Pausa, suelo `0`, `0` negativos y señales de crítico emitidas al cruzar `25 %` (depende de T101, T102, T111)

**Checkpoint**: US1 funcional y verificable de forma independiente (temporizador + HUD + señales).

---

## Phase 4: User Story 2 - Finalización automática al agotarse la Antimateria (Priority: P1)

**Goal**: Al llegar a `0` (agotamiento), apagar el rayo, detener alarmas/voces, bloquear entradas, liberar por gravedad las presas no procesadas, activar invulnerabilidad durante la retirada determinista, liquidar Biomasa/Chatarra en `BigNumber` y guardar atómicamente en `user://saves/`.

**Independent Test**: Llevar la Antimateria a `0 %` con presas `ABDUCTING` y proyectiles simulados; verificar `beam_state` apagado, liberación `ABDUCTING → FREE_FALL`, `is_invulnerable = true`, `retreat_progress` `0→1`, liquidación exacta, `schema_version = 2`, `save.json` válido y ausencia de `save.tmp`.

### 1. Recursos de datos y tests unitarios (Red)

- [ ] T113 [P] [US2] Extender `tests/unit/simulation/test_incursion_session.gd` (junto a su `.uid`) con tests Red de `IncursionSession.FinishReason`, `finish_reason`, `is_retreating`, `is_invulnerable`, `retreat_progress`, `RETREAT_DURATION_SECONDS` (`data-model.md` §1.2), `finish(AGOTAMIENTO_ANTIMATERIA)` (rayo `force_off`, vocales detenidas, velocidad cero), `step_retreat(delta)` con clamp `0..1`, `delta` inválido y liberación `ABDUCTING → FREE_FALL` sin acreditar botín
- [ ] T114 [P] [US2] Extender `tests/unit/services/test_game_session_contract.gd` (junto a su `.uid`) con tests Red de `incursion_retreat_started(reason)`, `incursion_invulnerability_changed(is_invulnerable)`, auto-liquidación al completar `retreat_progress >= 1.0`, `incursion_ended(false)` y `screen_requested(MOTHERSHIP)` según `contracts/incursion-cycle-mothership-contract.md` §1.3

### 2. Lógica pura y determinista en `src/core/` (Green)

- [ ] T115 [US2] Extender `src/core/simulation/incursion_session.gd` (junto a su `.uid`) con `FinishReason`, `finish_reason`, `is_retreating`, `is_invulnerable`, `retreat_progress` y `RETREAT_DURATION_SECONDS`, implementando `finish(reason)` y `step_retreat(delta)` según `data-model.md` §1.2, incluidos `duplicate_state()` y `delta` `NaN`/`INF`/negativo saneado (depende de T113)
- [ ] T116 [US2] Ajustar `src/core/simulation/incursion_session.gd` (junto a su `.uid`) para que tras `finish(...)` `step_frame(...)` mantenga el rayo `force_off`, delegue en `AbductionLoopController` la transición `ABDUCTING → FREE_FALL` y devuelva los ids liberados sin acreditar `pending_biomass`/`pending_scrap` (`data-model.md` §1.2; depende de T115)

**Checkpoint**: Cierre de ronda y retirada deterministas en dominio puro, con liberación por gravedad cubierta.

### 3. Servicios, escenas y Rayo Tractor

- [ ] T117 [US2] Extender `src/services/game_session.gd` (junto a su `.uid`) con `incursion_retreat_started`/`incursion_invulnerability_changed`, avance de `step_retreat` desde `_process(delta)`, liquidación única vía `GameState.apply_incursion_liquidation` + `SaveStore.write_cycle_update`, `incursion_ended(false)` y refactor de `complete_incursion(...)` para reutilizar el mismo camino sin duplicarlo (depende de T114, T116)
- [ ] T118 [US2] Actualizar `src/ui/incursion/incursion_hud.gd` (junto a su `.uid`) para ocultar `%FuelCriticalLabel` y cesar la alarma al recibir `incursion_retreat_started`/`incursion_fuel_critical_changed(false)` (depende de T117)
- [ ] T119 [US2] Actualizar `src/ui/incursion/incursion_zone_1.gd` (junto a su `.uid`) para bloquear el vuelo y animar la retirada de `%UfoNode` fuera de pantalla usando `retreat_progress`, detener `%TractorBeamSfx` y todas las voces, y ocultar rayo/anillo al recibir `incursion_retreat_started` (depende de T117)
- [ ] T120 [US2] Actualizar `src/ui/incursion/incursion_zone_1.gd` (junto a su `.uid`) para activar/desactivar el indicador visual de invulnerabilidad de `%UfoNode` al recibir `incursion_invulnerability_changed` (tintado/parpadeo, sin lógica de daño) (depende de T119)

### 4. Tests de integración GUT

- [ ] T121 [US2] Crear `tests/integration/test_incursion_liquidation_cycle.gd` (junto a su `.uid`) con `CycleHarness`: incursión con presas procesadas y en tránsito → Antimateria a `0` (agotada) → `FinishReason.AGOTAMIENTO_ANTIMATERIA` → rayo apagado/invulnerable → `retreat_progress = 1.0` → `GameState.apply_incursion_liquidation` exacta en `BigNumber` → `SaveStore.write_cycle_update` en `user://test_saves_*` → `save.json` válido con `schema_version = 2`, sin `save.tmp`, `scale_level` conservado y `screen_requested(MOTHERSHIP)` (depende de T101, T102, T120)

**Checkpoint**: US2 cierra el ciclo de ronda completo hasta la liquidación y guardado atómico.

---

## Phase 5: User Story 3 - Mejora Fuerza de Succión (Priority: P2)

**Goal**: Añadir la mejora comprable `suction_force` con coste `base 10 × 1.5^nivel_interno`, factor aditivo `1 + 0.25 × nivel_interno` sobre `suction_power` y `max_weight_capacity`, snapshot al iniciar incursión, compra atómica y UI de Nodriza con nivel display `+1` y coste formateado.

**Independent Test**: Comprar Fuerza de Succión con saldo suficiente (incluido saldo exactamente igual al coste), verificar descuento exacto, nivel `+1`, coste siguiente `10/15/22.5`, guardado atómico, snapshot `suction_power = 320 × 1.25` en display Nivel 2 y despegue de `boulder_beast_heavy` (`weight_ratio = 1.25`) que antes quedaba anclado.

### 1. Recursos de datos y tests unitarios (Red)

- [ ] T122 [P] [US3] Extender `tests/unit/economy/test_upgrade_calculator.gd` (junto a su `.uid`) con tests Red del recurso `src/data/upgrades/suction_force.tres`: existencia/carga, `UpgradeDefinition.id = &"suction_force"`, `branch = BIOLOGICAL`, `base_cost_mantissa = 1.0`/`base_cost_exponent = 1` (`10`), `cost_growth_factor = 1.5`, `max_level = 10` y curva interna `0→10`, `1→15`, `2→22.5`, incluido saldo exactamente igual al coste y nivel máximo según `data-model.md` §2.1
- [ ] T123 [US3] Crear `src/data/upgrades/suction_force.tres` (guardado desde el editor para incluir su `uid` real embebido) con los valores de `data-model.md` §2.1 para `UpgradeDefinition.id`, `UpgradeDefinition.branch`, `UpgradeDefinition.base_cost_mantissa`, `UpgradeDefinition.base_cost_exponent`, `UpgradeDefinition.cost_growth_factor` y `UpgradeDefinition.max_level` (depende de T122)
- [ ] T124 [P] [US3] Crear `tests/unit/economy/test_mothership_upgrade_effects.gd` (junto a su `.uid`) con tests Red de `MothershipUpgradeEffects.suction_velocity_factor(level)` y `MothershipUpgradeEffects.weight_capacity_factor(level)` (`1.0` en interno `0`, `1.25` en interno `1`, niveles negativos saneados), `MothershipUpgradeEffects.resolve_params(...)` devolviendo una instancia nueva con `IncursionAbductionParams.suction_power`/`max_weight_capacity` escalados y la frontera `boulder_beast_heavy` `1.25 > 1.0` vs `1.25 <= 1.25` según `data-model.md` §1.3
- [ ] T125 [P] [US3] Extender `tests/unit/simulation/test_abduction_loop_controller.gd` (junto a su `.uid`) con tests Red de despegue de `boulder_beast_heavy` usando parámetros resueltos en interno `0` (anclado) vs interno `1` (levanta), velocidad de elevación `320 × (1 + 0.25 × interno)` independiente de `30 FPS`/`144 FPS` + `MAX_FRAME_DELTA`, y saneo de niveles negativos

### 2. Lógica pura y determinista en `src/core/` (Green)

- [ ] T126 [US3] Añadir a `src/core/simulation/incursion_abduction_params.gd` (junto a su `.uid`) las constantes `IncursionAbductionParams.BASE_SUCTION_POWER = 320.0` y `IncursionAbductionParams.BASE_MAX_WEIGHT_CAPACITY = 1.0` según `data-model.md` §1.4, conservando `sanitize()` para `IncursionAbductionParams.suction_power` e `IncursionAbductionParams.max_weight_capacity` (depende de T124)
- [ ] T127 [US3] Implementar `MothershipUpgradeEffects` (`RefCounted` puro/estático) en `src/core/economy/mothership_upgrade_effects.gd` (junto a su `.uid`) con `MothershipUpgradeEffects.suction_velocity_factor(level)`, `MothershipUpgradeEffects.weight_capacity_factor(level)` y `MothershipUpgradeEffects.resolve_params(base, suction_level, metabolism_level)` aplicando solo el factor de succión y preservando el `metabolism_multiplier` base como contrato neutro (depende de T126)

**Checkpoint**: Fórmulas de Fuerza de Succión y snapshot de parámetros en verde y 100 % cubiertas.

### 3. Servicios, escena y UI de Nave Nodriza

- [ ] T128 [US3] Extender `tests/unit/services/test_game_session_contract.gd` (junto a su `.uid`) con tests Red de catálogo con `suction_force`, compra válida (saldo exacto), compra inválida por saldo/nivel máximo sin mutación, guardado atómico y snapshot `MothershipUpgradeEffects.resolve_params(...)` aplicado en `start_incursion()`/`start_new_game()` según `data-model.md` §1.3 y `contracts/incursion-cycle-mothership-contract.md` §1.2
- [ ] T129 [US3] Actualizar `src/services/game_session.gd` (junto a su `.uid`) para añadir `suction_force.tres` a `UPGRADE_RESOURCE_PATHS` y resolver el snapshot de niveles (`suction_force`) vía `MothershipUpgradeEffects.resolve_params(...)` al crear la incursión, sin re-leer niveles por frame (depende de T127, T128)
- [ ] T130 [US3] Añadir a `src/ui/mothership/Mothership.tscn` (guardado desde el editor para incluir su `uid` real embebido) el nodo `%NoActiveUpgradesLabel: Label` (`visible = false`) antes de `%UpgradesContainer` para el estado de catálogo filtrado vacío
- [ ] T131 [US3] Actualizar `src/ui/mothership/mothership.gd` (junto a su `.uid`) para filtrar las tarjetas por `ACTIVE_UPGRADE_IDS` (inicialmente `[&"suction_force"]`), mostrar `Nivel = get_upgrade_level(id) + 1` (display 1-based), coste siguiente con `BigNumber.format_display()` y botón deshabilitado si `UpgradeCalculator.is_max_level(...)` o `!UpgradeCalculator.can_afford(...)`, alternando `%NoActiveUpgradesLabel` (depende de T129, T130)

### 4. Tests de integración GUT

- [ ] T132 [US3] Crear `tests/integration/test_suction_upgrade_cycle.gd` (junto a su `.uid`) con `CycleHarness`: compra válida de `suction_force` (descuento exacto, nivel `+1`, coste siguiente `15`, guardado atómico), rechazo por saldo insuficiente/nivel máximo sin mutación, recarga del `save.json` con `upgrade_levels[&"suction_force"]` persistido y nueva incursión con `suction_power = 400.0` en interno `1` que levanta `boulder_beast_heavy` (depende de T101, T102, T131; cita `data-model.md` §3 para `GameState.apply_upgrade_purchase`, `SaveStore.write_cycle_update` y `schema_version = 2`)

**Checkpoint**: US3 comprable, persistida y con efecto real en la incursión.

---

## Phase 6: User Story 4 - Mejora Metabolismo (Priority: P3)

**Goal**: Añadir la mejora comprable `metabolism` con coste `base 10 × 1.5^nivel_interno`, factor lineal `display = interno + 1`, multiplicación exacta de Biomasa en `BigNumber` sin truncar valores positivos a `0`, sin afectar Chatarra ni daño, y reset a display Nivel 1 en Prestigio.

**Independent Test**: Comprar Metabolismo, procesar entidades orgánicas con `base_biomass` muy pequeño y verificar factor `×1`/`×2`/`×3`, valor positivo exacto sin truncar, multiplicadores neutros `1.0` combinados, Chatarra inorgánica intacta, guardado atómico, recarga y reset de `metabolism`/`suction_force` a interno `0` conservando GENETIC.

### 1. Recursos de datos y tests unitarios (Red)

- [ ] T133 [P] [US4] Extender `tests/unit/economy/test_upgrade_calculator.gd` (junto a su `.uid`) con tests Red del recurso `src/data/upgrades/metabolism.tres`: existencia/carga, `UpgradeDefinition.id = &"metabolism"`, `branch = BIOLOGICAL`, `base_cost_mantissa = 1.0`/`base_cost_exponent = 1` (`10`), `cost_growth_factor = 1.5`, `max_level = 10` y curva `0→10`, `1→15`, `2→22.5`, incluido saldo exactamente igual al coste según `data-model.md` §2.1
- [ ] T134 [US4] Crear `src/data/upgrades/metabolism.tres` (guardado desde el editor para incluir su `uid` real embebido) con los valores de `data-model.md` §2.1 para `UpgradeDefinition.id`, `UpgradeDefinition.branch`, `UpgradeDefinition.base_cost_mantissa`, `UpgradeDefinition.base_cost_exponent`, `UpgradeDefinition.cost_growth_factor` y `UpgradeDefinition.max_level` (depende de T133)
- [ ] T135 [P] [US4] Extender `tests/unit/economy/test_mothership_upgrade_effects.gd` (junto a su `.uid`) con tests Red de `MothershipUpgradeEffects.metabolism_factor(level)` (`1` en interno `0`, `2` en interno `1`, negativos saneados a `1`) y `MothershipUpgradeEffects.resolve_params(...)` fijando `IncursionAbductionParams.metabolism_multiplier = float(metabolism_factor)` según `data-model.md` §1.3
- [ ] T136 [P] [US4] Extender `tests/unit/simulation/test_abduction_loop_controller.gd` (junto a su `.uid`) con tests Red de recompensa `base_biomass × size_multiplier × metabolism_multiplier` en `BigNumber` usando parámetros resueltos: valor positivo muy pequeño que **nunca** se trunca a `0`, combinación exacta con racha/Cromosomas neutros `1.0`, y entidad `is_organic == false` que no genera Biomasa ni altera Chatarra (`FR-015`)
- [ ] T137 [P] [US4] Extender `tests/unit/simulation/test_game_state.gd` (junto a su `.uid`) con test de caracterización de `GameState.apply_prestige_reset(...)` (`data-model.md` §3): `suction_force` y `metabolism` vuelven a interno `0` (display Nivel 1) mientras los niveles `GENETIC` se conservan; dejar constancia de que la producción ya existe y el test nace verde

### 2. Lógica pura y determinista en `src/core/` (Green)

- [ ] T138 [US4] Extender `src/core/economy/mothership_upgrade_effects.gd` (junto a su `.uid`) con `MothershipUpgradeEffects.metabolism_factor(level) -> int` (`maxi(level, 0) + 1`) y actualizar `MothershipUpgradeEffects.resolve_params(...)` para fijar `IncursionAbductionParams.metabolism_multiplier`, sin división ni truncamiento, según `data-model.md` §1.3 (depende de T135)

**Checkpoint**: Fórmulas de Metabolismo y no truncamiento cubiertas en dominio puro.

### 3. Servicios y UI de Nave Nodriza

- [ ] T139 [US4] Extender `tests/unit/services/test_game_session_contract.gd` (junto a su `.uid`) con tests Red de catálogo con `metabolism`, compra válida/inválida, guardado atómico y snapshot con `metabolism_multiplier = 2.0` en interno `1` aplicado al iniciar incursión
- [ ] T140 [US4] Actualizar `src/services/game_session.gd` (junto a su `.uid`) para añadir `metabolism.tres` a `UPGRADE_RESOURCE_PATHS` y persistir las claves `upgrade_levels[&"suction_force"]`/`upgrade_levels[&"metabolism"]` dentro del esquema v2 (`data-model.md` §3), reutilizando `purchase_upgrade(...)` y el snapshot genérico ya existente (depende de T138, T139)
- [ ] T141 [US4] Actualizar `src/ui/mothership/mothership.gd` (junto a su `.uid`) para añadir `&"metabolism"` a `ACTIVE_UPGRADE_IDS`, de modo que la tarjeta de Metabolismo aparezca filtrada junto a Fuerza de Succión con nivel display `+1`, coste formateado y estado deshabilitado por saldo/nivel máximo (depende de T140)

### 4. Tests de integración GUT

- [ ] T142 [US4] Crear `tests/integration/test_metabolism_liquidation_purchase_cycle.gd` (junto a su `.uid`) con `CycleHarness` y el ciclo completo solicitado: incursión → Antimateria `0 %` → liquidación → guardado atómico en `user://test_saves_*` → compra de `metabolism` → segundo guardado atómico → nueva incursión con factor `×2` → recompensa orgánica positiva exacta sin truncar → Chatarra inorgánica intacta → recarga del `save.json` con `schema_version = 2` y niveles persistidos (depende de T101, T102, T141; cita `data-model.md` §3 para `GameState.apply_incursion_liquidation`, `GameState.apply_upgrade_purchase`, `SaveStore.write_cycle_update` y `schema_version`)

**Checkpoint**: US4 completa y el ciclo Incursión → Liquidación → Guardado → Compra queda verificado end-to-end.

---

## Phase 7: Polish & Cross-Cutting Concerns

**Purpose**: Gate final de calidad, cobertura, formato, `.uid` y validación del quickstart.

- [ ] T143 Ejecutar la suite GUT completa headless (`tests/unit` + `tests/integration`) y `tests/tools/verify_core_coverage.gd`, corrigiendo cualquier método público de `src/core/` sin cobertura hasta obtener `100.00 %`
- [ ] T144 [P] Ejecutar `gdlint src/ tests/` y `gdformat --check src/ tests/` corrigiendo advertencias, líneas largas y orden de definiciones sin alterar comportamiento
- [ ] T145 [P] Auditar el emparejamiento `.uid` de todos los `.gd`/`.tscn`/`.tres` nuevos o modificados: cada `.gd` con su sidecar `.gd.uid` y cada `.tscn`/`.tres` con su atributo `uid` embebido real (generado por Godot 4.4.1 al guardar desde el editor; prohibido crearlos a mano sin `uid`); corregir cualquier archivo sin `uid` y confirmar que `schema_version = 2` permanece sin migración (`data-model.md` §3), usando `git ls-files` y revisión de `src/`
- [ ] T146 [P] Validar los escenarios de `specs/004-ciclo-incursion-nodriza/quickstart.md`, incluido el guardado real en `user://saves/`, y auditar el historial de la rama `004-ciclo-incursion-nodriza`: commits atómicos 1:1, sin sub-ramas por US y sin cambios accidentales en `project.godot`/`Main.tscn`
- [ ] T147 [P] Crear `tests/integration/test_prestige_reset_cycle.gd` (junto a su `.uid`) con `CycleHarness` para verificar end-to-end el reset (`FR-016`/`SC-007`): compra de `suction_force` y `metabolism` (niveles internos `>= 1`) → `GameState.apply_prestige_reset(...)` → verificar `upgrade_levels[&"suction_force"]`/`upgrade_levels[&"metabolism"]` a `0` (display Nivel 1), conservación de `mutant_chromosomes` y niveles `GENETIC`, guardado atómico y recarga del `save.json` con los niveles reseteados y `schema_version = 2` (depende de T101, T102, T142; cita `data-model.md` §3 para `GameState.apply_prestige_reset` y `SaveStore.write_cycle_update`)

---

## Dependencies & Execution Order

### Phase Dependencies

- **Phase 1 (Setup)**: sin dependencias; T099 primero.
- **Phase 2 (Foundational)**: depende de T099; T100 primero, T102/T103 pueden ir en paralelo con T101. Bloquea las tareas de integración, no las unitarias de `src/core/`.
- **Phase 3 (`[US1]`)**: depende de T099 y, para T112, de Phase 2.
- **Phase 4 (`[US2]`)**: depende de `[US1]` (la reserva de Antimateria es su fuente de verdad) y Phase 2 para T121.
- **Phase 5 (`[US3]`)**: depende de `[US2]` para la integración end-to-end (T132); sus unitarios (T122–T127) pueden comenzar tras T099.
- **Phase 6 (`[US4]`)**: depende de `[US3]` porque comparte `MothershipUpgradeEffects`, catálogo y flujo de compra; T142 requiere el ciclo de `[US2]`.
- **Phase 7 (Polish)**: depende de todas las historias completas.

### User Story Dependencies

- **US1 (P1)**: independiente tras Setup; entrega el temporizador y la barra.
- **US2 (P1)**: depende de US1; entrega el cierre de ronda y la liquidación.
- **US3 (P2)**: depende de US1/US2 para la integración end-to-end; su dominio de efectos puede implementarse tras US2.
- **US4 (P3)**: depende de US3 por la clase compartida `MothershipUpgradeEffects` y el catálogo.

### Within Each User Story

1. Los tests de la fase 1 se escriben y **fallan** antes de implementar.
2. La lógica de `src/core/` se implementa después y debe dejar el test en verde.
3. Los servicios/escenas/UI se conectan por señales tipadas, sin lógica de dominio en `src/ui/`.
4. El test de integración se escribe al final de la historia y verifica el flujo real con `GameSession` + `SaveStore` temporal.
5. Cada tarea es un commit atómico; los `.uid` acompañan a su archivo en el mismo commit.

### Parallel Opportunities

- **Setup/Foundational**: T100, T102 y T103 en paralelo; T101 tras T100.
- **US1**: T104 y T105 en paralelo; T110 (`IncursionHud.tscn`) en paralelo con T108/T109.
- **US2**: T113 y T114 en paralelo; T119 y T120 son secuenciales por compartir `incursion_zone_1.gd`.
- **US3**: T122, T124 y T125 en paralelo; T123 tras T122; T126 tras T124; T127 tras T126.
- **US4**: T133, T135, T136 y T137 en paralelo; T134 tras T133; T138 tras T135.
- **Polish**: T144, T145, T146 y T147 en paralelo tras T143.

---

## Parallel Example: User Story 3

```bash
# Tests unitarios independientes (Red) en paralelo:
Task: "Extender tests/unit/economy/test_upgrade_calculator.gd para suction_force"
Task: "Crear tests/unit/economy/test_mothership_upgrade_effects.gd para succión"
Task: "Extender tests/unit/simulation/test_abduction_loop_controller.gd para peso/succión"

# Después, en secuencia:
Task: "Crear src/data/upgrades/suction_force.tres"
Task: "Añadir constantes BASE_SUCTION_POWER/BASE_MAX_WEIGHT_CAPACITY"
Task: "Implementar MothershipUpgradeEffects para succión"
```

## Parallel Example: User Story 4

```bash
# Tests unitarios independientes (Red) en paralelo:
Task: "Extender tests/unit/economy/test_upgrade_calculator.gd para metabolism"
Task: "Extender tests/unit/economy/test_mothership_upgrade_effects.gd para metabolismo"
Task: "Extender tests/unit/simulation/test_abduction_loop_controller.gd para no truncamiento"
Task: "Extender tests/unit/simulation/test_game_state.gd para reset de prestigio"

# Después, en secuencia:
Task: "Crear src/data/upgrades/metabolism.tres"
Task: "Implementar metabolism_factor/resolve_params"
Task: "Actualizar GameSession y mothership.gd"
Task: "Test de integración del ciclo completo"
```

---

## Implementation Strategy

### MVP First (US1 + US2, ambas P1)

1. Completar Phase 1 + Phase 2.
2. Completar `[US1]`: temporizador/reserva, señales y barra de Antimateria.
3. Completar `[US2]`: cierre automático, retirada invulnerable, liquidación y guardado atómico.
4. **STOP and VALIDATE**: ejecutar T112 y T121; el ciclo de ronda debe cerrar sin compras todavía.
5. Este es el MVP real: US1 sola solo muestra el temporizador, pero no cierra el bucle.

### Incremental Delivery

1. Setup + Foundational → harness listo.
2. US1 → barra y temporizador verificables → demo.
3. US2 → fin de ronda y liquidación → demo del bucle completo.
4. US3 → primera mejora comprable con efecto físico → demo.
5. US4 → multiplicador económico y ciclo compra/liquidación completo → demo final.
6. Polish → cobertura, lint, formato, `.uid` y quickstart.

### Branch & Commit Strategy

- Trabajar **directamente** en `004-ciclo-incursion-nodriza`; no crear `feature/us-XX-*`.
- Un commit por tarea, en el orden T099→T147, sin mezclar tareas de historias distintas.
- Commits de test primero (`test(us-0X): ...`) y de implementación después (`feat(us-0X): ...`), salvo tareas de test de caracterización que nacen verdes.
- Incluir `.uid`/`uid` en el mismo commit que su `.gd`/`.tscn`/`.tres`.

---

## Traceability (FR/SC → Tasks)

| Requisito | Tareas principales |
|---|---|
| `FR-001`–`FR-004` (barra, capacidad, pausa, delta acotado) | T104–T112 |
| `FR-005`–`FR-008` (fin de ronda, liberación, invulnerabilidad, liquidación/guardado) | T113–T121 |
| `FR-009`–`FR-012` (compra, curva 1.5, succión, botón deshabilitado) | T122–T132 |
| `FR-013`–`FR-016` (Metabolismo, combinación neutra, Chatarra intacta, reset) | T133–T142, T147 |
| `FR-017` (`BigNumber`/no negatividad/saneo) | T104, T106, T122, T133, T136, T142, T143 |
| `SC-001`/`SC-002` (100 % inicial, 30 vs 144 FPS, pausa exacta) | T112 |
| `SC-003`/`SC-004` (cierre completo, botín exacto, guardado atómico) | T121 |
| `SC-005` (compra válida/inválida y coste siguiente) | T132, T142 |
| `SC-006` (Metabolismo exacto, sin truncar, Chatarra intacta) | T136, T142 |
| `SC-007` (reset a Nivel 1 conservando GENETIC) | T137, T147 |

---

## Notes

- `[P]` significa archivos distintos y sin dependencia de una tarea incompleta; no implica saltarse el orden TDD de la historia.
- Las tareas de UI no requieren cobertura unitaria del 100 %, pero no pueden contener fórmulas de dominio.
- Toda aritmética de Biomasa/Chatarra/costes y Antimateria se verifica con `BigNumber` inmutable y suelo `0` según `research.md` §1.
- Mantener `schema_version = 2`; las claves nuevas de `upgrade_levels` son compatibles con el esquema v2 y no requieren migración.
- No persistir `IncursionSession`: el estado de incursión es volátil; solo se guardan banco global y niveles de mejora.
- Evitar tareas multi-archivo gigantes: cada tarea toca un archivo principal y, como máximo, su `.uid` acompañante.
