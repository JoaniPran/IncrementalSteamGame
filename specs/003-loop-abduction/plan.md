# Implementation Plan: Loop de Abducción Orgánica y HUD Base de Incursión

**Branch**: `003-loop-abduction` | **Date**: 2026-12-09 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from [specs/003-loop-abduction/spec.md](spec.md)

## Summary

Extender el motor de incursión (`IncursionSession`) y la escena `IncursionZone1` para completar el bucle de abducción orgánica (US 3.1.1, 3.1.2, 3.1.3) y el HUD base de incursión (`IncursionHud.tscn`). El dominio puro en `src/core/simulation/` incorpora estados de entidades (`TerrainEntityState`, `EntitySpeciesConfig`), parámetros escalables (`IncursionAbductionParams`), control estricto de polifonía vocal *drop-new* `<= 3` y ráfagas SFX (`AbductionPolyphonyTracker`), y un orquestador con sub-pasos acotados (`AbductionLoopController`) que garantiza determinismo entre `30 FPS`, `144 FPS` y *frame spikes*, aritmética exacta no negativa en `BigNumber` y cero dependencias de escena.

## Technical Context

**Language/Version**: GDScript 4.4+ sobre Godot `4.4.1-stable` (tipado estático estricto, warnings elevados a error)
**Primary Dependencies**: Godot Engine `4.4.1-stable`, GUT (`addons/gut/`), `BigNumber` (`src/core/math/big_number.gd`), `SimulationEngine`, `TractorBeamState`, `SettingsState`
**Storage**: N/A en incursión activa (estado volátil en `IncursionSession`; liquidación al finalizar vía `SPEC-001` sin cambiar `schema_version = 1`)
**Testing**: GUT headless (`godot --headless -s addons/gut/gut_cmdln.gd`), `verify_core_coverage.gd` (`100%` cobertura en `src/core/`), `gdlint`, `gdformat --check`
**Target Platform**: Desktop Windows / Linux (Steam vía `PlatformService` / `MockPlatformBackend` en CI)
**Project Type**: Juego incremental 2D en Godot (`bio-harvest` / `IncrementalSteamGame`)
**Performance Goals**: Estabilidad determinista a `30 FPS`, `144 FPS` y *frame spikes* (`MAX_FRAME_DELTA = 0.25 s`); polifonía vocal `<= 3` y blender SFX acotado sin saturación
**Constraints**: Pureza absoluta en `src/core/` (`RefCounted` únicamente), cero `get_node("../...")`, emparejamiento obligatorio de `.uid` en Godot 4.4+, `BigNumber >= 0` sin `NaN`/`INF`
**Scale/Scope**: Zona 1 (Escala 1) con categorías estáticas `.tres` (estándar, grande `>= 2.0`, pesada `> 1.0`, chatarra inorgánica) y contratos parametrizados para futuras mejoras

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- [x] **Pureza del núcleo (Principio I)**: `TerrainEntityState`, `EntitySpeciesConfig`, `IncursionAbductionParams`, `AbductionPolyphonyTracker`, `AbductionLoopController`, `AbductionFrameEvents`, `TractorBeamState` e `IncursionSession` heredan exclusivamente de `RefCounted` sin referencias a `Node`, `Area2D`, `SceneTree`, `Input` ni Autoloads. `EntitySpeciesDefinition` (`Resource`) vive en `src/data/` y se convierte a `EntitySpeciesConfig` fuera de `src/core/`.
- [x] **Tipado y desacoplamiento (Principio II)**: Todas las variables, parámetros, retornos y colecciones usan tipos explícitos (`Array[T]`, `Dictionary`). La comunicación UI ↔ simulación pasa por Signals tipadas de `GameSession`, y las escenas usan exclusivamente `@onready` + `%UniqueName`.
- [x] **Precisión y TDD (Principio III)**: Toda recompensa y acumulador de Biomasa usa `BigNumber` inmutable (`>= 0`, saneado ante `NaN`/`INF`), formateado con `BigNumber.format_display()`. Cada clase nueva en `src/core/` se implementa con TDD y cobertura `100%` verificada por `verify_core_coverage.gd`.
- [x] **Determinismo temporal (Principio IV)**: `IncursionSession.step_frame` acota `delta` con `SimulationEngine.MAX_FRAME_DELTA` y `AbductionLoopController` integra por sub-pasos fijos (`<= 1/120 s`) con detección segmento-punto en compuerta y clamp estricto en `ground_y`.
- [x] **Persistencia segura (Principio V)**: Sin cambios en `GameState` ni `schema_version`; compatibilidad total con `SPEC-001`.
- [x] **Aislamiento de plataforma (Principio VI)**: Cero llamadas directas a Steam; `GameSession` y tests operan headless con `MockPlatformBackend`.
- [x] **Higiene Git + Godot (Principio VII)**: Trabajo sobre rama `003-loop-abduction`, commits atómicos Conventional Commits, sub-escena `IncursionHud.tscn` aislada y archivos `.uid` emparejados para todo nuevo `.gd`/`.tscn`/`.tres`.

