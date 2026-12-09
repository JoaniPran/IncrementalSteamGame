# Implementation Plan: Abduction Loop & Base HUD

**Branch**: `003-abduction-loop-hud-base` | **Date**: 2025-01-01 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/003-abduction-loop-hud-base/spec.md`

## Summary

Feature 003 cierra el loop de captura: detección en tiempo real de entidades orgánicas dentro del cono del tractor beam, elevación hacia el hatch inferior con velocidad = Suction Power modulada por resistencia de peso, procesamiento al contactar el hatch con recompensa de Biomass (base × size × Metabolism) vía BigNumber, feedback visual/sonoro (micro-impulso, partículas con paleta Satirical Gore, indicador flotante K/M con un decimal, SFX blender con polifonía ≤4). El núcleo puro (detección de contacto, cálculo de recompensa, formateo de magnitud, reglas de incursión) vive en `RefCounted` sin dependencias de escena; la UI (partículas, animaciones, audio) vive en `src/ui/`.

## Technical Context

**Language/Version**: GDScript 4.x (Godot 4.4.1-stable)
**Primary Dependencies**: Godot 4.4.1-stable, GUT (Godot Unit Test), GodotSteam vía GDExtension (solo para builds `steam`)
**Testing**: GUT headless (`godot --headless`), suite completa en CI
**Target Platform**: Desktop (Steam)
**Performance Goals**: 60 fps; tick fijo 10-20 Hz (`FIXED_TICK_SECONDS` 0.05-0.1s); `MAX_FRAME_DELTA` cap por frame; hasta ~N entidades simultáneas en haz (definido en research)
**Constraints**: Cero dependencias de escena en `src/core/`; 100% cobertura GUT en `src/core/`; BigNumber inmutable para Biomass; rechazo explícito de NaN/INF/negativos; tipado estático total; `gdlint` + `gdformat --check` limpios; `.uid` emparejados
**Scale/Scope**: 2 User Stories (US1 detección/elevación, US2 procesamiento/recompensa), 19 FR, 6 SC, 8 edge cases

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- [x] **Pureza del núcleo**: Toda lógica de contacto con hatch, cálculo de Biomass, formateo de magnitud, reglas de fin de incursión y prioridad de contacto vs. fin reside en `src/core/` heredando solo `RefCounted`. UI (partículas, micro-impulso, audio) aislada en `src/ui/` usando `Node`. La única fachada Autoload es `GameSession`.
- [x] **Tipado y desacoplamiento**: Colecciones tipadas (`Array[StringName]`, `Dictionary[StringName, OrganicEntityDefinition]`), cero `get_node("../...")`, comunicación vía Signals tipadas de `GameSession` y Custom Resources estáticos (`.tres` inmutables).
- [x] **Precisión y TDD**: Biomass usa `BigNumber` inmutable; toda fórmula (recompensa, formateo, contacto) con tests GUT al 100% escritos Red→Green→Refactor antes de integrar a `GameSession`. Rechazo explícito de NaN/INF/negativos en Biomass.
- [x] **Determinismo temporal**: Elevación y contacto evaluados sobre tick fijo con `delta` inyectado; `IncursionSession.step_frame()` ya capa `dt` con `SimulationEngine.MAX_FRAME_DELTA`. Fin de incursión prioriza sobre contacto en mismo paso.
- [x] **Persistencia segura**: Esta feature no introduce nuevos campos en `GameState` persistido (Biomass acumulado ya existe como `pending_biomass`). No requiere migración de schema. Si en Phase 1 se detecta nuevo estado persistido, añadir migración + fixture.
- [x] **Aislamiento de plataforma**: Sin llamadas a Steam. Paleta Satirical Gore Mode se consulta vía estado existente (US 1.2.1), no vía `PlatformService`.
- [x] **Higiene Git + Godot**: Rama activa `003-abduction-loop-hud-base`; commits atómicos Conventional Commits con alcance US/tarea; `.uid` emparejados; sin modificaciones a `project.godot`/`Main.tscn` salvo PR dedicado.

## Project Structure

### Documentation (this feature)

```text
specs/003-abduction-loop-hud-base/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/           # Phase 1 output (señales, recursos)
└── tasks.md             # Phase 2 output (/speckit-tasks, no ahora)
```

### Source Code (repository root)

```text
src/
├── core/
│   ├── math/
│   │   ├── big_number.gd                 # (existente) BigNumber inmutable
│   │   └── magnitude_formatter.gd        # NUEVO: formateo K/M con un decimal (+5.0, +1.5K, +1.2M)
│   ├── economy/
│   │   ├── upgrade_calculator.gd         # (existente)
│   │   └── biomass_reward_calculator.gd  # NUEVO: base × size × metabolism via BigNumber, rechazo NaN/INF/neg
│   └── simulation/
│       ├── incursion_session.gd          # (existente) extender: entidades en haz, contacto hatch, fin prioridad
│       ├── tractor_beam_state.gd         # (existente) is_point_in_beam, suction
│       ├── ufo_flight_state.gd           # (existente) BASE_KEYBOARD_MAX_SPEED = 760 → umbral 380 px/s
│       ├── organic_entity_state.gd       # NUEVO: RefCounted puro, estado de abducción por entidad
│       ├── hatch_capture_resolver.gd     # NUEVO: distancia euclidiana ≤ radio (24 px) al centro del hatch
│       └── ground_entity_spawner.gd      # NUEVO: spawner mínimo para hormigas Zona 1 (RefCounted puro)
├── data/
│   ├── organic_entity_definition.gd      # NUEVO: Resource estático (base_biomass, size_multiplier, weight_ratio)
│   ├── ground_entity_spawner_definition.gd # NUEVO: Resource estático (spawn_interval, max_active, spawn_radius, velocity_variance)
│   └── upgrades/...                      # (existente)
├── services/
│   ├── game_session.gd                  # (existente) extender: señales tipadas de captura/procesamiento
│   └── ...
└── ui/
    └── incursion/
        ├── abduction_feedback_controller.gd   # NUEVO: micro-impulso UFO (<0.12s), intensidad si size≥2.0
        ├── particle_jet_emitter.gd            # NUEVO: jet descendente, paleta Gore/verde #39FF14, densidad por size
        ├── floating_reward_indicator.gd       # NUEVO: indicador flotante ascendente con MagnitudeFormatter
        ├── blender_sfx_player.gd             # NUEVO: SFX channel, polifonía ≤4, pitch variation
        └── ground_entity_spawner_view.gd     # NUEVO: vista del spawner (debug visual de spawn points)

