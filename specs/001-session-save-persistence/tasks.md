---
description: "Task list for Ciclo de Vida de Partida, Magnitudes Escalables y Persistencia Segura de Progreso"
---

# Tasks: Ciclo de Vida de Partida, Magnitudes Escalables y Persistencia Segura de Progreso

**Input**: Design documents from `/specs/001-session-save-persistence/`

**Prerequisites**: [plan.md](./plan.md) (required), [spec.md](./spec.md) (required for user stories), [research.md](./research.md), [data-model.md](./data-model.md), [contracts/](./contracts/), [quickstart.md](./quickstart.md)

**Tests**: **OBLIGATORIOS (TDD estricto Red → Green → Refactor)** conforme al Principio III de `.specify/memory/constitution.md` (`v1.1.0`): 100% de cobertura unitaria GUT en `src/core/` auditada automáticamente por `tests/tools/verify_core_coverage.gd` y pruebas de contrato GUT en `src/services/`, escritas y fallando antes de implementar cada módulo. No se exigen tests unitarios sobre escenas `.tscn` de `src/ui/`.

**Organization & Branching Rule (`Constitution §VII v1.1.0`)**: Todas las tareas se implementan **directamente sobre la rama activa del spec (`001-session-save-persistence`)** mediante commits atómicos siguiendo Conventional Commits por tarea/Historia de Usuario (sin obligación de abrir sub-ramas `feature/us-XX-...`), agrupadas por fases (Bootstrap PR → Foundational Core → `[US1]` P1 MVP → `[US2]` P2 → `[US3]` P3 → Polish).

**Mandatory Cross-Cutting `.uid` Rule (`Constitution §VII`)**: En **TODAS** las tareas que creen, renombren o muevan archivos `.gd`, `.tscn` o `.tres`, el desarrollador DEBE incluir y commitear en el **mismo commit atómico** el archivo `.uid` asociado generado por Godot `4.4.1-stable` (`T043` actúa únicamente como auditoría final de verificación).

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Ejecutable en paralelo (archivos disjuntos sin dependencias pendientes dentro de su etapa)
- **[Story]**: Trazabilidad directa a Historia de Usuario (`[US1]`, `[US2]`, `[US3]`, exclusivo de Fases 3–5)
- Todas las tareas incluyen rutas exactas relativas a la raíz del repositorio

## Path Conventions

- **Núcleo puro (`RefCounted`)**: `src/core/{math,economy,simulation,persistence}/`
- **Datos estáticos inmutables (`Resource` `.tres`)**: `src/data/`
- **Fachadas Autoload**: `src/services/`
- **Sub-escenas UI aisladas**: `src/ui/{main_menu,incursion,mothership,notifications}/`
- **Shell raíz de composición**: `scenes/main/`
- **Tests GUT y fixtures JSON**: `tests/unit/`, `tests/fixtures/`

---

## Phase 1: Setup (Shared Infrastructure & Dedicated Bootstrap PR)

**Purpose**: Inicialización del proyecto Godot `4.4.1-stable`, runner GUT headless, buses de audio, shell reactivo `Main.tscn` y pipeline CI en un micro-PR inicial dedicado (**un solo dueño** conforme al Principio VII para evitar colisiones posteriores en `project.godot` y `Main.tscn`).

