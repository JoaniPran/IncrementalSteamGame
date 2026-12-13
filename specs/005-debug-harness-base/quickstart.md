# Quickstart & Validation Guide: Debug Harness Base (SPEC-005)

**Feature Branch**: `005-debug-harness-base`  
**Date**: 2026-12-11

## Prerequisites

- **Godot**: `4.4.1-stable` accesible en `PATH` (`godot --headless`).
- **Calidad estática**: `gdlint` y `gdformat` (`gdtoolkit`) instalados.
- **Suite de tests**: `addons/gut` y `tests/tools/verify_core_coverage.gd` presentes en el repositorio.

## Validation Strategy (TDD First)

1. **Pruebas unitarias de dominio puro (`tests/unit/debug/`)**:
   - Verificar `DebugContext`: matriz completa de bloqueo para `MAIN_MENU`, `PAUSED`, `MODAL_OPEN`, panel oculto, y `F5` fuera de incursión; verificar que `F1`/`~` siempre se permite cuando `ENABLE_DEBUG_TOOLS = true`.
   - Verificar `DebugHarnessController`:
     - `F2` (`Biomasa +1.000`), `F3` (`Chatarra +1.000` preservando `irreversible_scrap_floor` intacto), `F4` (`Cromosomas Mutantes +10`).
     - Invariantes `BigNumber`: no negatividad, inmutabilidad y rechazo/ausencia de `NaN`/`INF`/`-INF`.
     - `F5`: recarga de `AntimatterReserve` al `100 %` de `max_seconds` dentro de `[0, max_seconds]` solo en incursión activa no finalizada.
     - `F6`: incremento de `scale_level` en `+1` acotado a `[GameState.MIN_SCALE_LEVEL, GameState.MAX_SCALE_LEVEL]` sin desbordamiento en el tope.
   - Verificar `DebugTelemetrySnapshot`: formateo canónico de saldos con `BigNumber.format_display()`, valores dentro y fuera de incursión, entidades activas, escala/encuadre, Antimateria y estado físico del OVNI.

2. **Pruebas de contrato e integración (`tests/unit/services/`, `tests/integration/`)**:
   - **Aislamiento comercial (`ENABLE_DEBUG_TOOLS = false`)**:
     - `GameSession.is_debug_tools_enabled()` retorna `false` por defecto.
     - `toggle_debug_panel()` y `execute_debug_action(...)` no alteran estado ni emiten señales.
     - Al instanciar `Main.tscn` en modo headless con `ENABLE_DEBUG_TOOLS = false`, no existe nodo `DebugOverlay` en el árbol.
   - **Persistencia diferida e integridad de `user://settings.cfg`**:
     - Ejecutar `F2`–`F6` en memoria no dispara `SaveStore` (`save_completed` no se emite, archivos en `user://saves/` no cambian).
     - Al completar un hito normal (`complete_incursion`, `purchase_upgrade` o `perform_prestige`), el estado mutado se persiste atómicamente en `user://saves/` con `checksum_sha256` válido.
     - `user://settings.cfg` permanece idéntico byte a byte tras todas las operaciones de depuración.

## Verification Commands

```bash
# 1. Ejecutar suite completa de GUT (unit + integration) en modo headless
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit

# 2. Verificar 100% de cobertura y pureza (Principio I) en src/core/
godot --headless -s tests/tools/verify_core_coverage.gd

# 3. Verificar linter y formato estricto GDScript
gdlint src/ tests/ scenes/
gdformat --check src/ tests/ scenes/
```

## Expected Outcomes

- **GUT**: 100 % de tests pasando (`exit code 0`), incluyendo los nuevos tests en `tests/unit/debug/`, `tests/unit/services/` y `tests/integration/`.
- **Coverage & Purity**: `[CoreCoverageVerifier] PASS: 100.0% coverage & purity in res://src/core` (`exit code 0`).
- **Static Checks**: `gdlint` y `gdformat --check` sin errores ni advertencias, y compilación headless de `Main.tscn` y `DebugOverlay.tscn` sin errores de tipado estricto.
- **UID Pairing**: Cada `.gd` y `.tscn` nuevo bajo `src/core/debug/`, `src/ui/debug/` y `tests/` cuenta con su `.uid` emparejado.
