# Implementation Plan: Ciclo Incursión y Nodriza MVP

**Branch**: `004-ciclo-incursion-nodriza` | **Date**: 2026-12-10 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/004-ciclo-incursion-nodriza/spec.md`

> **Nota**: Planificación técnica generada por `/speckit-plan` en cumplimiento estricto de `.specify/memory/constitution.md` (`v1.1.0`), derivando la arquitectura directamente de `spec.md` (ya clarificado), de la estructura real de `src/`/`tests/` y de los artefactos de `SPEC-001`/`SPEC-002`/`SPEC-003`. No repite las Historias de Usuario ya documentadas en `spec.md`.

## Summary

Cerrar el bucle de recolección (`US 4.1.1`, `4.1.2`) y habilitar las dos primeras mejoras comprables de la Nave Nodriza (`US 5.1.1` *Fuerza de Succión*, `US 5.4.1` *Metabolismo*) con 100% de lógica en `src/core/` desacoplada del `SceneTree`.

- **Temporizador de ronda**: se introduce `AntimatterReserve` (`src/core/simulation/`) como **única fuente de verdad** de la reserva de Antimateria (`BigNumber` inmutable con `BigNumber.zero() <= remaining <= max_seconds`, delta acotado por cuadro con `SimulationEngine.MAX_FRAME_DELTA`, suelo exacto `0`, congelamiento exacto en pausa), consolidando la duplicación actual entre `GameSession._antimatter_seconds` e `IncursionSession.antimatter_seconds`. El HUD pasa a mostrar una **barra** de combustible además del valor numérico.
- **Cierre de ronda**: `IncursionSession.finish()` pasa a recibir un motivo tipado `FinishReason.AGOTAMIENTO_ANTIMATERIA` (único disparador de esta iteración; la secuencia de retirada queda parametrizada/reutilizable para el futuro aborto por Integridad 0). El fin de ronda apaga el rayo tractor, libera bajo gravedad las presas en tránsito, marca invulnerabilidad (`is_invulnerable`) y dispara una secuencia de retirada determinista (`retreat_progress`) que `GameSession` liquida en el banco global y persiste atómicamente en `user://saves/`.
- **Mejoras**: dos nuevos `UpgradeDefinition` (`.tres`) —`suction_force` y `metabolism`— con coste base `10` Biomasa y curva geométrica `coste(nivel) = base × 1.5^(nivel−1)`. El mapeo nivel→efecto se concentra en un calculador puro `MothershipUpgradeEffects` (`src/core/economy/`): Metabolismo lineal (`factor = nivel`) aplicado **exclusivamente** a Biomasa/M.O. sin truncar valores bajos a `0`; Fuerza de Succión aditiva (`+25 %`/nivel) sobre `velocidadBase` **y** sobre `max_weight_capacity` (mismo factor), permitiendo levantar presas antes ancladas (ej. `boulder_beast_heavy`, `weight_ratio = 1.25`, levanta en Nivel 2).

## Technical Context

**Language/Version**: GDScript 4.4+ sobre **Godot `4.4.1-stable`**; tipado estático estricto con warnings elevados a `ERROR` en `project.godot` (los 8 `=2`), colecciones `Array[T]`/`Dictionary[K, V]`.

**Primary Dependencies**: Godot `4.4.1-stable`, GUT (`addons/gut/`), `BigNumber` (`src/core/math/big_number.gd`), `SimulationEngine`, `UpgradeCalculator`, `IncursionAbductionParams`, `IncursionSession`, `SaveStore`.

**Storage**: `user://saves/save.json` (JSON canónico + `checksum_sha256`, `.tmp`/`.bak`/`.corrupt`). **Sin cambio de `schema_version` (permanece `2`)**: las nuevas mejoras son claves nuevas dentro de `upgrade_levels` ya soportado por el esquema v2. Guardado atómico al **liquidar incursión** y al **comprar mejora** (ya implementado vía `SaveStore.write_cycle_update`).

**Testing**: TDD estricto (Red→Green→Refactor) con GUT headless (`godot --headless -s addons/gut/gut_cmdln.gd`), cobertura **100% en `src/core/`** verificada por `tests/tools/verify_core_coverage.gd`, `gdlint` + `gdformat --check`.

