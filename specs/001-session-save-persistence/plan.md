# Implementation Plan: Ciclo de Vida de Partida, Magnitudes Escalables y Persistencia Segura de Progreso

**Branch**: `[001-session-save-persistence]` | **Date**: 2026-12-07 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/001-session-save-persistence/spec.md`

**Note**: Planificación técnica generada por `/speckit-plan` en cumplimiento estricto de `.specify/memory/constitution.md` (`v1.1.0`).

## Summary

Implementar los cimientos funcionales y arquitectónicos de **bio-harvest** (Historias `1.1.1`, `1.1.2` y `1.1.3`): un núcleo de dominio 100% puro en GDScript tipado (`RefCounted`, sin acoplamiento a `Node` ni `SceneTree`) que provee aritmética escalable inmutable (`BigNumber`), estado consolidado de progresión (`GameState`) con catálogo declarativo inmutable de mejoras (`UpgradeDefinition` `.tres`), sesión efímera de incursión (`IncursionSession`), persistencia atómica en JSON canónico con sello `SHA-256`, rotación de respaldo (`.tmp`/`.bak`), preservación forense (`.corrupt`), migraciones secuenciales puras, protección ante esquemas futuros sincronizados por Steam Auto-Cloud y configuración local independiente (`user://settings.cfg` con 3 canales de audio y Modo Gore Satírico). La interacción con la presentación 2D (`1920x1080`, `Forward+`, `canvas_items`, `keep`) se canaliza a través de la única fachada Autoload `GameSession` hacia un shell reactivo mínimo (`Main.tscn`) y sub-escenas aisladas (`MainMenu.tscn`, `IncursionZone1.tscn`, `Mothership.tscn`, `SaveNotificationOverlay.tscn`) con propiedad exclusiva por archivo para trabajo en paralelo sin conflictos Git.

## Technical Context

**Language/Version**: GDScript `4.x` con tipado estático estricto obligatorio sobre **Godot Engine `4.4.1-stable`** (8 warnings de tipado elevados a `ERROR` en `project.godot`, colecciones tipadas `Array[T]` y `Dictionary[K, V]`).

**Primary Dependencies**: Binario estándar oficial de Godot `4.4.1-stable`, **GUT (Godot Unit Test)** (`res://addons/gut/`) para pruebas unitarias headless, **GodotSteam (GDExtension)** encapsulado detrás de `PlatformService` con fallback automático a `MockPlatformBackend`, y `gdtoolkit` (`gdlint` + `gdformat`) para verificación estática en CI.

**Storage**: Archivos locales desacoplados en `user://`:
- Progresión sincronizable por **Steam Auto-Cloud** en `user://saves/save.json` (UTF-8 JSON canónico + `checksum_sha256`), con archivos de ciclo `save.tmp`, `save.bak` y copia forense acotada `save.corrupt`.
- Preferencias locales del dispositivo excluidas de Steam Cloud en `user://settings.cfg` (`ConfigFile` INI).

**Testing**: **TDD estricto (Red → Green → Refactor)** ejecutado con **GUT** en modo `godot --headless` (`100%` de cobertura unitaria obligatoria en `res://src/core/`, más tests de contrato de `GameSession` y `PlatformService` con `MockClockProvider` y directorios temporales aislados).

**Target Platform**: Desktop PC (**Steam**: Windows y Linux / SteamOS, plano 2D lateral puro sobre renderizador `Forward+`, viewport base `1920x1080`, `stretch/mode = "canvas_items"`, `stretch/aspect = "keep"`).

**Project Type**: Desktop 2D Incremental / Active-Incursion Game (`desktop-game`).

**Performance Goals**: `60 FPS` estables en escenas 2D; transición desde confirmación de `"Nueva Partida"` a incursión inicial en `Zona 1` en `< 2 segundos` (`SC-001`); operaciones de serialización canónica + escritura atómica en `< 15 ms` sin pausa perceptible en fotogramas y con indicador visual `"Guardado"` visible durante `1.5 s ± 0.1 s` (`SC-003`).

