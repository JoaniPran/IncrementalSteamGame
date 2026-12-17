# Implementation Plan: Cámara Dinámica 2.5D y Reescalado Proporcional del OVNI, Rayo Tractor y Entorno

**Branch**: `008-dynamic-camera-ufo-scaling` | **Date**: 2026-12-16 | **Spec**: [`specs/008-dynamic-camera-ufo-scaling/spec.md`](spec.md)  
**Input**: Especificación de `008-dynamic-camera-ufo-scaling` (incluyendo clarificaciones de la sesión `2026-12-16`) y arquitectura actual de `src/` y `tests/`.

---

## Summary

Implementar la cámara dinámica 2.5D y el reescalado proporcional sincronizado del OVNI, el rayo tractor, los límites del espacio aéreo y las capas paralaje durante la progresión de escala (`Escala 1` a `Escala 4`) sin interrumpir la incursión activa:

1. **Núcleo puro (`src/core/simulation/`)**: Actualizar `ScaleProgressionConfig` con `drone_scale_mult` y validación monotónica; actualizar `ScaleEvolutionTransition` a una duración por defecto de `1.0 s` (configurable en `[0.8, 1.2] s`) con **reanclaje suave desde el estado interpolado actual** y congelamiento exacto en Pausa; introducir `CameraFramingPolicy` para calcular en dominio puro `zoom = 1.0 / framing_scale`, seguimiento horizontal y anclaje vertical al plano del terreno/horizonte inferior; corregir y extender `SafeAirspaceBounds.from_viewport(...)`, `UfoFlightState` (velocidad proporcional e independencia de FPS), `TractorBeamState` (compuerta escalada, alcance vertical a `ground_y` y composición multiplicativa `ancho_base × beam_width_mult × upgrade_width_mult`) e `IncursionSession` (inicio directo en escala persistida, regla de no mezcla de catálogos, tope `Escala 4` y reset en Nueva Partida/Prestigio).
2. **Fachada y Persistencia (`src/services/`, `src/core/persistence/`)**: Emitir señales tipadas de inicio y reanclaje desde `GameSession`, exponer el contrato multiplicativo de solo lectura (`drone_scale_mult`, `beam_width_mult`, `suction_capacity_mult`) sin alterar mejoras ni `user://settings.cfg`, y preservar guardado atómico (`user://saves/`, `schema_version` + `checksum_sha256`).
3. **Capa de Presentación (`src/ui/incursion/incursion_zone_1.gd` y Nave Nodriza)**: Consumir reactivamente `CameraFramingPolicy`, `HorizontalTiler`, proyección ratón-mundo, destello energético y SFX ascendente (con reinicio limpio en reanclajes y congelamiento exacto en Pausa), manteniendo las entidades del terreno con su tamaño intrínseco en coordenadas del mundo.

---

## Technical Context

**Language/Version**: Godot `4.4.1-stable` · GDScript 4.4+ con tipado estático estricto  
**Primary Dependencies**: GUT (Godot Unit Test) en `addons/gut/`, `gdlint` / `gdformat` (`gdtoolkit`)  
**Storage**: Guardado atómico JSON canónico + `checksum_sha256` en `user://saves/` (`SaveStore`); preferencias locales aisladas en `user://settings.cfg` (`SettingsStore`)  
**Testing**: GUT headless (`godot --headless -s addons/gut/gut_cmdln.gd`) + verificación de cobertura 100% sobre `src/core/` (`tests/tools/verify_core_coverage.gd`)  
**Target Platform**: Desktop (Linux / Windows vía Steam con `PlatformService` / `MockPlatformBackend`)  
**Project Type**: Juego incremental 2.5D en Godot (`RefCounted` core + `GameSession` Autoload + escenas `.tscn`)  
**Performance Goals**: `30 FPS` a `144 FPS` con desviación temporal `< 2%` en interpolación y física de vuelo; cero asignaciones bloqueantes por frame  
**Constraints**: Cero `Variant` implícito, cero `get_node("../...")`, colecciones tipadas `Array[T]` / `Dictionary[K, V]`, cero dependencias de `Node`/`SceneTree` en `src/core/`, `.uid` emparejados en todo archivo nuevo  
**Scale/Scope**: 4 niveles de escala (`Escala 1` a `Escala 4`), 2 zonas jugables actuales (`Zona 1` y `Zona 2`) con soporte de configuración y límites para `Escala 3` y `4`

