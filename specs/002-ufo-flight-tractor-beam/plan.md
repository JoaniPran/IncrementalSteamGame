# Implementation Plan: Desplazamiento del OVNI y Proyección del Rayo Tractor

**Branch**: `[002-ufo-flight-tractor-beam]` | **Date**: 2026-12-08 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/002-ufo-flight-tractor-beam/spec.md`

**Note**: Planificación técnica generada por `/speckit-plan` en estricto alineamiento con `.specify/memory/constitution.md` (`v1.1.0`) y la iteración fundacional `001-session-save-persistence`.

## Summary

Extender la arquitectura de **bio-harvest** para soportar el control de vuelo 2D del OVNI (`US 2.1.1`) y la proyección/detección del rayo tractor (`US 2.2.1`) manteniendo el 100% de la lógica matemática, cinemática y geométrica dentro del dominio puro `RefCounted` (`res://src/core/simulation/`). Se introducen `SafeAirspaceBounds`, `UfoFlightState` y `TractorBeamState` integrados en `IncursionSession`, conectándose mediante comandos y signals tipadas de la fachada `GameSession` (`res://src/services/game_session.gd`) hacia la escena `IncursionZone1.tscn` (`res://src/ui/incursion/incursion_zone_1.gd`), con proyección de haz rotado (hitbox de columna rectangular uniforme recortada limpiamente en el suelo), haz **visual trapezoidal (cono truncado)** renderizado detrás del casco, anillo de contacto centrado en el eje inclinado y bucle sonoro en el bus `SFX`.

## Technical Context

**Language/Version**: GDScript `4.x` con tipado estático estricto obligatorio sobre **Godot Engine `4.4.1-stable`** (warnings de tipado elevados a `ERROR` en `project.godot`, colecciones tipadas `Array[T]` y `Dictionary[K, V]`).

**Primary Dependencies**: Binario oficial **Godot `4.4.1-stable`**, **GUT (Godot Unit Test)** (`res://addons/gut/`) para pruebas unitarias headless, y `gdtoolkit` (`gdlint` + `gdformat --check`).

**Storage**: N/A para esta iteración (el estado de vuelo y rayo tractor es efímero por incursión y se descarta si se cierra la aplicación antes de liquidar, conforme a `001-session-save-persistence`).

**Testing**: **TDD estricto (Red → Green → Refactor)** ejecutado con **GUT** en modo `godot --headless`, exigiendo **100% de cobertura en `res://src/core/`** (verificada mediante `tests/tools/verify_core_coverage.gd`) y pruebas de contrato en `tests/unit/services/`.

**Target Platform**: Desktop PC (**Steam**: Windows y Linux / SteamOS, plano 2D lateral sobre renderizador `Forward+`, viewport base `1920x1080`).

**Project Type**: Desktop 2D Incremental / Active-Incursion Game (`desktop-game`).

**Performance Goals**: `60–144 FPS` estables con comportamiento cinemático equivalente (`< 2%` de desviación entre `30 FPS` y `144 FPS`), despliegue visual del rayo en `< 0.1 s` y retracción/silencio en `< 0.08 s`.

**Constraints**: Cero `extends Node`, `SceneTree`, `Input`, `Time` directo o Autoloads en `res://src/core/`; cero `get_node("../...")` en UI; acotamiento obligatorio de `delta` (`SimulationEngine.MAX_FRAME_DELTA = 0.25`); commit obligatorio de cada `.uid` junto a su `.gd`/`.tscn`.