- [x] T001 Integrar el addon GUT compatible con Godot `4.4.1-stable` en `addons/gut/` y definir la configuración de ejecución headless en `.gutconfig.json`
- [x] T002 [P] Crear el layout de buses de audio (`Master`, `Music` enrutado a `Master`, y `SFX` enrutado a `Master`) en `default_bus_layout.tres`
- [x] T003 [P] Configurar las reglas de análisis estático y formato canónico de GDScript (`gdlint` y `gdformat`) en `.gdlintrc`
- [x] T004 [P] Implementar el verificador automatizado de cobertura 100% sobre clases y métodos públicos de `src/core/` en `tests/tools/verify_core_coverage.gd` y crear el workflow de integración continua headless (compilación estricta Godot `4.4.1-stable`, `gdformat --check`, `gdlint`, suite GUT y bloqueo de CI si `verify_core_coverage.gd` reporta `< 100%`) en `.github/workflows/ci.yml`
- [x] T005 Crear el shell raíz reactivo 2D con contenedores `%ScreenHost` y `%OverlayLayer` (sin lógica de dominio) en `scenes/main/Main.tscn` y `scenes/main/main.gd`
- [x] T006 Configurar viewport `1920x1080` (`Forward+`, `stretch/mode="canvas_items"`, `stretch/aspect="keep"`), escena principal `res://scenes/main/Main.tscn`, `default_bus_layout.tres` y registro de Autoloads (`PlatformService`, `GameSession`) en `project.godot`

---

## Phase 2: Foundational (Blocking Prerequisites — Core Math, Base State & Facades)

**Purpose**: Infraestructura pura compartida que DEBE completarse bajo TDD antes de iniciar las Historias de Usuario `[US1]`, `[US2]` y `[US3]`.

**⚠️ CRITICAL**: Ninguna tarea de Historia de Usuario (Fase 3+) puede comenzar hasta completar esta fase con todos sus tests GUT en verde.

### Tests for Foundational Phase (TDD — Red First) ⚠️

- [x] T007 [P] Escribir tests unitarios GUT exhaustivos para `BigNumber` (inmutabilidad, cero canónico, normalización, contratos `try_parse` estricto vs `from_non_negative` acotado a `0` ante negativos y rechazo de `NaN`/`INF`, aritmética con diferencia de exponente `> 17` y `format_display()` `< 10^6` vs `>= 10^6`) en `tests/unit/math/test_big_number.gd`
- [x] T008 [P] Escribir tests unitarios GUT para `SettingsState` y `SettingsStore` (valores por defecto `100/100/100/true`, acotamiento `[0, 100]` y recuperación silenciosa ante archivo ausente o corrupto sobre ruta temporal aislada) en `tests/unit/persistence/test_settings_store.gd`
- [x] T009 [P] Escribir tests unitarios GUT para `ClockProvider`, `SimulationEngine` (acumulador de paso fijo `0.05 s`, techo `MAX_FRAME_DELTA = 0.25 s`, clamp UTC `now_utc < last_saved_utc -> 0`) e invariantes base de `GameState` en `tests/unit/simulation/test_simulation_engine.gd` y `tests/unit/simulation/test_game_state.gd`
- [x] T010 [P] Escribir tests de contrato GUT para `PlatformService` verificando degradación segura a `MockPlatformBackend` sin cliente Steam activo en `tests/unit/services/test_platform_service.gd`

### Implementation for Foundational Phase (TDD — Green & Refactor)