**Constraints**: Cero `extends Node`, `SceneTree`, `Time` directo o referencias a Autoloads dentro de `res://src/core/`; Custom Resources `.tres` estrictamente de solo lectura en ejecución; tolerancia cero a `NaN`/`INF`/negativos económicos; `0` bloqueos o cierres ante disco lleno, permisos denegados, corrupción doble o esquemas futuros; ejecución 100% funcional sin cliente Steam instalado.

**Scale/Scope**: Iteración fundacional (`13 SP`: US `1.1.1` + `1.1.2` + `1.1.3`), abarcando magnitudes económicas hasta `~1e(9×10^18)`, 1 shell raíz de composición (`Main.tscn`), 4 sub-escenas UI aisladas (`MainMenu`, `IncursionZone1`, `Mothership`, `SaveNotificationOverlay`), 3 recursos `.tres` semilla de mejoras (1 por rama) y contratos listos para las épicas siguientes (`4.x`, `5.x`, `7.1.1`, `8.2.x`).

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principio Constitucional | Evaluación Pre-Fase 0 | Reevaluación Post-Fase 1 | Evidencia en Artefactos de Diseño |
| ------------------------ | --------------------- | ------------------------ | --------------------------------- |
| **I. Separación Estricta: Lógica Pura vs. Escenas** | PASS | PASS | Todo `src/core/` (`BigNumber`, `GameState`, `IncursionSession`, `UpgradeCalculator`, `SimulationEngine`, `CanonicalJson`, `Checksum`, `SaveEnvelope`, `SaveMigrator`, `SaveStore`, `SettingsStore`) hereda solo de `RefCounted`. `UpgradeDefinition` (`.tres` en `src/data/`) es inmutable. Puente único Autoload `GameSession` ([game-session-facade.md](./contracts/game-session-facade.md)). |
| **II. Estándares Estrictos de GDScript 4.4+** | PASS | PASS | `project.godot` ya tiene los 8 warnings como `ERROR` (`=2`). Uso exclusivo de `Array[T]`, `Dictionary[StringName, int]`, Signals tipadas, `%UniqueName` + `@onready` tipado interno, `Variant` confinado al borde JSON en `SaveEnvelope` y chequeo `gdlint` + `gdformat --check` ([quickstart.md](./quickstart.md)). |
| **III. Precisión Matemática, Números Grandes y TDD** | PASS | PASS | `BigNumber` inmutable (`0.0, 0` y `1.0 <= m < 10.0`), prohibición de negativos/`NaN`/`INF`, no-inflación de `scrap` frente a `irreversible_scrap_floor`, formateo `< 10^6` vs `>= 10^6` (`1.25e6`) y TDD 100% GUT sobre `src/core/` ([data-model.md](./data-model.md)). |
| **IV. Determinismo Temporal y Progreso Offline** | PASS | PASS | `ClockProvider` UTC inyectable (`now_utc: int`), acumulador fijo en `SimulationEngine` (`FIXED_TICK_SECONDS = 0.05`, `MAX_FRAME_DELTA = 0.25`) y protección contra retroceso de reloj (`max(0, now_utc - last_saved_utc)`, sin ganancias pasivas offline en esta iteración conforme a `SB-003`). |
| **V. Persistencia Local, Integridad y Steam Cloud** | PASS | PASS | Separación `user://saves/save.json` (Steam Auto-Cloud) vs `user://settings.cfg` (local). Sobre JSON canónico UTF-8 con claves ordenadas + `checksum_sha256`, escritura `.tmp` → `.bak` → `save.json`, purga de `.bak` en reinicios, preservación de `save.corrupt`, bloqueo seguro ante `schema_version` futura y `SaveMigrator` encadenado ([persistence-schema.md](./contracts/persistence-schema.md)). |
| **VI. Desacoplamiento del SDK (`PlatformService`)** | PASS | PASS | Autoload `PlatformService` delegando en `PlatformBackend` con activación automática de `MockPlatformBackend` en dev, tests GUT y CI headless sin cliente Steam ([game-session-facade.md](./contracts/game-session-facade.md)). |
| **VII. Flujo en Pareja (Git + Godot 4.4+) y CI/CD** | PASS | PASS | Bootstrap aislado en micro-PR dedicado (`project.godot`, `default_bus_layout.tres`, `Main.tscn`, `addons/gut/`), emparejamiento obligatorio de `.uid`, propiedad exclusiva de sub-escenas `.tscn` entre Integrante A e Integrante B y verificación headless en CI. |

