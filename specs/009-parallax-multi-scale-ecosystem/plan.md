# Implementation Plan: Ecosistema Multi-Escala con Entidades Residuales y Paralaje 2.5D por Profundidad

**Branch**: `sprint-2/009-parallax-multi-scale-ecosystem` | **Date**: 2026-12-18 | **Spec**: [`specs/009-parallax-multi-scale-ecosystem/spec.md`](spec.md)
**Input**: Especificación de `009-parallax-multi-scale-ecosystem` (incluyendo clarificaciones de la
sesión `2026-12-18`) y arquitectura actual de `src/` y `tests/`.

---

## Summary

Implementar las Historias de Usuario **3.2.5** (conservar entidades de escala anterior en tamaño
reducido y depurarlas tras dos saltos) y **3.2.6** (proyectar planos de profundidad paralaje 2.5D y
promover planos lejanos al subir de escala) sobre la Evolución de Escala (`007a`/`008`) y el
ecosistema de Zona 1/Zona 2 (`007b`):

1. **Núcleo puro (`src/core/simulation/`)**:
   - Extender `TerrainEntityState` con `origin_scale_tier`, `is_residual`,
     `residual_visual_ratio` y el estado terminal `PURGED`, reduciendo únicamente el
     `visual_size` efectivo (área de captura ≤ 1/4) sin tocar `base_biomass`/`size_multiplier`/
     `weight_ratio` (valor íntegro).
   - Nuevo `ResidualBatchController` + `ResidualFrameEvents`: agrupado por lotes acotados (3.3.2)
     con reciclaje espacial por ventana deslizante (~2 pantallas), tope heredado de
     `max_simultaneous_inorganics`, lote `≤ 8`, delta inyectado (subpaso `1/120 s`, tope `0,25 s`),
     y depuración `≤ S−2`.
   - Nuevo `ParallaxHierarchy` (factores por slot/escala, promoción por slots, retiro `≤ S−2`,
     fondo nuevo atrás) + `ParallaxProfile` Resource estático.
   - Cablear `suction_capacity_mult(scale)` (008, hoy solo lectura) a
     `effective_max_weight_capacity`/`effective_suction_power` para que el ratio de peso residual
     sea despreciable (curva 006b).
   - Ampliar el color del haz: verde brillante solo-residual vs. color del objetivo más pesado
     (FR-006).
2. **Fachada y Datos (`src/services/`, `src/data/`)**:
   - Señales tipadas `residual_batch_spawned`/`residual_recycled`/`residual_purged`/
     `parallax_hierarchy_changed`; getters de solo lectura.
   - `ParallaxProfile` `.tres` inmutables (`garden_micro`, `farm_small`) referenciados por
     `ZoneDefinition.parallax_profile_id`.
   - Sin cambios de esquema de guardado ni migración (FR-011).
3. **Presentación (`src/ui/incursion/incursion_zone_1.gd`)**:
   - Consumo reactivo de `ParallaxHierarchy` vía `HorizontalTiler`; nueva capa
     `%ForegroundParallax`; render residual con tamaño efectivo; congelamiento exacto en
     Pausa/Retirada y limpieza en Nave Nodriza.

---

## Technical Context

**Language/Version**: Godot `4.4.1-stable` · GDScript 4.4+ con tipado estático estricto
**Primary Dependencies**: GUT (`addons/gut/`), `gdlint` / `gdformat` (`gdtoolkit`)
**Storage**: Guardado atómico JSON canónico + `checksum_sha256` en `user://saves/` (`SaveStore`);
sin cambios de `schema_version` (FR-011)
**Testing**: GUT headless (`godot --headless -s addons/gut/gut_cmdln.gd`) + `tests/tools/verify_core_coverage.gd` (100% `src/core/`)
**Target Platform**: Desktop (Linux / Windows vía Steam con `PlatformService` / `MockPlatformBackend`)
**Project Type**: Juego incremental 2.5D en Godot (`RefCounted` core + `GameSession` Autoload + `.tscn`)
**Performance Goals**: 60 FPS estables (tiempo de cuadro ≤ `16,67 ms`) con carga residual completa;
caída `≤ 10%` vs. misma incursión sin residuales; equivalencia 30/144 FPS
**Constraints**: Cero `Variant` implícito, `--warnings-as-error`, cero `get_node("../...")`,
colecciones tipadas `Array[T]`/`Dictionary[K, V]`, cero `Node`/`SceneTree`/`Time`/Autoloads en
`src/core/`, `.uid` emparejados en todo archivo nuevo
**Scale/Scope**: 4 niveles de escala (`1..4`), 2 zonas jugables (Zona 1/Zona 2) con soporte de
configuración de jerarquía para Escala 3/4; residuales = tablas de la escala N; 3 slots decorativos
+ sol + suelo