- [x] T011 [P] Implementar la clase inmutable `BigNumber` (`RefCounted`) cumpliendo las definiciones canónicas en `specs/001-session-save-persistence/data-model.md` para `BigNumber._mantissa` y `BigNumber._exponent` (incluyendo `format_display()`) en `src/core/math/big_number.gd`
- [x] T012 [P] Implementar `SettingsState` (`RefCounted`, cumpliendo las definiciones canónicas en `specs/001-session-save-persistence/data-model.md` para `SettingsState.master_volume_percent`, `SettingsState.music_volume_percent`, `SettingsState.sfx_volume_percent` y `SettingsState.satirical_gore_enabled`) y `SettingsStore` (`ConfigFile` sobre `user://settings.cfg`) en `src/core/persistence/settings_state.gd` y `src/core/persistence/settings_store.gd`
- [x] T013 [P] Implementar `ClockProvider` (`SystemClockProvider` y `MockClockProvider`, `RefCounted`) y `SimulationEngine` (`RefCounted`) en `src/core/simulation/clock_provider.gd` y `src/core/simulation/simulation_engine.gd`
- [x] T014 Implementar `GameState` base (`RefCounted`) cumpliendo las definiciones canónicas en `specs/001-session-save-persistence/data-model.md` para `GameState.biomass`, `GameState.scrap`, `GameState.mutant_chromosomes`, `GameState.scale_level`, `GameState.irreversible_scrap_floor`, `GameState.active_zone`, `GameState.upgrade_levels` y `GameState.last_saved_utc` en `src/core/simulation/game_state.gd` (depende de T011, T013)
- [x] T015 [P] Implementar `PlatformBackend` (`RefCounted`), `MockPlatformBackend` (`RefCounted`) y la fachada Autoload `PlatformService` conforme a `specs/001-session-save-persistence/contracts/game-session-facade.md` en `src/services/platform_backend.gd`, `src/services/mock_platform_backend.gd` y `src/services/platform_service.gd`
- [x] T016 Implementar el esqueleto tipado de la fachada Autoload `GameSession` (enumeraciones `Screen` y `NoticeKind`, señales tipadas, carga temprana de `SettingsStore` antes del Menú Principal, mapeo lineal-a-dB sobre buses `Master`, `Music` y `SFX` en `AudioServer`, y cableado de `GameSession._process(delta)` acotando `delta` e inyectándolo en `SimulationEngine` para descontar `antimatter_seconds` cuando exista una incursión activa) según `specs/001-session-save-persistence/contracts/game-session-facade.md` en `src/services/game_session.gd` (depende de T012, T013, T014, T015)

**Checkpoint**: Base matemática, estado de dominio, preferencias locales y fachadas listas en verde; comienza el desarrollo de Historias de Usuario.

---

## Phase 3: User Story 1 - Iniciar una partida nueva desde cero en Escala 1: Micro / Jardín (Priority: P1) 🎯 MVP

**Goal**: Permitir al jugador nuevo (o existente previa confirmación explícita en modal) inicializar desde cero una partida en Escala 1 (`Zona 1: Micro / Jardín`, encuadre `1x`, saldos en `0`, `20.0 s` de Antimateria, OVNI arriba al centro con `100%` de Integridad, rayo tractor apagado y entidades iniciales en suelo), conservando intactas sus preferencias globales.

**Independent Test**: Iniciar el juego sin datos previos y pulsar `"Nueva Partida"` verificando en `< 2 s` el despliegue de `Zona 1` con todos los valores base exactos, y repetir con sesión previa activa comprobando tanto `"Cancelar"` (sin cambios) como `"Confirmar"` (reinicio conservando preferencias de audio y Modo Gore Satírico).

### Tests for User Story 1 (TDD — Red First) ⚠️

- [x] T017 [P] [US1] Escribir tests unitarios GUT para `IncursionSession` verificando estado inicial de `Zona 1` (`1x`, `20.0 s` Antimateria, `100%` Integridad, anclaje superior central, rayo apagado y botín pendiente en `0`) en `tests/unit/simulation/test_incursion_session.gd`
- [x] T018 [P] [US1] Crear suite de contrato GUT para `GameSession.requires_new_game_confirmation()` y `GameSession.start_new_game(confirmed_overwrite)` (inicialización base Escala 1, rechazo sin confirmación cuando existe partida previa y preservación de `SettingsState`) en `tests/unit/services/test_game_session_contract.gd`

### Implementation for User Story 1 (TDD — Green & Refactor)

