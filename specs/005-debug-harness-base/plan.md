# Implementation Plan: Debug Harness Base (SPEC-005)

**Branch**: `005-debug-harness-base` | **Date**: 2026-12-11 | **Spec**: [spec.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/005-debug-harness-base/spec.md)  
**Input**: Feature specification from `/specs/005-debug-harness-base/spec.md`

## Summary

Implementar el subsistema **Debug Harness Base (SPEC-005)** de forma incremental sobre la arquitectura existente de `IncrementalSteamGame` (`BigNumber`, `GameState`, `IncursionSession`, `AntimatterReserve`, `GameSession`, `SaveStore`, `SettingsStore`). El subsistema queda gobernado por `ENABLE_DEBUG_TOOLS` (`ProjectSettings` `debug/tools/enable_debug_tools = false` por defecto + inyección determinista para tests GUT), con aislamiento total en compilaciones comerciales, núcleo puro `RefCounted` en `src/core/debug/`, fachada delgada en `GameSession` (`src/services/game_session.gd`) con seguimiento de pantalla/pausa/modales, y panel superpuesto `DebugOverlay.tscn` (`src/ui/debug/`) transparente al ratón (`MOUSE_FILTER_IGNORE`) con captura directa de `F1`/`~` y `F2`–`F6` en `_input` sin ensuciar `project.godot`.

## Technical Context

**Language/Version**: Godot `4.4.1-stable` · GDScript 4.4+ (tipado estático estricto, 8 warnings elevados a `ERROR` en `project.godot`, colecciones `Array[T]` / `Dictionary[K, V]`)  
**Primary Dependencies**: GUT (Godot Unit Test en `addons/gut`), `gdlint` + `gdformat` (`gdtoolkit`)  
**Storage**: `user://saves/` (`SaveStore` JSON canónico + SHA-256 atómico, sin autoguardado por pulsación de debug) y `user://settings.cfg` (`SettingsStore`, intacto)  
**Testing**: GUT headless (`godot --headless`) + `tests/tools/verify_core_coverage.gd` (100% cobertura y pureza en `src/core/`)  
**Target Platform**: Desktop (Steam / Linux / Windows)  
**Project Type**: Juego incremental 2D en Godot 4.4+  
**Performance Goals**: 60 FPS estables con `DebugOverlay` visible en incursiones activas (< 16.7 ms/frame); cero overhead cuando `ENABLE_DEBUG_TOOLS = false`  
**Constraints**:
- Principio I: `src/core/debug/` hereda exclusivamente de `RefCounted` (cero `Node`, `SceneTree`, `InputEvent`, `Engine`, `Time`, Autoloads).
- Principio II: Cero warnings/errores de tipado estricto, cero `get_node("../...")`, `gdlint` + `gdformat --check` limpios.
- Principio III: `BigNumber` inmutable (no negativo, sin `NaN`/`INF`/`-INF`), TDD estricto y 100% de cobertura en `src/core/`.
- Principio VII: Emparejamiento obligatorio de `.uid` para cada `.gd`/`.tscn` nuevo; cambios mínimos y acotados en `project.godot` y `scenes/main/main.gd`.  
**Scale/Scope**: 4 clases puras en `src/core/debug/`, extensión mínima en `GameState` (`MAX_SCALE_LEVEL`), extensión de fachada en `GameSession` + contexto de modales en UI, 1 escena `DebugOverlay.tscn` + script en `src/ui/debug/`, y suites unitarias/integración en `tests/`.

## Constitution Check

*GATE: Evaluado antes de Phase 0 y re-evaluado tras Phase 1.*