**Resultado del Gate Constitucional**: **APROBADO (7/7 Principios en PASS, 0 violaciones)**.

## Project Structure

### Documentation (this feature)

```text
specs/001-session-save-persistence/
├── plan.md              # Este documento (plan técnico de arquitectura y estructura)
├── research.md          # Fase 0: decisiones técnicas y alternativas descartadas
├── data-model.md        # Fase 1: entidades tipadas, invariantes y máquina de estados
├── quickstart.md        # Fase 1: guía de verificación headless GUT y escenarios E2E
├── contracts/           # Fase 1: contratos formales entre capas y esquemas de disco
│   ├── game-session-facade.md
│   └── persistence-schema.md
└── tasks.md             # Fase 2: generado posteriormente por /speckit-tasks
```

### Source Code (repository root)

```text
project.godot                        # Bootstrap PR: Forward+, 1920x1080, canvas_items/keep, Autoloads
default_bus_layout.tres              # Bootstrap PR: buses Master, Music (->Master), SFX (->Master)

src/
├── core/                            # Dominio 100% puro (solo extends RefCounted, 100% cobertura GUT)
│   ├── math/
│   │   └── big_number.gd            # BigNumber inmutable (mantissa float64 + exponent int64 + format_display)
│   ├── economy/
│   │   └── upgrade_calculator.gd    # Costo exponencial puro, validación de compra y filtro por rama
│   ├── simulation/
│   │   ├── clock_provider.gd        # Interfaz ClockProvider + SystemClockProvider + MockClockProvider
│   │   ├── game_state.gd            # Estado consolidado, invariantes, liquidación y reinicio de Prestigio
│   │   ├── incursion_session.gd     # Estado efímero en memoria de incursión activa (nunca persistido)
│   │   └── simulation_engine.gd     # Acumulador de tick fijo (delta acotado) y clamp de delta UTC
│   └── persistence/
│       ├── canonical_json.gd        # Serializador UTF-8 determinista con claves ordenadas alfabéticamente
│       ├── checksum.gd              # Cálculo y verificación SHA-256 sobre bytes UTF-8 canónicos
│       ├── save_envelope.gd         # Sobre versionado (schema_version, checksum_sha256, payload)
│       ├── save_migrator.gd         # Cadena pura vN -> vN+1 y sanitización sin inflar Chatarra al piso
│       ├── save_store.gd            # Transacciones .tmp/.bak/.corrupt, barrido de arranque y errores E/S
│       ├── settings_state.gd        # Modelo inmutable/tipado de 3 canales de audio + Modo Gore Satírico
│       └── settings_store.gd        # Lectura/escritura resiliente en user://settings.cfg (ConfigFile)
├── data/                            # Definiciones estáticas inmutables (extends Resource, solo lectura)
│   ├── upgrade_definition.gd        # Clase Resource tipada (id, branch, base_cost, factor, max_level)
│   └── upgrades/
│       ├── bio_seed_01.tres         # Semilla Rama Biológica (Biomasa, se reinicia en Prestigio)
│       ├── eng_seed_01.tres         # Semilla Rama Ingeniería (Chatarra, se reinicia en Prestigio)
│       └── gen_seed_01.tres         # Semilla Árbol Genético (Cromosomas, persiste en Prestigio)
├── services/                        # Fachadas Autoload delgadas (única frontera con SceneTree/OS/Steam)
│   ├── game_session.gd              # Puente único UI <-> núcleo puro (comandos y Signals tipadas)
│   ├── platform_service.gd          # Fachada Autoload de plataforma
│   ├── platform_backend.gd          # Contrato base RefCounted de backend de plataforma
│   └── mock_platform_backend.gd     # Implementación en memoria para dev, tests GUT y fallback sin Steam
└── ui/                              # Sub-escenas 2D/Control aisladas (propiedad exclusiva por archivo)
    ├── main_menu/
    │   ├── MainMenu.tscn            # Continuar (con resumen), Nueva Partida + modal de confirmación
    │   └── main_menu.gd
    ├── incursion/
    │   ├── IncursionZone1.tscn      # Escenario base Zona 1 (1x), OVNI arriba-centro 100%, entidades iniciales
    │   └── incursion_zone_1.gd
    ├── mothership/
    │   ├── Mothership.tscn          # Saldos BigNumber, mejoras semilla, disparadores de incursión/prestigio
    │   └── mothership.gd
    └── notifications/
        ├── SaveNotificationOverlay.tscn # Indicador "Guardado" (1.5s) y avisos de recuperación/error disco
        └── save_notification_overlay.gd

scenes/
└── main/
    ├── Main.tscn                    # Shell raíz reactivo (%ScreenHost + %OverlayLayer) — PR dedicado
    └── main.gd

tests/
├── unit/                            # Espejo exacto de src/core/ + pruebas de contrato de services/
│   ├── math/
│   │   └── test_big_number.gd
│   ├── economy/
│   │   └── test_upgrade_calculator.gd
│   ├── simulation/
│   │   ├── test_game_state.gd
│   │   ├── test_incursion_session.gd
│   │   └── test_simulation_engine.gd
│   ├── persistence/
│   │   ├── test_canonical_json_and_checksum.gd
│   │   ├── test_save_migrator.gd
│   │   ├── test_save_store.gd
│   │   └── test_settings_store.gd
│   └── services/
│       ├── test_game_session_contract.gd
│       └── test_platform_service.gd
├── tools/
│   └── verify_core_coverage.gd      # Verificador headless 100% cobertura de clases/métodos en src/core/
└── fixtures/                        # Guardados JSON para migraciones, corrupción y versión futura
    ├── save_v1_legacy_missing_fields.json
    ├── save_v1_valid_zero_scrap_with_floor.json
    ├── save_v1_tampered_single_byte.json
    └── save_v99_future_schema.json

addons/
└── gut/                             # Godot Unit Test (integrado en PR inicial de bootstrap)
```