- [x] T019 [P] [US1] Implementar `IncursionSession` (`RefCounted`) cumpliendo las definiciones canónicas en `specs/001-session-save-persistence/data-model.md` para `IncursionSession.zone_id`, `IncursionSession.framing_scale`, `IncursionSession.max_antimatter_seconds`, `IncursionSession.antimatter_seconds`, `IncursionSession.ufo_integrity_percent`, `IncursionSession.ufo_spawn_anchor`, `IncursionSession.tractor_beam_active`, `IncursionSession.pending_biomass`, `IncursionSession.pending_scrap` e `IncursionSession.is_finished` en `src/core/simulation/incursion_session.gd`
- [x] T020 [US1] Implementar `requires_new_game_confirmation()`, `start_new_game(confirmed_overwrite)` y `get_active_incursion()` emitiendo `state_changed`, `incursion_started` y `screen_requested(Screen.INCURSION_ZONE_1)` en `src/services/game_session.gd` (depende de T019)
- [x] T021 [P] [US1] Crear la sub-escena aislada `MainMenu` con acción `"Nueva Partida"` y cuadro modal de confirmación de sobrescritura (`"Confirmar"` / `"Cancelar"`) usando nodos internos `%UniqueName` tipados en `src/ui/main_menu/MainMenu.tscn` y `src/ui/main_menu/main_menu.gd`
- [x] T022 [P] [US1] Crear la sub-escena 2D lateral `IncursionZone1` (`1920x1080`, encuadre `1x`, OVNI en `Vector2(960, 140)` con barra de Integridad al `100%` y rayo tractor apagado, lectura de `20.0 s` de Antimateria y generación inicial visual en suelo de hormigas y guijarros/tuercas pequeñas) en `src/ui/incursion/IncursionZone1.tscn` y `src/ui/incursion/incursion_zone_1.gd`
- [x] T023 [US1] Conectar la carga inicial de `MainMenu.tscn` y la transición reactiva hacia `IncursionZone1.tscn` mediante `GameSession.screen_requested` en `scenes/main/main.gd` (depende de T020, T021, T022)

**Checkpoint**: User Story 1 (`1.1.1`) 100% funcional y verificable de manera independiente como MVP inicial.

---

## Phase 4: User Story 2 - Autoguardado atómico del progreso y persistencia independiente de preferencias (Priority: P2)

**Goal**: Persistir automáticamente y de forma transaccional e íntegra (`save.tmp` + `SHA-256` → rotación `save.bak` → `save.json`, o purga de `save.bak` en reinicios de ciclo) el progreso ante los 4 hitos de negocio con indicador visual `"Guardado"` durante `1.5 s`, captura sin bloqueo ante errores de disco y persistencia separada de preferencias en `user://settings.cfg`.

**Independent Test**: Disparar inicio de Nueva Partida, liquidación/aborto de incursión, compra de cualquiera de las 3 mejoras semilla (incluyendo gasto de `Chatarra` hasta `0` con `Piso > 0`), confirmación de Prestigio y edición de ajustes, verificando en disco `user://saves/save.json`, `save.bak`, `user://settings.cfg`, el indicador `"Guardado"` (`1.5 s`) y la notificación controlada ante error simulado de E/S.

### Tests for User Story 2 (TDD — Red First) ⚠️

- [x] T024 [P] [US2] Escribir tests unitarios GUT para `CanonicalJson`, `Checksum` (`SHA-256`) y `SaveEnvelope` (orden lexicográfico recursivo, round-trip byte-idéntico de `BigNumber` y fallo de validación ante alteración de 1 byte) en `tests/unit/persistence/test_canonical_json_and_checksum.gd`
- [x] T025 [P] [US2] Escribir tests unitarios GUT para escritura atómica en `SaveStore` (`write_cycle_update` con rotación `.tmp` → `.bak` → `save.json`, `write_reset` con eliminación de `save.bak`, preservación del último guardado ante fallo simulado a mitad de escritura y retorno controlado de error de E/S) en `tests/unit/persistence/test_save_store.gd`
- [x] T026 [P] [US2] Escribir tests unitarios GUT para `UpgradeCalculator` y mutaciones transaccionales de `GameState` (curva exponencial `base * factor^n`, tope `max_level`, gasto legítimo de `scrap` hasta `0` con `irreversible_scrap_floor > 0`, liquidación de incursión y reinicio selectivo en Prestigio donde `BIOLOGICAL`/`ENGINEERING` vuelven a `0` y `GENETIC` se conserva) en `tests/unit/economy/test_upgrade_calculator.gd` y `tests/unit/simulation/test_game_state.gd`
- [x] T027 [P] [US2] Ampliar tests de contrato GUT para verificar autoguardado y señales `save_completed` / `save_failed` en los 4 hitos (`start_new_game`, `complete_incursion`, `purchase_upgrade`, `perform_prestige`) y aislamiento de `save_user_settings` en `tests/unit/services/test_game_session_contract.gd`