- [x] **Pureza del núcleo (Principio I)**: Todo código bajo `src/core/debug/` (`DebugContext`, `DebugActionResult`, `DebugTelemetrySnapshot`, `DebugHarnessController`) hereda exclusivamente de `RefCounted`. El FPS se inyecta como `fps: float` desde la capa de presentación; la captura de teclado vive en `DebugOverlay._input` (`src/ui/debug/`).
- [x] **Tipado y desacoplamiento (Principio II)**: Tipado explícito en todas las declaraciones y colecciones (`Array[T]`, `Dictionary[K, V]`). Comunicación `GameSession` ↔ `DebugOverlay` mediante Signals tipadas (`debug_panel_toggled`, `debug_action_executed`) y comandos tipados, sin rutas relativas frágiles (`get_node("../...")`).
- [x] **Precisión y TDD (Principio III)**: Mutaciones de `Biomasa`, `Chatarra`, `Cromosomas Mutantes` y `AntimatterReserve` usan `BigNumber` inmutable (`from_non_negative`, `add`), preservando `irreversible_scrap_floor` en `F3`. Suite GUT en `tests/unit/debug/` diseñada con TDD estricto para alcanzar 100% de cobertura en `verify_core_coverage.gd`.
- [x] **Determinismo temporal (Principio IV)**: El subsistema no altera `SimulationEngine` ni `ClockProvider`; la recarga de Antimateria (`F5`) opera sobre `AntimatterReserve.max_seconds` dentro de `[0, max_seconds]`.
- [x] **Persistencia segura (Principio V)**: No se modifica `schema_version` (`1`) ni el formato JSON canónico. Las mutaciones de diagnóstico modifican solo el estado en memoria sin disparar `SaveStore` por pulsación y sin tocar `SettingsStore` (`user://settings.cfg`).
- [x] **Aislamiento de plataforma (Principio VI)**: Cero dependencias a Steamworks o `PlatformService`.
- [x] **Higiene Git + Godot (Principio VII)**: Implementación directa en rama `005-debug-harness-base`, commits atómicos Conventional Commits, `.uid` emparejados con cada `.gd`/`.tscn`, sin añadir acciones de entrada en `project.godot` `[input]`.

*Post-Design Re-check*: Sin violaciones ni excepciones requeridas. `Complexity Tracking` vacío.

## Project Structure

### Documentation (this feature)

```text
specs/005-debug-harness-base/
├── plan.md                                 # Este archivo
├── research.md                             # Decisiones técnicas y alternativas evaluadas
├── data-model.md                           # Entidades, invariantes y relaciones
├── contracts/
│   └── debug_harness_contract.md           # Contratos GameSession ↔ Core ↔ DebugOverlay y matriz de teclas
└── quickstart.md                           # Guía de validación TDD y comandos CI
```

### Source Code (repository root)

```text
project.godot                               # [debug] tools/enable_debug_tools=false

scenes/main/
└── main.gd                                 # Montaje condicional de DebugOverlay tras arranque si ENABLE_DEBUG_TOOLS=true

src/
├── core/
│   ├── simulation/
│   │   └── game_state.gd                   # Constante MAX_SCALE_LEVEL = 10 y acotado [MIN_SCALE_LEVEL, MAX_SCALE_LEVEL]
│   └── debug/                              # Núcleo 100% puro (RefCounted, cero Nodes/Autoloads)
│       ├── debug_context.gd                # ScreenState, reglas de habilitación F1/~ vs F2-F6
│       ├── debug_action_result.gd          # Resultado tipado (executed, action, next_state, confirmation_text, blocked_reason)
│       ├── debug_telemetry_snapshot.gd     # Instantánea tipada con formateo canónico BigNumber.format_display()
│       └── debug_harness_controller.gd     # Mutaciones deterministas F2-F6 e invariantes
├── services/
│   └── game_session.gd                     # Interruptor ENABLE_DEBUG_TOOLS, contexto (screen/pause/modal), comandos y señales debug
└── ui/
    ├── main_menu/
    │   └── main_menu.gd                    # Notificar set_modal_active(true/false) al abrir/cerrar OverwriteModal
    └── debug/                              # Capa de presentación aislada
        ├── DebugOverlay.tscn               # CanvasLayer superior (layer 120), inicio oculto, MOUSE_FILTER_IGNORE
        └── debug_overlay.gd                # Captura _input (F1/~, F2-F6), telemetría 60 FPS y confirmación visual discreta

tests/
├── unit/
│   ├── debug/                              # Tests puros 100% cobertura de src/core/debug/
│   │   ├── test_debug_context.gd
│   │   ├── test_debug_harness_controller.gd
│   │   └── test_debug_telemetry_snapshot.gd
│   └── services/
│       └── test_game_session_debug_contract.gd  # Contrato fachada, bloqueo contextual e inyección
└── integration/
    └── test_debug_harness_isolation_and_persistence.gd  # Aislamiento false, persistencia diferida e integridad settings.cfg
```