*Re-evaluation post-Phase 1*: Todos los artefactos (`research.md`, `data-model.md`, `contracts/abduction-loop-and-hud-contract.md`, `quickstart.md`) cumplen al 100% los principios I–VII sin excepciones.

## Project Structure

### Documentation (this feature)

```text
specs/003-loop-abduction/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── abduction-loop-and-hud-contract.md
└── tasks.md             # (Creado posteriormente por /speckit-tasks)
```

### Source Code (repository root)

```text
src/
├── core/
│   └── simulation/
│       ├── entity_species_config.gd        # [NEW] Config pura de especie
│       ├── terrain_entity_state.gd         # [NEW] Estado de entidad + reset() pool-ready
│       ├── incursion_abduction_params.gd   # [NEW] Contrato parametrizado Escala 1
│       ├── abduction_polyphony_tracker.gd  # [NEW] Polifonía vocal <= 3 (drop-new) + blender cap
│       ├── abduction_frame_events.gd       # [NEW] Eventos estructurados por frame
│       ├── abduction_loop_controller.gd    # [NEW] Orquestador con sub-pasos deterministas
│       ├── tractor_beam_state.gd           # [MOD] Piso mínimo 0.20 + is_overloaded
│       └── incursion_session.gd            # [MOD] Integra AbductionLoopController en step_frame
├── data/
│   ├── entity_species_definition.gd        # [NEW] Resource estático inmutable
│   └── entities/
│       ├── ant_standard.tres               # [NEW] Presa estándar (< 2.0, weight <= 1.0)
│       ├── cow_large.tres                  # [NEW] Presa grande (>= 2.0, weight == 1.0)
│       ├── boulder_beast_heavy.tres        # [NEW] Presa pesada (weight > 1.0)
│       └── scrap_pebble.tres               # [NEW] Chatarra inorgánica (inmune)
├── services/
│   └── game_session.gd                     # [MOD] Signals tipadas + comandos/getters abducción
└── ui/
    └── incursion/
        ├── IncursionHud.tscn               # [NEW] Sub-escena modular HUD base
        ├── incursion_hud.gd                # [NEW] Controlador HUD reactivo
        ├── IncursionZone1.tscn             # [MOD] Instancia IncursionHud + capas feedback/audio
        └── incursion_zone_1.gd             # [MOD] Presentación entidades, partículas, impulso, SFX

tests/
└── unit/
    ├── simulation/
    │   ├── test_terrain_entity_state.gd         # [NEW]
    │   ├── test_abduction_polyphony_tracker.gd  # [NEW]
    │   ├── test_abduction_loop_controller.gd    # [NEW]
    │   ├── test_tractor_beam_state.gd           # [MOD] Piso 0.20 y overload
    │   └── test_incursion_session.gd            # [MOD] Integración abducción/pausa/racha
    └── services/
        └── test_game_session_contract.gd        # [MOD] Nuevas signals y getters
```

**Structure Decision**: Se mantiene la arquitectura en capas de `SPEC-001` y `SPEC-002` (`src/core/` puro, `src/data/` inmutable, `src/services/game_session.gd` como fachada única y `src/ui/incursion/` modularizado con `IncursionHud.tscn`).

## Complexity Tracking

No Constitution violations or exceptions required.

**Fix #2 (2026-12-13)**: gradiente radial de succión (cuadrático, piso `0.25`), retención con amortiguamiento exponencial + tope de velocidad lateral y frenado `×0.40` de la nave durante abducción activa. Sin cambios en `GameState` ni `schema_version`.

**Fix #4 (2026-12-13)**: se elimina por completo el tintado de presas (`TerrainEntityState.abduction_tint` y `modulate` en UI) y el feedback de color pasa al **propio haz/anillo** (`TractorBeamState.suction_color`, campos `has_active_prey`/`active_radial_efficiency`); además, al aterrizar tras una caída/eyección, `AbductionLoopController` re-centra `[patrol_min_x, patrol_max_x]` alrededor del punto de contacto para reanudar la caminata exactamente desde el punto y eje vertical de aterrizaje, sin salto horizontal ni vertical.