### Implementation for User Story 2 (TDD — Green & Refactor)

- [x] T028 [P] [US2] Implementar `CanonicalJson` (`RefCounted`) y `Checksum` (`HashingContext.HASH_SHA256`, `RefCounted`) conforme a `specs/001-session-save-persistence/contracts/persistence-schema.md` en `src/core/persistence/canonical_json.gd` y `src/core/persistence/checksum.gd`
- [x] T029 [US2] Implementar `SaveEnvelope` (`RefCounted`) cumpliendo las definiciones canónicas en `specs/001-session-save-persistence/data-model.md` para `SaveEnvelope.schema_version`, `SaveEnvelope.checksum_sha256`, `SaveEnvelope.payload` y `StartupSaveStatus` en `src/core/persistence/save_envelope.gd` (depende de T028)
- [x] T030 [US2] Implementar `SaveStore.write_cycle_update()` y `SaveStore.write_reset()` (`RefCounted`) con flujo atómico `.tmp`/`.bak`, purga de respaldos en reinicios de ciclo y captura controlada de errores de disco en `src/core/persistence/save_store.gd` (depende de T029)
- [x] T031 [P] [US2] Implementar `UpgradeDefinition` (`Resource`) cumpliendo las definiciones canónicas en `specs/001-session-save-persistence/data-model.md` para `UpgradeDefinition.id`, `UpgradeDefinition.display_name`, `UpgradeDefinition.description`, `UpgradeDefinition.branch`, `UpgradeDefinition.base_cost_mantissa`, `UpgradeDefinition.base_cost_exponent`, `UpgradeDefinition.cost_growth_factor` y `UpgradeDefinition.max_level` en `src/data/upgrade_definition.gd`, y crear los 3 recursos semilla inmutables en `src/data/upgrades/bio_seed_01.tres`, `src/data/upgrades/eng_seed_01.tres` y `src/data/upgrades/gen_seed_01.tres`
- [x] T032 [US2] Implementar `UpgradeCalculator` (`RefCounted`) en `src/core/economy/upgrade_calculator.gd` y operaciones transaccionales puras (`apply_incursion_liquidation`, `apply_upgrade_purchase`, `apply_prestige_reset`) en `src/core/simulation/game_state.gd` (depende de T031)
- [x] T033 [US2] Integrar `SaveStore`, `SettingsStore` y `UpgradeCalculator` en los comandos `start_new_game`, `complete_incursion`, `purchase_upgrade`, `perform_prestige` y `save_user_settings` de `src/services/game_session.gd` (depende de T030, T032)
- [x] T034 [P] [US2] Crear la sub-escena persistente `SaveNotificationOverlay` (indicador no intrusivo `"Guardado"` durante `1.5 s` con reinicio limpio de temporizador en ráfagas y banner de advertencia ante `save_failed`) en `src/ui/notifications/SaveNotificationOverlay.tscn` y `src/ui/notifications/save_notification_overlay.gd`
- [x] T035 [US2] Crear la sub-escena base `Mothership` (saldos formateados con `BigNumber.format_display()`, tarjetas de compra de las 3 mejoras semilla y acciones verificables de incursión/prestigio/ajustes) en `src/ui/mothership/Mothership.tscn` y `src/ui/mothership/mothership.gd`, e integrar `Mothership.tscn` y `SaveNotificationOverlay.tscn` en `scenes/main/Main.tscn` y `scenes/main/main.gd` (depende de T033, T034)

**Checkpoint**: User Stories 1 (`1.1.1`) y 2 (`1.1.2`) operativas e independientemente verificables con autoguardado atómico en disco.

---

## Phase 5: User Story 3 - Cargar partida guardada al iniciar, recuperación ante corrupción y migración entre versiones (Priority: P3)