**Target Platform**: Desktop PC (Steam Windows/Linux), 2D lateral `Forward+`, viewport `1920x1080`, `canvas_items`.

**Project Type**: Juego incremental 2D con incursiones activas (`bio-harvest`).

**Performance Goals**: Equivalencia determinista del descuento de Antimateria entre `30 FPS` y `144 FPS` (incluyendo *frame spikes* y *alt-tab*) con `0` valores negativos y `0` pérdidas de tiempo al pausar/reanudar; aritmética económica exacta `BigNumber` sin truncamiento.

**Constraints**: Cero `extends Node`/`SceneTree`/`Time`/Autoloads en `src/core/`; `BigNumber.zero() <= remaining <= max_seconds` invariante; `MAX_FRAME_DELTA = 0.25`; emparejamiento obligatorio de `.uid` (sidecar `.gd.uid` para scripts; atributo `uid` embebido para `.tscn`/`.tres`) según convención existente.

**Scale/Scope**: Iteración `004` sobre Zona 1 (Escala 1): 2 mejoras comprables, 1 temporizador de ronda, 1 secuencia de retirada reutilizable; contratos parametrizados neutros para Racha Pura, Cromosomas, daño enemigo y Batería Orgánica (fuera de alcance).

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principio Constitucional | Evaluación Pre-Fase 0 | Reevaluación Post-Fase 1 | Evidencia en Artefactos de Diseño |
| ------------------------ | --------------------- | ------------------------ | --------------------------------- |
| **I. Separación Estricta: Lógica Pura vs. Escenas** | PASS | PASS | `AntimatterReserve` y `MothershipUpgradeEffects` heredan solo de `RefCounted`; la retirada, el drenado, el cierre de ronda y las fórmulas de mejora viven en `IncursionSession`/`src/core/` sin `Node` ni `SceneTree`. La fachada `GameSession` solo inyecta `delta` y emite signals tipadas ([incursion-cycle-mothership-contract.md](./contracts/incursion-cycle-mothership-contract.md)). |
| **II. Estándares Estrictos de GDScript 4.4+** | PASS | PASS | Nuevas clases/parámetros/retornos con tipos explícitos; `Array[T]`/`Dictionary`; enums tipados (`FinishReason`, `DrainState`, `BeamPhase`); `%UniqueName` + `@onready` tipado en HUD/Nodriza; `Variant` confinado al borde JSON; `gdlint`/`gdformat --check` limpios ([quickstart.md](./quickstart.md)). |
| **III. Precisión Matemática, Números Grandes y TDD** | PASS | PASS | Costes y Biomasa en `BigNumber` inmutable (`>= 0`, saneo de `NaN`/`INF`); Metabolismo `factor = nivel` entero multiplicado sin truncar a `0` (la aritmética exacta `BigNumber` satisface la regla de techo/no-truncamiento por construcción); Fuerza de Succión `+25 %`/nivel determinista; TDD 100% en `src/core/` ([data-model.md](./data-model.md)). |
| **IV. Determinismo Temporal y Progreso Offline** | PASS | PASS | `AntimatterReserve.apply_drain` acota por cuadro (`MAX_FRAME_DELTA`), fija suelo `0` y congela en pausa; la retirada avanza por `delta` inyectado (sin `Time` directo); equivalencia `30/144 FPS` testeada ([research.md](./research.md)). |
| **V. Persistencia Local, Integridad y Steam Cloud** | PASS | PASS | Sin cambio de `schema_version` (permanece `2`); claves nuevas en `upgrade_levels` compatibles con v2; guardado atómico reutilizado (`write_cycle_update`) en liquidación y compra ([data-model.md](./data-model.md)). |
| **VI. Desacoplamiento del SDK (`PlatformService`)** | PASS | PASS | Cero acoplamiento a Steam; ejecución 100% headless con `MockPlatformBackend`. |
| **VII. Flujo en Pareja (Git + Godot 4.4+) y CI/CD** | PASS | PASS | Trabajo sobre la rama del spec, commits atómicos Conventional Commits; nuevas sub-escenas (`IncursionHud`, `Mothership`) aisladas; `.uid` emparejados; `project.godot` solo se toca si se añaden acciones de entrada (aislar en commit/PR dedicado). |