**Structure Decision**: Se mantiene la arquitectura por capas del repositorio (`src/core/`, `src/services/`, `src/ui/`, `scenes/`, `tests/`), añadiendo `src/core/debug/` y `src/ui/debug/` con sus respectivos archivos `.uid` emparejados.

## Architecture & Component Design

### 1. Interruptor de Compilación (`ENABLE_DEBUG_TOOLS`)
- `project.godot` declara `debug/tools/enable_debug_tools=false` bajo `[debug]`.
- `GameSession` lee `ProjectSettings.get_setting("debug/tools/enable_debug_tools", false)` en `_ready()` / `_ensure_dependencies()`, exponiendo `is_debug_tools_enabled() -> bool` y `configure_debug_tools_enabled(enabled: bool) -> void` para tests deterministas en GUT.
- En `scenes/main/main.gd` (`_ready()`, ejecutado después de `GameSession._ready()`, por lo que `user://settings.cfg` y `user://saves/` ya fueron cargados):
  - Si `GameSession.is_debug_tools_enabled()` es `true`, carga e instancia `res://src/ui/debug/DebugOverlay.tscn` como hijo de `Main` (o `%OverlayLayer`).
  - Si es `false`, no carga ni instancia `DebugOverlay.tscn`, garantizando cero nodos, cero `_input`/`_process` activos y cero impacto en rendimiento, vuelo (`WASD`/Flechas), rayo tractor o economía.

### 2. Núcleo Puro de Diagnóstico (`src/core/debug/`)
- Todas las clases heredan de `RefCounted` y no importan ni referencian `Node`, `SceneTree`, `InputEvent`, `Engine`, `Time` ni Autoloads.
- Detalle completo de campos, enums e invariantes en [data-model.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/005-debug-harness-base/data-model.md).
- `GameState` (`src/core/simulation/game_state.gd`) añade `const MAX_SCALE_LEVEL: int = 10` sin acoplar `framing_scale` hasta futuros specs de escala.

### 3. Fachada `GameSession` y Contexto de Modales (`src/services/game_session.gd`)
- Expone `get_current_screen()`, `is_incursion_paused()`, `set_modal_active(active: bool)` (respaldado por `_active_modal_count: int`) e `is_modal_active() -> bool`.
- `MainMenu` (`src/ui/main_menu/main_menu.gd`) reporta apertura/cierre de `_overwrite_modal` mediante `GameSession.set_modal_active(...)`; cualquier futuro modal de confirmación en `Mothership` u otras escenas reutiliza el mismo contrato.
- `GameSession` delega `toggle_debug_panel()`, `execute_debug_action(...)` y `get_debug_telemetry_snapshot(fps)` al núcleo puro en `src/core/debug/`, manteniendo las mutaciones estrictamente en memoria (cero llamadas a `SaveStore` o `SettingsStore`). El guardado atómico continúa ocurriendo únicamente en `complete_incursion`, `purchase_upgrade` y `perform_prestige`.

### 4. Capa de Presentación (`src/ui/debug/`)
- `DebugOverlay.tscn` usa `CanvasLayer` en capa superior (`layer = 120`), `process_mode = Node.PROCESS_MODE_ALWAYS`, y un `Control` raíz oculto por defecto (`visible = false` en el contenedor visual del panel).
- **Transparencia al ratón**: `mouse_filter = Control.MOUSE_FILTER_IGNORE` en el `Control` raíz y en todos los nodos de panel y etiquetas hijos.
- **Entrada y confirmación**: `_input(event: InputEvent)` captura únicamente `KEY_F1`, `KEY_QUOTELEFT` (`~`) y `KEY_F2`–`KEY_F6`; muestra confirmación visual discreta dentro del panel al recibir `GameSession.debug_action_executed` sin reproducir audio; actualiza telemetría cuadro a cuadro en `_process` solo cuando el panel está visible.
- Contrato detallado de señales y matriz de precondiciones en [debug_harness_contract.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/005-debug-harness-base/contracts/debug_harness_contract.md).

## Complexity Tracking

> Sin violaciones de la Constitución; no se requieren excepciones.