**Goal**: Validar, recuperar (`save.corrupt` + fallback automático a `save.bak`), migrar secuencialmente desde esquemas previos, proteger sin sobrescribir esquemas futuros sincronizados desde la nube y habilitar `"Continuar"` (con resumen rápido de escala/zona y Cromosomas) para restaurar la sesión directamente en la **Nave Nodriza**.

**Independent Test**: Iniciar la aplicación bajo los 5 escenarios de almacenamiento (`NO_SAVE`, `LOADED_PRIMARY` con y sin migración legacy, `RECOVERED_FROM_BACKUP`, `CORRUPT_UNRECOVERABLE` y `NEWER_VERSION_BLOCKED` desde `tests/fixtures/`) verificando estado del botón `"Continuar"`, avisos en pantalla, no-inflación de `Chatarra` cuando `scrap == 0` con `piso > 0`, descarte de incursiones no liquidadas y restauración exacta en `Mothership`.

### Tests for User Story 3 (TDD — Red First) ⚠️

- [x] T036 [P] [US3] Crear los fixtures JSON de prueba para migración desde `v1` (`"schema_version": 1` hacia `CURRENT_SCHEMA_VERSION = 2`), gasto de Chatarra a cero con piso activo, corrupción de 1 byte y esquema futuro en `tests/fixtures/save_v1_legacy_missing_fields.json`, `tests/fixtures/save_v1_valid_zero_scrap_with_floor.json`, `tests/fixtures/save_v1_tampered_single_byte.json` y `tests/fixtures/save_v99_future_schema.json`
- [x] T037 [P] [US3] Escribir tests unitarios GUT para `SaveMigrator` (migración encadenada `vN -> vN+1`, relleno de campos nuevos y `sanitize_invariants()` sin inflar `scrap` al piso) en `tests/unit/persistence/test_save_migrator.gd`, y ampliar `tests/unit/persistence/test_save_store.gd` para `initialize_on_boot()` (limpieza de `save.tmp` huérfano, preservación de `save.corrupt`, restauración desde `save.bak`, corrupción doble y bloqueo intacto ante `schema_version > CURRENT_SCHEMA_VERSION`)
- [x] T038 [P] [US3] Ampliar tests de contrato GUT para secuencia de arranque (`can_continue`, `get_continue_summary`, avisos `RECOVERED_FROM_BACKUP`, `CORRUPT_SAVE_UNRECOVERABLE` y `NEWER_SCHEMA_VERSION_BLOCKED`, descarte de incursión interrumpida y clamp UTC `elapsed < 0 -> 0` al ejecutar `continue_game()`) en `tests/unit/services/test_game_session_contract.gd`

### Implementation for User Story 3 (TDD — Green & Refactor)

- [x] T039 [US3] Implementar `SaveMigrator` (`RefCounted`) y `GameState.sanitize_invariants()` (respetando la independencia de `GameState.scrap` frente a `GameState.irreversible_scrap_floor` definida en `specs/001-session-save-persistence/data-model.md`) en `src/core/persistence/save_migrator.gd` y `src/core/simulation/game_state.gd` (depende de T036, T037)
- [ ] T040 [US3] Implementar `SaveStore.initialize_on_boot()` con barrido de `save.tmp`, preservación forense `save.corrupt`, recuperación automática desde `save.bak`, migración y protección intacta de `NEWER_VERSION_BLOCKED` según `specs/001-session-save-persistence/contracts/persistence-schema.md` en `src/core/persistence/save_store.gd` (depende de T039)
- [ ] T041 [US3] Integrar `SaveStore.initialize_on_boot()`, `can_continue()`, `get_continue_summary()`, emisión de `notice_emitted` y comando `continue_game()` (transición directa a `Screen.MOTHERSHIP` con clamp UTC) en `src/services/game_session.gd` (depende de T038, T040)
- [ ] T042 [US3] Actualizar `MainMenu` (botón `"Continuar"` como acción principal con resumen de escala/zona y Cromosomas, deshabilitado cuando `can_continue() == false`, y modal de sobrescritura activo también ante `NEWER_VERSION_BLOCKED`) y `SaveNotificationOverlay` (avisos de recuperación desde respaldo, `"Archivo de guardado dañado"` y actualización requerida) en `src/ui/main_menu/MainMenu.tscn`, `src/ui/main_menu/main_menu.gd` y `src/ui/notifications/save_notification_overlay.gd` (depende de T041)