---

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principio Constitucional | Evaluación Pre-Diseño | Evaluación Post-Diseño | Evidencia / Mecanismo |
|---|---|---|---|
| **I. Pureza del núcleo (`src/core/`)** | PASA | PASA | Toda la lógica matemática (`ScaleProgressionConfig`, `ScaleEvolutionTransition`, `CameraFramingPolicy`, `SafeAirspaceBounds`, `UfoFlightState`, `TractorBeamState`, `IncursionSession`) hereda de `RefCounted` sin `Node`, `SceneTree`, `Time` ni Autoloads. |
| **II. Estándares GDScript 4.4+** | PASA | PASA | Tipado estático total (`Array[T]`, `Dictionary[K, V]`), señales tipadas en `GameSession`, cero `get_node("../...")`, `gdlint` y `gdformat --check` limpios, `.uid` emparejados para `camera_framing_policy.gd` y nuevos tests. |
| **III. Precisión `BigNumber` y TDD 100%** | PASA | PASA | `BigNumber` inmutable para evaluación de Chatarra efectiva y piso irreversible; saneamiento explícito de `NaN`/`INF`/negativos; TDD estricto en `tests/unit/simulation/` antes de integrar en `GameSession` o escena. |
| **IV. Determinismo Temporal** | PASA | PASA | `delta` acotado con `SimulationEngine.MAX_FRAME_DELTA`, integración exponencial y progresión de transición independiente de FPS (`30` vs `144 FPS`, desviación `< 2%`), congelamiento exacto en Pausa. |
| **V. Persistencia Segura** | PASA | PASA | `GameState` preserva `scale_level` (`1..4`) e `irreversible_scrap_floor` en `SaveStore` (`user://saves/`, JSON canónico + SHA-256 + `.tmp`/`.bak`), sin tocar `user://settings.cfg`. |
| **VI. Aislamiento de Plataforma** | PASA | PASA | Cero acoplamiento a Steamworks; toda la suite corre headless bajo `MockPlatformBackend`. |
| **VII. Higiene Git + Godot** | PASA | PASA | Trabajo directo sobre rama `008-dynamic-camera-ufo-scaling`, commits atómicos Conventional Commits, `.uid` emparejados, sin conflictos en `project.godot`/`Main.tscn`. |

---

## Project Structure

### Documentation (this feature)

```text
specs/008-dynamic-camera-ufo-scaling/
├── plan.md              # Este archivo
├── research.md          # Phase 0: decisiones de transición, anclaje 2.5D, límites y contratos
├── data-model.md        # Phase 1: modelos de datos, máquinas de estado e invariantes
├── quickstart.md        # Phase 1: comandos headless y guía de validación end-to-end
├── contracts/
│   ├── core_simulation_contracts.md
│   └── facade_and_presentation_contracts.md
└── tasks.md             # Phase 2 (/speckit-tasks, fuera del alcance de /speckit-plan)
```

### Source Code (repository root)

```text
src/
├── core/
│   ├── math/
│   │   └── big_number.gd                         # Existente (sin cambios; evaluación inmutable)
│   ├── persistence/
│   │   ├── save_store.gd                         # Existente (guardado atómico user://saves/)
│   │   └── settings_store.gd                     # Existente (aislado en user://settings.cfg)
│   └── simulation/
│       ├── scale_progression_config.gd           # Modificar: añadir drone_scale_mult y is_valid()
│       ├── scale_evolution_transition.gd         # Modificar: 1.0s [0.8, 1.2], reanclaje suave, ScaleFactors
│       ├── camera_framing_policy.gd              # Nuevo (+ .uid): zoom 1/framing, anclaje vertical ground_y, clamping 2.5D
│       ├── camera_horizontal_follow.gd           # Existente (reutilizado/compuesto por CameraFramingPolicy)
│       ├── horizontal_tiler.gd                   # Existente (consumido con half_view escalado)
│       ├── safe_airspace_bounds.gd               # Modificar: visible_size = viewport * framing_scale, techo y despeje escalados
│       ├── ufo_flight_state.gd                   # Modificar: velocidad proporcional a framing_scale, FPS-independent
│       ├── tractor_beam_state.gd                 # Modificar: hatch escalado, alcance a ground_y, ancho multiplicativo
│       ├── incursion_session.gd                  # Modificar: inicio directo en escala persistida, reanclaje, tope 4, reset
│       └── game_state.gd                         # Modificar/Verificar: cota 1..4 en progresión y reset limpio
├── services/
│   └── game_session.gd                           # Modificar: señal scale_evolution_reanchored, getters contrato multiplicativo
└── ui/
    ├── incursion/
    │   └── incursion_zone_1.gd                   # Modificar: consumo reactivo de CameraFramingPolicy, tiler, destello/SFX, Pausa
    └── mothership/
        └── mothership.gd                         # Modificar/Verificar: inicio directo en escala activa sin animación

tests/
├── unit/
│   ├── simulation/
│   │   ├── test_scale_progression_config.gd      # Ampliar: drone_scale_mult, monotonicidad, saneamiento
│   │   ├── test_scale_evolution_transition.gd    # Ampliar: 1.0s, [0.8, 1.2], reanclaje, Pausa, 30 vs 144 FPS, delta spikes
│   │   ├── test_camera_framing_policy.gd         # Nuevo (+ .uid): zoom, anclaje ground_y, clamping 2.5D, screen_to_world
│   │   ├── test_safe_airspace_bounds.gd          # Ampliar: techo y altura mínima proporcionales a framing/ufo_visual_scale
│   │   ├── test_ufo_flight_state.gd              # Ampliar: velocidad proporcional y 30 vs 144 FPS durante transición
│   │   ├── test_tractor_beam_state.gd            # Ampliar: compuerta escalada, contacto ground_y, ancho multiplicativo
│   │   ├── test_incursion_session.gd             # Ampliar: arranque Escala 2+, no mezcla catálogos, tope 4, reset
│   │   └── test_game_state.gd                    # Ampliar: monotonicidad tras gasto/daño/aborto, reset Nueva Partida/Prestigio
│   └── services/
│       └── test_game_session_contract.gd         # Ampliar: señales start/reanchor/progress/complete y getters de contrato
└── integration/
    ├── test_scrap_scale_progression_cycle.gd     # Ampliar: flujo completo 1→4, rejugar Zona 1, Pausa, persistencia atómica
    └── test_prestige_reset_cycle.gd              # Verificar: restauración instantánea a Escala 1 / 1x
```