**Resultado del Gate Constitucional**: **APROBADO (7/7 Principios en PASS, 0 violaciones)**.

*Re-evaluación post-Phase 1*: `research.md`, `data-model.md`, `contracts/incursion-cycle-mothership-contract.md` y `quickstart.md` cumplen los principios I–VII sin excepciones; no se requiere `Complexity Tracking`.

## Project Structure

### Documentation (this feature)

```text
specs/004-ciclo-incursion-nodriza/
├── plan.md                                      # Este documento
├── research.md                                  # Fase 0: decisiones e invariantes matemáticos
├── data-model.md                                # Fase 1: entidades, invariantes y máquina de estados
├── quickstart.md                                # Fase 1: validación headless GUT + escenarios E2E
├── contracts/
│   └── incursion-cycle-mothership-contract.md   # Fase 1: señales, comandos y contratos UI
└── tasks.md                                     # Fase 2 (/speckit-tasks - NO creado por /speckit-plan)
```

### Source Code (repository root)

```text
src/
├── core/
│   ├── economy/
│   │   └── mothership_upgrade_effects.gd        # [NEW] Mapeo nivel→efecto (succión, peso, metabolismo)
│   └── simulation/
│       ├── antimatter_reserve.gd                # [NEW] Reserva de Antimateria (invariantes + drenado + pausa)
│       ├── incursion_abduction_params.gd        # [MOD] Constantes BASE_SUCTION_POWER / BASE_MAX_WEIGHT_CAPACITY
│       └── incursion_session.gd                 # [MOD] Compone AntimatterReserve; FinishReason; retirada; invulnerabilidad
├── data/
│   └── upgrades/
│       ├── suction_force.tres                   # [NEW] Mejora Fuerza de Succión (BIOLOGICAL, base 10, growth 1.5)
│       └── metabolism.tres                      # [NEW] Mejora Metabolismo (BIOLOGICAL, base 10, growth 1.5)
├── services/
│   └── game_session.gd                          # [MOD] Consolida antimateria; auto-liquidación; snapshot de efectos; signals
└── ui/
    ├── incursion/
    │   ├── IncursionHud.tscn                    # [MOD] %AntimatterBar + %FuelCriticalLabel/alarma
    │   ├── incursion_hud.gd                     # [MOD] Barra reactiva + alarmas + signals nuevas
    │   ├── IncursionZone1.tscn                  # [MOD] Nodo de retirada (ascent) e indicador invulnerable
    │   └── incursion_zone_1.gd                  # [MOD] Bloqueo de entrada, animación de retirada, cese de SFX
    └── mothership/
        ├── Mothership.tscn                      # [MOD] Tarjetas de mejora con coste formateado y estado deshabilitado
        └── mothership.gd                        # [MOD] Filtra catálogo por ACTIVE_UPGRADE_IDS (oculta semillas), nivel display (+1), botón deshabilitado

tests/
└── unit/
    ├── economy/
    │   ├── test_mothership_upgrade_effects.gd   # [NEW] Fórmulas de succión/peso/metabolismo y resolve_params
    │   └── test_upgrade_calculator.gd           # [MOD] Casos base 10 / growth 1.5 y convención de niveles
    ├── simulation/
    │   ├── test_antimatter_reserve.gd           # [NEW] Invariantes, drenado acotado, pausa, suelo 0.0, crítico
    │   ├── test_incursion_session.gd            # [MOD] Fin de ronda, retirada, invulnerabilidad, liberación por gravedad
    │   └── test_game_state.gd                   # [MOD] Compra de nuevas mejoras y reset a Nivel 1
    └── services/
        └── test_game_session_contract.gd        # [MOD] Signals nuevas, auto-liquidación, snapshot de efectos
```