tests/
├── unit/
│   ├── math/
│   │   ├── test_big_number.gd            # (existente)
│   │   └── test_magnitude_formatter.gd   # NUEVO
│   ├── economy/
│   │   ├── test_upgrade_calculator.gd    # (existente)
│   │   └── test_biomass_reward_calculator.gd # NUEVO
│   └── simulation/
│       ├── test_incursion_session.gd      # (existente) extender casos 003
│       ├── test_organic_entity_state.gd  # NUEVO
│       ├── test_hatch_capture_resolver.gd # NUEVO
│       └── test_ground_entity_spawner.gd  # NUEVO
└── fixtures/                             # (sin cambios salvo si se añade estado persistido)
```

**Structure Decision**: Extensión in-place de la arquitectura existente. Lógica pura nueva en `src/core/{math,economy,simulation}`; recursos estáticos en `src/data/`; UI aislada en `src/ui/incursion/`. No se añaden proyectos ni Autoloads nuevos. `GameSession` se extiende con señales tipadas, sin cambiar su rol de fachada.

## Complexity Tracking

> Fill ONLY if Constitution Check has violations that must be justified

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| (ninguna prevista) | — | — |

Si en Phase 1 se requiere un nuevo Autoload o modificar `project.godot`/`Main.tscn`, aislar en PR dedicado (Principio VII).

## Phase 0 — Research (research.md)

Objetivo: confirmar dependencias existentes y ausencias.

- Verificar `tractor_beam_state.gd` (`is_point_in_beam`, `get_suction_effectiveness_at`, `captured_entity_ids`, `force_off`).
- Verificar `incursion_session.gd` (`step_frame`, `finish`, `add_pending_loot`, `is_finished`, `antimatter_seconds`).
- Verificar `ufo_flight_state.gd` (`BASE_KEYBOARD_MAX_SPEED = 760.0` → umbral moderado = 380 px/s).
- Verificar `big_number.gd` (add/mul/zero, inmutabilidad, normalización).
- Confirmar ausencias: NO existe formateador K/M, NO existe límite de polifonía de audio, NO existe umbral "velocidad moderada" en código.
- Confirmar `OrganicEntity`/definiciones de entidades y Metabolism multiplier / streak counter / Antimatter depletion / Satirical Gore Mode availability.
- Decidir máximo de entidades simultáneas en haz y radio de hatch (24 px configurable) — ya clarificado.
- Decidir representación de estado de abducción por entidad (id, posición, size_multiplier, weight_ratio, base_biomass, abduction_state, processed flag).

## Phase 1 — Design (data-model.md, contracts/, quickstart.md)

- **data-model.md**: `OrganicEntityDefinition` (Resource estático: `base_biomass: BigNumber`, `size_multiplier: float`, `weight_ratio: float`, `entity_type: StringName`); `GroundEntitySpawnerDefinition` (Resource estático: `spawn_interval: float`, `max_active: int`, `spawn_radius: float`, `velocity_variance: float`, `entity_type: StringName`); `OrganicEntityState` (RefCounted puro: id, position, velocity, size_multiplier, weight_ratio, base_biomass, state enum [GROUND/ABDUCTING/FALLING/PROCESSED], processed: bool); `GroundEntitySpawner` (RefCounted puro: spawner_definition, active_entities: Array[OrganicEntityState], timer: float, zone_bounds: Rect2); `HatchCaptureResolver` (radio circular configurable, default 24 px); `BiomassRewardCalculator` (base × size × metabolism, rechazo NaN/INF/neg); `MagnitudeFormatter` (K/M, un decimal).
- **contracts/**: señales tipadas de `GameSession`:
  - `entity_detected(entity_id: StringName)`
  - `entity_abducted(entity_id: StringName)`
  - `entity_released(entity_id: StringName)` (free fall)
  - `entity_processed(entity_id: StringName, biomass: BigNumber)`
  - `overload_started(entity_id: StringName)` / `overload_cleared()`
  - `incursion_finished()` (prioridad sobre contacto en mismo paso)
  - Contrato de `HatchCaptureResolver.is_captured(entity_pos, hatch_center) -> bool`.
  - Contrato de `BiomassRewardCalculator.compute(base, size, metabolism) -> BigNumber` (null si inválido).
  - Contrato de `MagnitudeFormatter.format(value: float) -> String` (siempre un decimal).
  - Contrato de `GroundEntitySpawner.spawn(dt: float) -> Array[OrganicEntityState]` (devuelve nuevas entidades spawneadas).
  - Contrato de `GroundEntitySpawner.update_active(dt: float) -> void` (actualiza entidades en suelo, aplica movimiento aleatorio).
- **quickstart.md**: escenario end-to-end (chicken, detección → elevación → hatch → reward) + casos borde + spawner Zona 1 (hormigas).

## Phase 2 — Tasks (no ahora)

Se generará con `/speckit-tasks` a partir de este plan + spec. Cada tarea = commit atómico.

## Assumptions

- Reutiliza overload color y modulación de resistencia (US 2.2.2/2.2.4), Metabolism multiplier (US 6.1.3), streak counter (US 4.1.4), Antimatter depletion signal (US 4.1.2), Satirical Gore Mode (US 1.2.1), panic vocal audio (US 3.1.2).
- `pending_biomass` ya acumula Biomass en `IncursionSession`; esta feature suma vía `add_pending_loot`.
- No hay cambios de schema de save → sin migración.

## Risks & Mitigations

- **Polifonía SFX**: límite 4 voces simultáneas; si se supera, encadenar/modular con pitch variation. Mitigación: contador de voces activas en `BlenderSfxPlayer` (UI, no core).
- **Formato de magnitud**: siempre un decimal (K≥1000, M≥1.000.000). Mitigación: tests exhaustivos en `test_magnitude_formatter.gd`.
- **Prioridad fin de incursión vs. contacto**: si `is_finished` ya true al evaluar contacto en ese paso, la entidad cae sin Biomass. Mitigación: verificar `is_finished` antes de procesar en `HatchCaptureResolver`/`IncursionSession`.
- **Duplicado de contacto**: solo el primer procesamiento otorga Biomass; flag `processed` en `OrganicEntityState`. Mitigación: test de 1000 eventos simulados.
- **Biomass no finito/negativo**: rechazo, no se suma. Mitigación: validación en `BiomassRewardCalculator` + test.
- **Acoplamiento UI↔core**: UI no muta core directamente; solo vía `GameSession` señales. Mitigación: code review + GUT headless.