**Checkpoint**: Las 3 Historias de Usuario (`1.1.1`, `1.1.2` y `1.1.3`) quedan completas e independientemente verificables.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Higiene final de Godot `4.4+`, verificación integral de cumplimiento constitucional y ejecución completa de la guía `quickstart.md`.

- [ ] T043 [P] Ejecutar auditoría final de verificación confirmando que la regla transversal `.uid` se cumplió al 100% (todo `.gd`, `.tscn` y `.tres` bajo `src/`, `scenes/` y `tests/` posee su `.uid` commiteado sin huérfanos) y que ningún archivo en `src/core/` declara `extends Node` ni referencia `SceneTree`/Autoloads
- [ ] T044 Ejecutar la batería completa de verificación de `specs/001-session-save-persistence/quickstart.md` (`gdformat --check src/ tests/`, `gdlint src/ tests/`, `godot --headless --quit`, suite GUT headless, verificador `godot --headless -s tests/tools/verify_core_coverage.gd` exigiendo `100%` en `src/core/`, validación determinista de tiempos con reloj inyectable/monotónico para `< 2.0 s` en inicio de Nueva Partida `SC-001`, `1.5 s ± 0.1 s` con reinicio en ráfaga del indicador `"Guardado"` `SC-003` y `< 15 ms` en escritura atómica, más Escenarios A–E)

---

## Dependencies & Execution Order

### Phase Dependencies

- **Phase 1: Setup (`T001`–`T006`)**: Sin dependencias previas. Se integra primero en un micro-PR dedicado de bootstrap (un solo dueño) para congelar `project.godot`, `default_bus_layout.tres`, `Main.tscn` y `addons/gut/`.
- **Phase 2: Foundational (`T007`–`T016`)**: Depende de Phase 1. **BLOQUEA** el inicio de todas las Historias de Usuario.
- **Phase 3: User Story 1 (`T017`–`T023`, P1 MVP)**: Depende únicamente de Phase 2.
- **Phase 4: User Story 2 (`T024`–`T035`, P2)**: Depende de Phase 2 (la capa pura de persistencia `T024`–`T032` y las sub-escenas `T034`/`Mothership` pueden avanzar en paralelo a Phase 3; `T033` integra sobre `game_session.gd`).
- **Phase 5: User Story 3 (`T036`–`T042`, P3)**: Depende de Phase 2 y del sobre/almacenamiento base (`T028`–`T030` de US2) para validar, migrar y recuperar guardados existentes.
- **Phase 6: Polish (`T043`–`T044`)**: Depende de completar las Fases 3, 4 y 5.

### User Story Dependencies

```mermaid
flowchart LR
    P1["Phase 1: Bootstrap PR (T001-T006)"] --> P2["Phase 2: Foundational Core (T007-T016)"]
    P2 --> US1["Phase 3: US1 Nueva Partida P1 (T017-T023)"]
    P2 --> US2["Phase 4: US2 Autoguardado P2 (T024-T035)"]
    US2 --> US3["Phase 5: US3 Carga, Recuperacion y Migracion P3 (T036-T042)"]
    US1 --> P6["Phase 6: Polish & Quickstart Gate (T043-T044)"]
    US3 --> P6
```

### Within Each User Story (Strict TDD Cycle)