**Structure Decision**: Se mantiene la arquitectura de referencia definida en `.specify/memory/constitution.md`, concentrando toda la matemática de encuadre, interpolación, límites aéreos, física de vuelo y geometría del rayo tractor en `src/core/simulation/` (`RefCounted`) y delegando en `GameSession` el puente reactivo hacia `incursion_zone_1.gd` y `mothership.gd`.

---

## Testing Strategy (TDD & 100% Core Coverage)

1. **Red → Green → Refactor en `src/core/simulation/`**:
   - Escribir/actualizar primero los tests unitarios GUT en `tests/unit/simulation/` antes de modificar o crear cada clase de dominio.
   - Cubrir explícitamente:
     - `ScaleProgressionConfig`: positividad finita, crecimiento monotónico `1..4`, `drone_scale_mult`, rechazo/saneamiento de `NaN`/`INF`/negativos.
     - `ScaleEvolutionTransition`: duración por defecto `1.0 s`, clamping `[0.8, 1.2] s`, saltos múltiples en una captura, **reanclaje suave mid-transition** (continuidad exacta de `current_factors` sin saltos), congelamiento exacto en Pausa, acotamiento de picos de `delta` (`MAX_FRAME_DELTA`) y equivalencia `30 FPS` vs `144 FPS` (`< 2%` de desviación).
     - `CameraFramingPolicy`: `zoom = 1.0 / framing_scale`, invariancia de la posición en pantalla de `ground_y` (anclaje inferior), expansión hacia arriba y los lados, clamping estricto a bordes del escenario 2.5D y `screen_to_world(...)`.
     - `SafeAirspaceBounds`: expansión de `visible_size = viewport * framing_scale`, techo aéreo proporcional y altura mínima sobre el suelo escalada con `ufo_visual_scale`.
     - `UfoFlightState` y `TractorBeamState`: velocidad proporcional, anclaje exacto en compuerta inferior escalada, contacto limpio con `ground_y` en todo ángulo/altitud y composición multiplicativa `ancho_base × beam_width_mult × upgrade_width_mult` sin mutar niveles persistidos.
     - `IncursionSession` y `GameState`: arranque directo en `Escala 2+` sin animación, no mezcla de catálogos a mitad de ronda + reclasificación de amenazas, monotonicidad ante daño/gasto/aborto, tope limpio en `Escala 4`, persistencia atómica sin alterar `user://settings.cfg`, y restauración instantánea a `Escala 1` / `1x` en Nueva Partida o Cosecha Total.
2. **Validación de Contratos y Cobertura**:
   - Ejecutar `tests/unit/setup/test_verify_core_coverage.gd` para garantizar cobertura del `100%` en `src/core/`.
   - Ejecutar `gdlint src/ tests/` y `gdformat --check src/ tests/` en cada hito.

---

## Complexity Tracking

> No se detectaron violaciones a la Constitución del Proyecto (`1.1.0`). No se requieren excepciones.