**Scale/Scope**: Iteración `002` (`6 SP`: US `2.1.1` + `2.2.1`), extendiendo `IncursionSession`, `GameSession` e `IncursionZone1` y dejando contratos parametrizados para futuras US (`2.1.2`, `3.1.1`, `3.2.2`, `3.2.4`, `5.3.1`, `6.1.1`, `6.1.2`).

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principio Constitucional | Evaluación Pre-Fase 0 | Reevaluación Post-Fase 1 | Evidencia en Artefactos de Diseño |
| ------------------------ | --------------------- | ------------------------ | --------------------------------- |
| **I. Separación Estricta: Lógica Pura vs. Escenas** | PASS | PASS | `SafeAirspaceBounds`, `UfoFlightState`, `TractorBeamState` y la extensión de `IncursionSession` en `src/core/simulation/` heredan solo de `RefCounted`, sin `Node`, `Input` ni `SceneTree`. Toda entrada/salida pasa por `GameSession` ([incursion-flight-beam-facade.md](./contracts/incursion-flight-beam-facade.md)). |
| **II. Estándares Estrictos de GDScript 4.4+** | PASS | PASS | Tipado estático completo (`Vector2`, `float`, `bool`, `Array[StringName]`, enums tipados), `%UniqueName` + `@onready` tipado en `IncursionZone1.tscn`/`incursion_zone_1.gd`, Signals tipadas y verificación `gdlint` + `gdformat --check`. |
| **III. Precisión Matemática, Números Grandes y TDD** | PASS | PASS | Validación estricta contra `NaN`/`INF` en entradas cinemáticas y geométricas; TDD obligatorio en GUT con cobertura del 100% en `src/core/` verificada por `verify_core_coverage.gd` ([quickstart.md](./quickstart.md)). |
| **IV. Determinismo Temporal y Progreso Offline** | PASS | PASS | Interpolación exponencial `1.0 - exp(-k * dt_clamped)` y cinemática por teclado sobre `delta` acotado por `SimulationEngine.MAX_FRAME_DELTA`, garantizando convergencia equivalente entre `30 FPS` y `144 FPS` ([research.md](./research.md)). |
| **V. Persistencia Local, Integridad y Steam Cloud** | PASS | PASS | El estado espacial de vuelo y rayo es efímero de sesión de incursión; no altera `GameState` ni `schema_version` de guardado persistido. |
| **VI. Desacoplamiento del SDK (`PlatformService`)** | PASS | PASS | Sin acoplamiento a Steamworks; ejecución 100% headless en CI. |
| **VII. Flujo en Pareja (Git + Godot 4.4+) y CI/CD** | PASS | PASS | Trabajo directo sobre la rama `002-ufo-flight-tractor-beam` con commits atómicos Conventional Commits y emparejamiento estricto de archivos `.uid` por cada `.gd`/`.tscn` nuevo o modificado. Si se añaden acciones de entrada en `project.godot`, aislar ese cambio en commit/PR limpio. |

**Resultado del Gate Constitucional**: **APROBADO (7/7 Principios en PASS, 0 violaciones)**.

## Project Structure

### Documentation (this feature)

```text
specs/002-ufo-flight-tractor-beam/
├── plan.md                                      # Este documento
├── research.md                                  # Fase 0: decisiones matemáticas y geométricas
├── data-model.md                                # Fase 1: SafeAirspaceBounds, UfoFlightState, TractorBeamState
├── quickstart.md                                # Fase 1: comandos headless GUT, coverage y validación manual
├── contracts/
│   └── incursion-flight-beam-facade.md          # Fase 1: comandos, signals y contratos futuros en GameSession
└── tasks.md                                     # Fase 2 (/speckit-tasks - NO creado por /speckit-plan)
```

### Source Code (repository root)

```text
res://
├── src/
│   ├── core/
│   │   └── simulation/
│   │       ├── safe_airspace_bounds.gd          # (+ .uid) Extendido: horizontal_bounded (vuelo X ilimitado, FR-015)
│   │       ├── ufo_flight_state.gd              # (+ .uid) Nuevo: vuelo exponencial, teclado y zoom
│   │       ├── tractor_beam_state.gd            # (+ .uid) Nuevo: columna OBB rotada, recorte suelo y fases
│   │       ├── camera_horizontal_follow.gd      # (+ .uid) Extendido (Fix S1): deadzone tercio central + world_bounded
│   │       ├── horizontal_tiler.gd              # (+ .uid) Nuevo (Fix S1): tiling horizontal infinito de capas (FR-015)
│   │       └── incursion_session.gd             # Extendido: integra vuelo, rayo, pausa, contratos y preserva horizontal_bounded
│   ├── services/
│   │   └── game_session.gd                      # Extendido: comandos tipados y signals de vuelo/rayo
│   └── ui/
│       └── incursion/
│           ├── IncursionZone1.tscn              # Extendido: %BeamGroundRing, %TractorBeamSfx y capas tileables
│           └── incursion_zone_1.gd              # Extendido: lectura de entrada, proyección zoom, sync visual/SFX y tiling infinito
└── tests/
    └── unit/
        ├── simulation/
        │   ├── test_safe_airspace_bounds.gd     # (+ .uid) Extendido: franja aérea + horizontal_bounded
        │   ├── test_ufo_flight_state.gd         # (+ .uid) Nuevo: tests GUT 30 vs 144 FPS, zona muerta, teclado/mouse
        │   ├── test_tractor_beam_state.gd       # (+ .uid) Nuevo: tests GUT fases, OBB rotada, suelo y fresh-press
        │   ├── test_camera_horizontal_follow.gd # (+ .uid) Extendido (Fix S1): deadzone tercio central + world_bounded
        │   ├── test_horizontal_tiler.gd         # (+ .uid) Nuevo (Fix S1): tiling infinito, wrap y cobertura sin huecos
        │   └── test_incursion_session.gd        # Extendido: integración pura de step_frame y pausa
        └── services/
            └── test_game_session_contract.gd    # Extendido: contratos de comandos, signals y bloqueos
```