**Structure Decision**: Se adopta la arquitectura monolítica modular de Godot `4.4.1-stable` ya inicializada en la raíz del repositorio (`src/core/`, `src/data/`, `src/services/`, `src/ui/`, `scenes/main/`, `tests/unit/`, `tests/fixtures/`), haciendo físicamente explícita la frontera entre clases `RefCounted` puras (`src/core/`), recursos estáticos inmutables (`src/data/`), fachadas Autoload (`src/services/`) y sub-escenas visuales independientes (`src/ui/`). El reparto de propiedad exclusiva por sub-escena y módulo entre Integrante A (Matemática + Persistencia + `MainMenu` + `SaveNotificationOverlay`) e Integrante B (Simulación + Economía + `GameSession` + `Mothership` + `IncursionZone1`), precedido por un micro-PR de bootstrap para `project.godot`, `default_bus_layout.tres`, `Main.tscn` y `addons/gut/`, elimina colisiones de merge en archivos `.tscn` y `.uid`.

## Assumptions

- **Esquema de guardado**: `CURRENT_SCHEMA_VERSION = 2`; todo guardado con `1 <= schema_version < 2` se migra mediante `SaveMigrator` (ver [persistence-schema.md](./contracts/persistence-schema.md)).
- **GodotSteam diferido**: La integración del addon `GodotSteam` (GDExtension) y de `SteamPlatformBackend` queda diferida en esta fase; toda funcionalidad de plataforma opera detrás de `MockPlatformBackend` vía `PlatformService` (Principio VI).
- **Ramas**: La implementación se realiza directamente sobre la rama activa `001-session-save-persistence` con commits atómicos por tarea/US (Constitución §VII `v1.1.0`).

## Complexity Tracking

*No se registran violaciones a la Constitución (`v1.1.0`); todos los principios (I–VII) se cumplen de forma nativa sin requerir excepciones.*