---

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principio Constitucional | Evaluación Pre-Diseño | Evaluación Post-Diseño | Evidencia / Mecanismo |
|---|---|---|---|
| **I. Pureza del núcleo (`src/core/`)** | PASA | PASA | `TerrainEntityState`, `ResidualBatchController`, `ResidualFrameEvents`, `ParallaxHierarchy`, extensiones de `MothershipUpgradeEffects`/`TractorBeamState` heredan solo de `RefCounted`; `ParallaxProfile`/`DepthSlotDefinition` son `Resource` estáticos inmutables. Cero `Node`/`SceneTree`/`Time`/Autoloads. |
| **II. Estándares GDScript 4.4+** | PASA | PASA | Tipado estático total (`Array[T]`, `Dictionary[K, V]`, `Dictionary[int, float]`), señales tipadas en `GameSession`, cero `get_node("../...")`, `gdlint`/`gdformat --check` limpios, `.uid` emparejados para `residual_batch_controller.gd`, `residual_frame_events.gd`, `parallax_hierarchy.gd`, `parallax_profile.gd` y sus tests. |
| **III. Precisión `BigNumber` y TDD 100%** | PASA | PASA | El valor residual se acredita con `BigNumber` inmutable sin truncar a cero; saneamiento explícito de `NaN`/`INF`/negativos en valor, ratio de peso, factor de profundidad y proporciones (FR-017); TDD estricto en `tests/unit/simulation/` antes de integrar en `GameSession` o escena. |
| **IV. Determinismo Temporal** | PASA | PASA | `delta` acotado (`SimulationEngine.MAX_FRAME_DELTA = 0.25`) y subpaso `1/120 s`; reciclaje/paralaje/promoción derivados solo del delta inyectado (30/144 FPS equivalentes); congelamiento exacto en Pausa; sin ejecución en progreso offline (FR-018). |
| **V. Persistencia Segura** | PASA | PASA | `GameState` sin campos nuevos, `schema_version`/`checksum_sha256` intactos, sin migración (FR-011); derivado exclusivamente de `scale_level`. |
| **VI. Aislamiento de Plataforma** | PASA | PASA | Cero acoplamiento a Steamworks; toda la suite corre headless bajo `MockPlatformBackend`. |
| **VII. Higiene Git + Godot** | PASA | PASA | Trabajo directo sobre `sprint-2/009-parallax-multi-scale-ecosystem`, commits atómicos Conventional Commits, `.uid` emparejados, sin conflictos en `project.godot`/`Main.tscn` (la capa `%ForegroundParallax` se cablea en la sub-escena aislada `IncursionZone1.tscn`). |

---

## Project Structure

### Documentation (this feature)

```text
specs/009-parallax-multi-scale-ecosystem/
├── plan.md              # Este archivo
├── research.md          # Phase 0: decisiones de residuales, lotes, paralaje, succión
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
│   ├── math/big_number.gd                        # Existente (sin cambios)
│   ├── economy/mothership_upgrade_effects.gd     # Modificar: resolve_params(+scale_capacity_mult)
│   └── simulation/
│       ├── terrain_entity_state.gd               # Modificar: origin_scale_tier, is_residual,
│       │                                          #   residual_visual_ratio, PURGED, effective_visual_size()
│       ├── residual_batch_controller.gd          # Nuevo (+ .uid): lotes acotados + reciclaje espacial
│       ├── residual_frame_events.gd              # Nuevo (+ .uid): spawn/recycle/purge events
│       ├── parallax_hierarchy.gd                 # Nuevo (+ .uid): factores + promoción por slots
│       ├── scale_progression_config.gd           # Existente (referencia suction_capacity_mult)
│       ├── suction_penalty.gd                    # Existente (sin cambios; curva 006b)
│       ├── tractor_beam_state.gd                 # Modificar: has_only_residual_prey, heaviest_abducting_weight_ratio
│       ├── abduction_loop_controller.gd          # Modificar: color de haz FR-006, tamaño efectivo en _body_radius
│       ├── incursion_abduction_params.gd         # Existente (cableado vía resolve_params)
│       └── incursion_session.gd                  # Modificar: residual_batch_controller, configure_residual_scale, purge
├── data/
│   ├── parallax/
│   │   ├── parallax_profile.gd                   # Nuevo (+ .uid): Resource estático
│   │   ├── garden_micro.tres                     # Nuevo (+ .uid)
│   │   └── farm_small.tres                       # Nuevo (+ .uid)
│   └── zone_definition.gd                        # Existente (parallax_profile_id ya cableado)
├── services/
│   └── game_session.gd                           # Modificar: señales residual/paralaje + getters
└── ui/
    └── incursion/
        └── incursion_zone_1.gd                   # Modificar: capa ForegroundParallax, render residual, haz
        └── IncursionZone1.tscn                   # Modificar (sub-escena aislada): %ForegroundParallax

tests/
├── unit/
│   └── simulation/
│       ├── test_terrain_entity_state.gd          # Ampliar: tamaño efectivo, valor/peso intactos, PURGED
│       ├── test_residual_batch_controller.gd     # Nuevo (+ .uid): lote ≤ 8, tope, reciclaje ~2 pantallas, purge, 30/144 FPS
│       ├── test_parallax_hierarchy.gd            # Nuevo (+ .uid): factores monótonos, promoción, retiro, sol/suelo
│       ├── test_mothership_upgrade_effects.gd    # Ampliar: scale_capacity_mult en max_weight_capacity/suction_power
│       ├── test_tractor_beam_state.gd            # Ampliar: has_only_residual_prey, color FR-006
│       └── test_incursion_session.gd             # Ampliar: configure_residual_scale, purge en on_scale_level_changed
└── integration/
    ├── test_scrap_scale_progression_cycle.gd     # Ampliar: residuales 1→2 persisten, 1→3 depuran
    └── test_prestige_reset_cycle.gd              # Verificar: restauración a Escala 1 / proporciones originales
```