1. Escribir tests GUT primero (`Red`: confirmar fallo antes de escribir código de producción).
2. Implementar entidades/modelos puros `RefCounted` y recursos estáticos `.tres`.
3. Implementar lógica de persistencia/cálculo y comandos en `GameSession` (`Green` + `Refactor`).
4. Conectar sub-escenas `.tscn` aisladas consumiendo exclusivamente comandos y Signals tipadas de `GameSession`.

---

## Parallel Opportunities & Pair Ownership (2 Integrantes)

Siguiendo la tabla de propiedad exclusiva de `specs/001-session-save-persistence/contracts/game-session-facade.md`:

### Parallel Example: Phase 2 (Foundational)

```bash
# Integrante A (Math & Persistence):
Task: "T007 [P] Tests GUT de BigNumber en tests/unit/math/test_big_number.gd"
Task: "T008 [P] Tests GUT de SettingsStore en tests/unit/persistence/test_settings_store.gd"
Task: "T011 [P] Implementar BigNumber en src/core/math/big_number.gd"
Task: "T012 [P] Implementar SettingsState y SettingsStore en src/core/persistence/"

# Integrante B (Simulation & Services):
Task: "T009 [P] Tests GUT de ClockProvider/SimulationEngine/GameState en tests/unit/simulation/"
Task: "T010 [P] Tests GUT de PlatformService en tests/unit/services/test_platform_service.gd"
Task: "T013 [P] Implementar ClockProvider y SimulationEngine en src/core/simulation/"
Task: "T015 [P] Implementar PlatformService y MockPlatformBackend en src/services/"
```

### Parallel Example: Phase 3 (US1) + Phase 4 Core (US2) sin colisión de `.tscn`

```bash
# Integrante A (Persistencia pura de US2 + MainMenu/Overlay):
Task: "T021 [P] [US1] Crear MainMenu.tscn y main_menu.gd en src/ui/main_menu/"
Task: "T024 [P] [US2] Tests GUT de CanonicalJson/Checksum/SaveEnvelope"
Task: "T025 [P] [US2] Tests GUT de SaveStore (.tmp/.bak)"
Task: "T028-T030 [US2] Implementar CanonicalJson, Checksum, SaveEnvelope y SaveStore"
Task: "T034 [P] [US2] Crear SaveNotificationOverlay.tscn en src/ui/notifications/"

# Integrante B (IncursionSession/Zona 1 de US1 + Economía/Mothership de US2):
Task: "T017 & T019 [P] [US1] Tests e implementación de IncursionSession"
Task: "T022 [P] [US1] Crear IncursionZone1.tscn en src/ui/incursion/"
Task: "T026, T031 & T032 [US2] Tests e implementación de UpgradeDefinition (.tres semilla) y UpgradeCalculator"
Task: "T035 [US2] Crear Mothership.tscn en src/ui/mothership/"
```

---

## Implementation Strategy

### MVP First (User Story 1 — `1.1.1`)

1. Fusionar **Phase 1 (Bootstrap PR)** (`T001`–`T006`).
2. Completar **Phase 2 (Foundational)** (`T007`–`T016`) con suite GUT headless 100% en verde.
3. Completar **Phase 3 (`[US1]`)** (`T017`–`T023`).
4. **STOP & VALIDATE**: Verificar Escenario A de `quickstart.md` (inicio de Nueva Partida en Zona 1 `< 2 s` y protección modal de sobrescritura).

### Incremental Delivery (`1.1.1` → `1.1.2` → `1.1.3`)

1. **Incremento 1 (`[US1]`)**: Nueva Partida en Escala 1 + preferencias por defecto + escenario base Zona 1.
2. **Incremento 2 (`[US2]`)**: Autoguardado atómico JSON canónico + `SHA-256` (`.tmp`/`.bak`), toast `"Guardado"` (`1.5 s`), Nave Nodriza con 3 mejoras semilla y aislamiento `settings.cfg`.
3. **Incremento 3 (`[US3]` + Polish)**: Carga en arranque, botón `"Continuar"` con resumen, recuperación `.corrupt`/`.bak`, migraciones encadenadas y protección ante `schema_version` futura de Steam Cloud.
