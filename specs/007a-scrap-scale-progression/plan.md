# Implementation Plan: Progresión de Chatarra (M.I.) y Evolución de Escala del OVNI en Tiempo Real

**Branch**: `007a-scrap-scale-progression` | **Date**: 2026-12-14 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/007a-scrap-scale-progression/spec.md`

## Summary

Extender el bucle de abducción 2.5D de BIO-HARVEST 2D para incorporar objetos metálicos y rocosos (Materia Inorgánica / Chatarra, M.I.) como recurso pesado y escaso (`15%–25%` del total generado, masa `1.8x–2.5x`, estáticos sobre el terreno), cuya abducción exige evaluación individual de peso en `BigNumber` (`relación_peso <= 1.0`), reinicia la Racha Pura orgánica a `1.0x` al procesarse en compuerta, actualiza el HUD en tiempo real e impulsa la **Evolución de Escala del OVNI** (`1 → 4`, umbrales por defecto `400`, `4.000`, `40.000` M.I.) con una transición fluida de `0.6 s` (congelable en Pausa), reclasificación inmediata de amenazas inferiores y persistencia atómica inmediata del nuevo nivel de escala y piso mínimo irreversible.

## Technical Context

**Language/Version**: GDScript 4.x (Godot `4.4.1-stable`, tipado estático estricto)  
**Primary Dependencies**: Godot `4.4.1-stable`, GUT (Godot Unit Test), `BigNumber` (`src/core/math/big_number.gd`)  
**Storage**: JSON canónico determinista + `checksum_sha256` + escritura atómica (`.tmp`/`.bak`) en `user://saves/` (`SaveEnvelope` v2, sin bump de esquema)  
**Testing**: GUT headless (`godot --headless`) con 100% de cobertura en `src/core/` verificada por `tests/tools/verify_core_coverage.gd` + tests de integración en `tests/integration/` + `gdlint` / `gdformat --check`  
**Target Platform**: Desktop (Steam — Linux/Windows)  
**Project Type**: Desktop 2.5D Incremental Game (Godot 4.4.1)  
**Performance Goals**: Equivalencia temporal `< 2%` entre `30 FPS` y `144 FPS` mediante `delta` acotado; polifonía estricta (`<= 3` voces de tensión magnética, `<= 3` voces de impacto metálico); cero bloqueos de frame al evolucionar o guardar atómicamente  
**Constraints**: Pureza absoluta en `src/core/` (solo `RefCounted`, cero `Node`/`SceneTree`/Autoloads); aritmética `BigNumber` sin `NaN`/`INF`/`-INF`/negativos; commits con archivos `.uid` emparejados  
**Scale/Scope**: Escena jugable Zona 1 (Micro/Jardín) + catálogos configurables Zonas 1–4 y Escalas 1–4; 4 historias P1 (`US 3.2.1` – `US 3.2.4`), `FR-001` a `FR-023`

## Constitution Check

*GATE: Evaluado pre-diseño y re-evaluado post-diseño (Fase 1).*

- [x] **I. Pureza del núcleo**: Toda lógica nueva (`InorganicSpawnController`, `ScaleProgressionConfig`, `ScaleEvolutionTransition`, extensiones de `AbductionLoopController`, `TerrainEntityState`, `IncursionSession`, `GameState`) hereda exclusivamente de `RefCounted` en `src/core/` sin dependencias a `Node`, `SceneTree`, `Time` directo ni Autoloads.
- [x] **II. Tipado estricto y desacoplamiento**: Todo símbolo nuevo usará tipos explícitos (`Array[T]`, `Dictionary[K, V]`), comunicación vía signals tipadas en `GameSession` y recursos `.tres` inmutables en `src/data/`, cero rutas relativas `../`, y paso limpio de `gdlint`/`gdformat --check`.
- [x] **III. Precisión `BigNumber` y TDD obligatorio**: Todas las magnitudes escalables (Chatarra base, bonificadores, banco, pendiente, efectiva, piso mínimo, masa, capacidad de succión, umbrales de escala) usan `BigNumber` inmutable; cada clase de `src/core/` tendrá su suite espejo en `tests/unit/` con 100% de cobertura verificada por `verify_core_coverage.gd`.
- [x] **IV. Determinismo temporal**: Temporizador de reposición, ascenso, caída, sacudida de cámara y transición de `0.6 s` operan sobre `delta` inyectado y acotado, con congelamiento total en Pausa y tests de equivalencia 30 FPS vs. 144 FPS.
- [x] **V. Persistencia segura**: Reutiliza `SaveEnvelope` v2 (`scale_level`, `scrap`, `irreversible_scrap_floor`), guarda atómicamente de inmediato al cruzar un umbral de escala, y preserva monotonicidad irreversible (`new >= old`).
- [x] **VI. Aislamiento de plataforma**: Cero llamadas directas a Steam; todo funciona headless bajo `MockPlatformBackend`.
- [x] **VII. Higiene Git + Godot**: Trabajo sobre la rama `007a-scrap-scale-progression` con commits atómicos Conventional Commits y archivos `.uid` emparejados.