**Structure Decision**: Se mantiene la arquitectura en capas de `SPEC-001/002/003` (`src/core/` puro `RefCounted`, `src/data/` inmutable `.tres`, `src/services/game_session.gd` como fachada única y `src/ui/` modularizado). El efecto de las mejoras no se calcula en las escenas: `GameSession` resuelve `IncursionAbductionParams` al crear la incursión mediante `MothershipUpgradeEffects` (snapshot de niveles), y las escenas solo reaccionan a signals tipadas.

## Architecture & Testing Strategy

- **Flujo conceptual**: `IncursionZone1` (captura de entrada) → `GameSession.step_incursion_controls(...)` → `IncursionSession.step_frame(...)` (vuelo + rayo + abducción) y `GameSession._process` → `IncursionSession.apply_antimatter_tick(...)` → `AntimatterReserve`. Al agotarse: `finish(AGOTAMIENTO_ANTIMATERIA)` → apagado de rayo + liberación por gravedad + `is_invulnerable` + retirada → `GameSession` liquida (`GameState.apply_incursion_liquidation`) y persiste atómicamente → `screen_requested(MOTHERSHIP)`.
- **Estrategia TDD**: `AntimatterReserve` y `MothershipUpgradeEffects` se implementan primero con GUT fallando (Red), luego lógica mínima (Green) y refactor. Casos obligatorios: drenado a `30/144 FPS` y *spike* con resultado equivalente; pausa exacta sin saltos; suelo `0`; `NaN`/`INF`/negativo saneado; factor de Metabolismo sin truncar a `0`; coste `1→2 = 10`; compra que deja saldo `0` exacto; saldo insuficiente rechazado; reset a Nivel 1.

## Scope Control

- **Incluido**: Barra de Antimateria en el HUD (`4.1.1`), fin de ronda automático por agotamiento con retirada invulnerable y liquidación (`4.1.2`), mejoras comprables Fuerza de Succión (`5.1.1`) y Metabolismo (`5.4.1`), guardado atómico en liquidación/compra, reset a Nivel 1 preparado para Prestigio.
- **Excluido (fuera de alcance)**: Daño enemigo y aborto por Integridad 0 (`HU 4.3.1`), ejecución de Prestigio/Cosecha Total, Batería Orgánica (contrato futuro, capacidad base `20 s`), Racha Pura (`3.1.4`), recolección de Chatarra (`3.2.1`), enemigos convertidos en presas (`4.2.3`), Cromosomas Mutantes (`Prestigio`), `Swarm Pooling`/oleadas (`3.3.2`), disparo automático (`5.3.1`) y progresión a Zona 2+. No se genera código fuente ni `tasks.md` en esta fase.

## Assumptions

- **Antimateria en `BigNumber` determinista**: el temporizador se modela en segundos como `BigNumber` inmutable con invariante `BigNumber.zero() <= remaining <= max_seconds`, acotado por cuadro y con suelo exacto `0`, cumpliendo literalmente `FR-017` ("Magnitud Escalable determinista y no negativa"); el `delta` por tick se convierte con `BigNumber.from_non_negative(delta)` y se resta con `sub_clamped` (ver [research.md](./research.md)).
- **Convención de niveles**: almacenamiento interno 0-based (herencia de `GameState.upgrade_levels`/`UpgradeCalculator`, sin migración de esquema); el "Nivel 1" del spec es el **nivel de display** (`= interno + 1`). `factor Metabolismo = interno + 1`, `factor succión = 1 + 0.25×interno`, `coste = base × 1.5^interno`. Se corrige el HUD de Nodriza que hoy muestra "Nv. 0".
- **Snapshot de efectos**: los niveles de Fuerza de Succión/Metabolismo se leen una sola vez al crear la incursión y se resuelven en `IncursionAbductionParams`; las compras solo ocurren en la Nave Nodriza (entre incursiones), por lo que no hay re-lectura por frame.
- **Rama**: la implementación se realizará sobre la rama del spec `004-ciclo-incursion-nodriza` (el `HEAD` actual del repo es `sprint-1/develop`; la rama del spec se crea al iniciar la implementación).

## Complexity Tracking

*No se registran violaciones a la Constitución (`v1.1.0`); todos los principios (I–VII) se cumplen de forma nativa sin requerir excepciones.*