**Structure Decision**: Se mantiene la arquitectura de referencia de `.specify/memory/constitution.md`,
concentrando la matemática de residuales (lotes, reciclaje, depuración), paralaje (factores,
promoción) y succión en `src/core/simulation/` (`RefCounted`) y delegando en `GameSession` el puente
reactivo hacia `incursion_zone_1.gd`. Los factores por zona viven en `ParallaxProfile` `.tres`
inmutables.

---

## Testing Strategy (TDD & 100% Core Coverage)

1. **Red → Green → Refactor en `src/core/simulation/`** (tests primero):
   - `TerrainEntityState`: `effective_visual_size()` reduce `visual_size` y preserva
     `base_biomass`/`size_multiplier`/`weight_ratio`; `PURGED` sin recompensa/audio.
   - `ResidualBatchController`: lote `≤ 8`, tope heredado (`4`/`5`), reciclaje a `~2` pantallas,
     `purge_older_than(S)` conserva `S−1`/depura `≤ S−2`, equivalencia `30 FPS` vs `144 FPS`,
     saneamiento `NaN`/`INF`/negativos, RNG seedable.
   - `ParallaxHierarchy`: `sun=0.0`, `ground=1.0`, factores monótonos (`far<mid<near<1.0`) y por
     escala, promoción +1 slot, retiro `≤ S−2`, fondo nuevo.
   - `MothershipUpgradeEffects.resolve_params(+scale_capacity_mult)`: cableado a
     `max_weight_capacity` y `suction_power`; `SuctionPenalty` con `ratio ≤ 0.10` → `penalty ≤ 9%`,
     `lift ≥ 91%`.
   - `TractorBeamState`/`AbductionLoopController`: verde brillante solo-residual; color del más
     pesado en mixto (FR-006).
2. **Validación de Contratos y Cobertura**:
   - `tests/unit/setup/test_verify_core_coverage.gd` para cobertura `100%` en `src/core/`.
   - `gdlint src/ tests/` y `gdformat --check src/ tests/` en cada hito.

---

## Complexity Tracking

> No se detectaron violaciones a la Constitución (`1.1.0`). Se registran dos **notas de
> calibración** (no excepciones) que la fase de balance DEBE cerrar antes del siguiente hito.

| Nota | Detalle | Resolución requerida |
|------|---------|----------------------|
| **Balance: ratio de peso residual ≤ 0.10** | Con los `suction_capacity_mult` heredados de 008 (`{2.0, 4.5, 10.0}`), el tope `ratio ≤ 0.10` no se cumple para las residuales más pesadas en el salto más bajo (p. ej. `crushed_can` `1.1/2.0 = 0.55`). El diseño cablea el multiplicador y aserta la curva canónica 006b; 009 no altera la economía (Asunción 128). | Confirmar `suction_capacity_mult` o el umbral de aceptación en la fase de balance (ambos desarrolladores), con test GUT asociado. |
| **Balance: factores de profundidad exactos** | La tabla base (`far/mid/near` por escala) es una propuesta monótona; los valores exactos se afinan en balance sin cambiar la arquitectura (3 slots + promoción + retiro + fondo nuevo). | Ajustar `ParallaxProfile` `.tres` y validar monotonicidad con `test_parallax_hierarchy.gd`. |