## Architecture & Testing Strategy

- **Flujo conceptual**: `IncursionZone1` (captura de cursor/teclado/clic y proyección pantalla→mundo) → `GameSession.step_incursion_controls(...)` → `IncursionSession.step_frame(...)` → `UfoFlightState` + `TractorBeamState` → Signals tipadas + lectura de estado → Actualización visual de `%UfoNode`, `%TractorBeam`, `%BeamGroundRing` y `%TractorBeamSfx`.
- **Estrategia TDD**: Cada módulo puro nuevo (`SafeAirspaceBounds`, `UfoFlightState`, `TractorBeamState`) y extensión de `IncursionSession` se implementa primero con pruebas GUT fallando (Red), luego lógica mínima (Green) y refactor limpio, verificando al final `100%` de cobertura en `src/core/` con `verify_core_coverage.gd`, `gdlint` y `gdformat --check`.

## Scope Control

- **Incluido**: Vuelo 2D del OVNI (`2.1.1`), proyección y área de detección activa del rayo tractor (`2.2.1`), bucle SFX, anillo de contacto en suelo y contratos parametrizados hacia historias futuras.
- **Incluido (Fix #2, 2026-12-13)**: hitbox ampliada (`effective_width` `120 → 180` + captura por cuerpo), tilt del casco derivado del desplazamiento horizontal, acople suave del rayo al tilt (`×0.5`, tope `±0.18 rad`), frenado `×0.40` durante abducción activa y gradiente radial de fuerza de succión (cuadrático, piso `0.25`), con la sombra siempre anclada al eje vertical y el anillo de contacto centrado en el eje inclinado.
- **Incluido (Fix #3 + US 5.1.2)**: geometría de **tubo vertical en Nivel 1 (`top_width = effective_width = 88.0` px) → cono exponencial en Niveles 2–5** con base frontal curva, shaders `blend_add` (`tractor_beam_light.gdshader` / `beam_ground_ring_light.gdshader`), `beam_anim_time` congelado en Pausa, atenuación lateral `cone_edge_fade_end_t` en Niveles 3–5 y contención física 1:1 en `beam_volume_distance_sq()` (X interpolado por altura `t` + Z `effective_depth` + `y >= hatch_world_origin.y`).
- **Incluido (Fix #4, 2026-12-13)**: eliminación total del tintado de presas y traslado del feedback de color al **propio haz/anillo** — `TractorBeamState.suction_color(efficiency)` (gradiente continuo de 3 puntos sobre eficiencia radial `naranja → amarillo → verde`, rojo `OVERLOAD_COLOR` en sobrecarga, color base suave en reposo) gobernado por los campos `has_active_prey`/`active_radial_efficiency` actualizados por `AbductionLoopController`; las presas permanecen siempre en `Color.WHITE`.
- **Excluido**: Física completa de elevación/abducción y recolección de botín (`3.1.1`/`3.2.2`), animación completa de inclinación (`2.1.2`), evolución de escala (`3.2.4`), UI de disparo automático (`5.3.1`), mejoras comprables del rayo (`6.1.1`/`6.1.2`) y pantalla de remapeo de teclas.
