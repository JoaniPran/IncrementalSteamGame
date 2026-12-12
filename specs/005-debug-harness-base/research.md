# Research: Debug Harness Base (SPEC-005)

**Feature Branch**: `005-debug-harness-base`  
**Date**: 2026-12-11  
**Spec**: [spec.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/005-debug-harness-base/spec.md)

## Research Decisions

### 1. Interruptor de compilación / configuración `ENABLE_DEBUG_TOOLS`
- **Decision**: Definir `debug/tools/enable_debug_tools` en `ProjectSettings` (`project.godot`, sección `[debug]`) con valor por defecto `false`, leído por `GameSession` durante la inicialización y complementado con un método de inyección determinista (`configure_debug_tools_enabled(enabled: bool)`) para pruebas unitarias y de integración en GUT.
- **Rationale**:
  - Mantiene `ENABLE_DEBUG_TOOLS = false` por defecto en compilaciones comerciales sin depender de compilaciones custom del motor (Principio VI).
  - Permite que `Main` (`scenes/main/main.gd`) evalúe `GameSession.is_debug_tools_enabled()` tras `_ready()` de `GameSession` (donde ya se cargaron `user://settings.cfg` y `user://saves/`) y cargue `res://src/ui/debug/DebugOverlay.tscn` mediante `ResourceLoader.load(...)` únicamente cuando el flag es `true`.
  - Cuando el flag es `false`, no se instancia la escena, no se registra ningún `_input` ni `_process` de depuración y el costo en CPU/memoria es estrictamente cero.
- **Alternatives considered**:
  - *Feature tag de exportación exclusivo (`OS.has_feature("debug_tools")`)*: Más rígido para alternar en tests headless GUT sin re-exportar o pasar flags custom al binario de Godot.
  - *Variable en `user://settings.cfg`*: Descartada explícitamente por `spec.md` (Out of Scope: prohibido habilitar herramientas de depuración en runtime en builds comerciales y prohibido tocar `user://settings.cfg`).

### 2. Separación estricta de dominio puro (`src/core/debug/`) y cobertura 100%
- **Decision**: Alojar toda la lógica de evaluación de contexto (`DebugContext`), reglas de mutación e invariantes (`DebugHarnessController`), resultados (`DebugActionResult`) e instantánea de telemetría (`DebugTelemetrySnapshot`) en `res://src/core/debug/` heredando exclusivamente de `RefCounted`.
- **Rationale**:
  - Cumple el Principio I de `constitution.md` (`v1.1.0`) y supera la auditoría automática de `tests/tools/verify_core_coverage.gd` (cero `Node`/`SceneTree`/`Engine.get_main_loop()`, 100% de métodos públicos ejercitados desde `tests/unit/`).
  - Los datos externos del motor (como `Engine.get_frames_per_second()`) se inyectan como parámetros primitivos (`fps: float`) desde la capa de presentación/fachada hacia `DebugTelemetrySnapshot.from_session_state(...)`.
- **Alternatives considered**:
  - *Colocar la lógica de atajos y validaciones directamente en `GameSession` o `DebugOverlay`*: Violaría el Principio I y dificultaría las pruebas unitarias puras sin instanciar nodos.

### 3. Captura de teclado sin contaminar `project.godot` y transparencia al ratón
- **Decision**: Capturar `KEY_F1`, `KEY_QUOTELEFT` (`~`) y `KEY_F2`–`KEY_F6` dentro de `DebugOverlay._input(event: InputEvent)` (cuando `event is InputEventKey` con `pressed == true` y `echo == false`), y configurar `mouse_filter = Control.MOUSE_FILTER_IGNORE` en el nodo raíz `Control` del panel y todos sus controles hijos.
- **Rationale**:
  - Evita añadir acciones de entrada permanentes en `project.godot` (`[input]`), minimizando conflictos de merge (Principio VII) y asegurando cero receptores activos cuando `ENABLE_DEBUG_TOOLS = false` (porque `DebugOverlay` ni siquiera se instancia).
  - `MOUSE_FILTER_IGNORE` en toda la jerarquía UI garantiza que los clics atraviesen el panel sin bloquear botones ni modales subyacentes (`MainMenu`, `Mothership`, `IncursionHud`).
  - Configurar `process_mode = Node.PROCESS_MODE_ALWAYS` en `DebugOverlay` permite alternar el panel (`F1`/`~`) y leer telemetría incluso durante una Pausa formal sin alterar `get_tree().paused` ni reanudar `IncursionSession`.
- **Alternatives considered**:
  - *Acciones `InputMap` en `project.godot`*: Contaminaría el proyecto comercial con acciones de QA y requeriría editar `project.godot` `[input]`.
  - *`_unhandled_input` en lugar de `_input`*: Podría ser consumido por botones con foco en menús o modales, impidiendo alternar `F1`/`~` cuando hay UI activa. Con `_input` y verificando `KEY_F1` / `KEY_QUOTELEFT` / `KEY_F2`–`KEY_F6` (sin consumir otras teclas como `WASD`, Flechas o `Space`), se garantiza respuesta inmediata en todas las pantallas sin interferir con el vuelo ni el rayo tractor.

### 4. Contexto de modales activos en `GameSession`
- **Decision**: Exponer en `GameSession` un contador de modales activos (`_active_modal_count: int = 0`) con métodos `set_modal_active(active: bool)` (o `push_modal()`/`pop_modal()`) e `is_modal_active() -> bool`, además de `get_current_screen() -> Screen` e `is_incursion_paused() -> bool`.
- **Rationale**:
  - Un contador entero (`maxi(_active_modal_count + (1 if active else -1), 0)`) o par `push_modal()`/`pop_modal()` evita que el cierre de un modal secundario sobrescriba el estado de otro modal aún abierto, y desacopla las escenas (`MainMenu` con `_overwrite_modal`, futuros modales de Prestigio en `Mothership`, pausa en `IncursionZone1`) de `DebugHarnessController`.
- **Alternatives considered**:
  - *Booleano simple sin contador*: Frágil si dos controles superponen modales o notificaciones modales.
  - *Inspeccionar nodos del `SceneTree` buscando modales visibles*: Acoplaría `GameSession` a la estructura interna de cada escena, violando el Principio II.

### 5. Límite de escala (`GameState.MAX_SCALE_LEVEL`) e invariantes económicas
- **Decision**: Añadir `const MAX_SCALE_LEVEL: int = 10` en `GameState` (`src/core/simulation/game_state.gd`) y actualizar `GameState.sanitize_invariants()` / `duplicate_state()` para acotar `scale_level` en `[MIN_SCALE_LEVEL, MAX_SCALE_LEVEL]` sin acoplar `framing_scale` en esta iteración.
- **Rationale**:
  - `GameState` ya define `MIN_SCALE_LEVEL = 1`; añadir `MAX_SCALE_LEVEL = 10` provee un tope explícito, configurable y verificable por `F6` sin alterar el `schema_version` del guardado ni acoplar prematuramente las curvas de cámara/encuadre de futuros specs.
  - `F3` (`Chatarra +1.000`) muta únicamente `next.scrap`, preservando `next.irreversible_scrap_floor` intacto conforme a la clarificación de `spec.md`.
  - Ninguna mutación de diagnóstico invoca `SaveStore` ni `SettingsStore`; la persistencia atómica ocurre exclusivamente en los hitos normales existentes (`complete_incursion`, `purchase_upgrade`, `perform_prestige`).
- **Alternatives considered**:
  - *Hardcodear `10` dentro de `DebugHarnessController`*: Rompería la fuente única de verdad del dominio en `GameState`.