**Resultado del Gate**: **PASS** (0 violaciones).

## Project Structure

### Documentation (this feature)

```text
specs/007a-scrap-scale-progression/
├── spec.md                              # Especificación funcional aprobada y clarificada
├── plan.md                              # Este documento (plan técnico)
├── research.md                          # Decisiones técnicas y alternativas evaluadas
├── data-model.md                        # Entidades, invariantes y transiciones de estado
├── quickstart.md                        # Guía de validación end-to-end y comandos GUT
├── checklists/
│   └── requirements.md                  # Checklist de calidad de especificación (16/16)
└── contracts/
    ├── game_session_scrap_scale.md      # Contrato de fachada (comandos y signals tipadas)
    ├── inorganic_catalog_schema.md      # Contrato de catálogo inmutable por zona/escala
    └── threat_reclassification.md       # Contrato observable de reclasificación de amenazas
```

### Source Code (repository root)

```text
src/
├── core/
│   ├── simulation/
│   │   ├── entity_species_config.gd         # [EXTEND] EntityKind, MassCategory, scrap_base, scale_tier, is_static_ground
│   │   ├── terrain_entity_state.gd          # [EXTEND] Soporte inorgánico, capa Z, estado sobrecarga/balanceo pesado
│   │   ├── tractor_beam_state.gd            # [EXTEND] Sobrecarga por contacto mixto + ancho efectivo por escala
│   │   ├── abduction_polyphony_tracker.gd   # [EXTEND] Canales independientes (3 tensión magnética + 3 impacto metálico)
│   │   ├── abduction_frame_events.gd        # [EXTEND] Eventos de impacto metálico, chispas, shake, popup Chatarra, tensión
│   │   ├── abduction_loop_controller.gd     # [EXTEND] Evaluación individual BigNumber, ascenso/caída pesada, reset Racha Pura
│   │   ├── inorganic_spawn_controller.gd    # [NEW] Ratio 15%-25%, tope simultáneo, reposición determinista, no-overlap
│   │   ├── scale_progression_config.gd      # [NEW] Umbrales (400/4K/40K), multiplicadores por Escala 1..4 y catálogo Zonas 1..4
│   │   ├── scale_evolution_transition.gd    # [NEW] Interpolación 0.6s congelable en Pausa + saltos múltiples
│   │   ├── incursion_session.gd             # [EXTEND] FinishReason.ABORTO_EMERGENCIA, evaluación real-time de escala, shake
│   │   └── game_state.gd                    # [EXTEND] Liquidación normal vs. aborto, actualización monotónica de escala/piso
│   └── economy/
│       └── mothership_upgrade_effects.gd    # [EXTEND] Modificadores inorgánicos / Chasis / Densidad de Población vigentes
├── data/
│   ├── entity_species_definition.gd         # [EXTEND] Campos inorgánicos inmutables (.tres)
│   └── inorganic_zone_catalog.gd            # [NEW] Resource estático inmutable por zona (Zonas 1–4)
├── services/
│   └── game_session.gd                      # [EXTEND] Comandos/signals de Chatarra, Escala, guardado atómico al evolucionar
└── ui/
    └── incursion/
        ├── incursion_hud.gd                 # [EXTEND] Contador Chatarra (M.I.), Escala vigente, barra progreso umbral
        └── incursion_zone_1.gd              # [EXTEND] Cableado de configure_inorganic_spawner(catalog) + consume_pending_inorganic_spawns() sin overlap (FR-004/005/006), limpieza en incursion_ended, render capa Z inorgánica, sobrecarga, chispas, shake, zoom-out 0.6s

tests/
├── unit/
│   └── simulation/
│       ├── test_inorganic_spawn_controller.gd     # [NEW]
│       ├── test_scale_progression_config.gd       # [NEW]
│       ├── test_scale_evolution_transition.gd     # [NEW]
│       ├── test_abduction_loop_controller.gd      # [EXTEND]
│       ├── test_abduction_polyphony_tracker.gd    # [EXTEND]
│       ├── test_incursion_session.gd              # [EXTEND]
│       └── test_game_state.gd                     # [EXTEND]
└── integration/
    └── test_scrap_scale_progression_cycle.gd      # [NEW] Ciclo completo + persistencia + gasto Nodriza + Aborto
```

**Structure Decision**: Se mantiene intacta la arquitectura de 4 capas de `constitution.md` (`src/core/` puro, `src/data/` inmutable, `src/services/` fachada delgada, `src/ui/` presentación), añadiendo únicamente 3 clases puras focalizadas en `src/core/simulation/` y 1 recurso estático en `src/data/` para evitar monolitos sin introducir abstracciones innecesarias.

## Complexity Tracking

No hay violaciones a `constitution.md`. Sección vacía intencionalmente.
