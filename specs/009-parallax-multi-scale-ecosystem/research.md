# Research: Ecosistema Multi-Escala con Entidades Residuales y Paralaje 2.5D (009)

**Feature**: `009-parallax-multi-scale-ecosystem`
**Date**: 2026-12-18
**Input**: `spec.md` aprobado + arquitectura real de `src/` y `tests/`

Este documento resuelve todas las incógnitas de `Technical Context` del `plan.md` y fija las
decisiones de arquitectura no triviales que el `spec.md` delegaba a planificación. Cada decisión
sigue el formato *Decision / Rationale / Alternatives considered*.

---

## D1. Modelo de dominio de la entidad residual

- **Decision**: Extender `TerrainEntityState` (`src/core/simulation/terrain_entity_state.gd`) con
  `origin_scale_tier: int`, `is_residual: bool` y `residual_visual_ratio: float` (default `1.0`;
  `0.25` para residuales), y añadir un estado de ciclo terminal `PURGED`. El `config:
  EntitySpeciesConfig` original se conserva **intacto**; solo el `visual_size` efectivo se reduce
  mediante `effective_visual_size() = config.visual_size * residual_visual_ratio`.
- **Rationale**: Mantener el `config` original garantiza por construcción que el **valor base
  íntegro** (`base_biomass`/`scrap_base`, `size_multiplier`) y el **ratio de peso original**
  (`weight_ratio`) se conservan sin tocar la economía (FR-005, Asunción 131). La reducción del
  área de captura es automática porque `AbductionLoopController._body_radius(config)` deriva del
  `visual_size` (FR-001: misma razón ≤ 1/4 que la representación). El reset a Escala 1 (FR-010)
  es trivial: el `config` original nunca se mutó.
- **Alternatives considered**:
  - `ResidualEntityState extends TerrainEntityState` con `original_config` + `reduced_config`
    derivado: más explícito pero duplica estado y complica el pipeline tipado
    `Array[TerrainEntityState]` de `AbductionLoopController`.
  - `ResidualScalePolicy` que devuelve un `EntitySpeciesConfig` derivado: pierde el vínculo al
    config original (necesario para restauración en Prestigio/Cosecha Total).

---

## D2. Gestión de la población residual: lotes acotados + reciclaje espacial

- **Decision**: Nuevo `ResidualBatchController extends RefCounted`
  (`src/core/simulation/residual_batch_controller.gd`) que administra la **aparición y reciclaje
  continuo** de residuales de forma independiente de FPS, con:
  1. **Conservación**: al completar el salto `N→N+1`, marca como residuales las entidades de
     escala N que sobreviven (sin parpadeos ni estados intermedios — edge case del spec).
  2. **Aparición por lotes acotados**: tamaño de lote `≤ 8`, tope simultáneo heredado de
     `max_simultaneous_inorganics` del catálogo de la zona N (`4` Zona 1, `5` Zona 2),
     `respawn_interval_seconds` heredado, avanzado por `delta` inyectado (tope `0,25 s`,
     subpaso fijo `1/120 s`).
  3. **Reciclaje espacial por ventana deslizante**: una residual que sale de la ventana de cámara
     (~2 pantallas) se **recicla** al lado opuesto (misma especie, nueva posición y límites de
     patrulla), manteniendo la población dentro del tope sin destruir/crear instancias.
  4. **Depuración**: al alcanzar `N+2`, depura todas las residuales con `origin_scale_tier ≤ S−2`
     (FR-009) sin colisiones fantasma ni fugas de audio.
- **Rationale**: materializa el agrupado por lotes acotados (3.3.2) de FR-002 como mecanismo
  observable; el reciclaje espacial evita instanciar/destruir nodos por frame (60 FPS estables).
  Las residuales se registran en el mismo `AbductionLoopController` para reutilizar succión,
  polifonía y recompensa (coherente con la arquitectura existente).
- **Alternatives considered**:
  - Solo reducir las supervivientes del salto (sin re-aparición): contradice "aparición … de forma
    continua" de FR-002.
  - Reusar `InorganicSpawnController` + spawner orgánico separado: dos caminos de ciclo de vida,
    menor cohesión.
- **Fuente del catálogo residual**: tablas completas de la escala N (orgánicas con IA plena
  inofensiva + chatarra estática), obtenidas del `ZoneConfig` de la zona N
  (`organic_configs` + `inorganic_catalog.entries`); las amenazas ya reclasificadas a presa pasiva
  (007b) forman parte de `organic_configs`.

---

## D3. Jerarquía de profundidad paralaje

- **Decision**: Nuevo `ParallaxProfile` **Resource estático inmutable** (`.tres`, como
  `ZoneDefinition`) referenciado por `ZoneDefinition.parallax_profile_id` (ya cableado en
  `ZoneConfig`) + clase pura `ParallaxHierarchy extends RefCounted`
  (`src/core/simulation/parallax_hierarchy.gd`) que computa factores por plano/escala y la
  promoción por slots. La capa de presentación (`incursion_zone_1.gd`) consume reactivamente los
  factores vía `HorizontalTiler` (ya existente).
- **Rationale**: respeta la inmutabilidad de `.tres` (Principio I) y el determinismo temporal
  (Principio IV) al ubicar la matemática de factores/promoción en `src/core/` (testable headless);
  reutiliza `parallax_profile_id` ya presente en `ZoneDefinition`/`ZoneConfig`.
- **Alternatives considered**:
  - Solo clase pura de config (sin `.tres`): no expresa el contenido por zona ya cableado en
    `ZoneDefinition`.
  - Solo en presentación: viola la Constitución (determinismo + dominio puro).

---

## D4. Factores de profundidad, sol fijo y promoción por slots

- **Decision** (confirmada por el equipo): 3 **slots decorativos** ordenados
  `lejano < medio < primer plano < 1.0`, más **sol fijo** (`factor 0.0`) y **plano de acción
  suelo** (`1:1`, sin paralaje). Crecimiento monótono por escala y promoción de +1 slot al subir
  de escala (adelantando las capas previas con leve variación visual), retirando las más lejanas
  (`origin ≤ S−2`, FR-014) y generando un fondo nuevo atrás. Tabla base propuesta (afinable en
  balance):

  | Slot | Escala 1 | Escala 2 | Escala 3 | Escala 4 |
  |---|---|---|---|---|
  | `lejano` (slot 0) | `0.15` | `0.25` | `0.35` | `0.45` |
  | `medio` (slot 1) | `0.30` | `0.42` | `0.55` | `0.68` |
  | `primer_plano` (slot 2) | `0.50` | `0.62` | `0.75` | `0.88` |
  | `sol` (fijo) | `0.0` | `0.0` | `0.0` | `0.0` |
  | `suelo` (acción) | `1.0` | `1.0` | `1.0` | `1.0` |

- **Rationale**: normaliza el par histórico `horizonte 0.45 / medio 0.22` de 002 a una jerarquía
  monótona `far < mid < near < 1.0` para cumplir FR-012 ("más lenta en los planos lejanos");
  mantiene el suelo 1:1 como referencia de acción (FR-015) y el sol inmóvil como fondo.
- **Nota**: los valores exactos son calibrables en la fase de balance; la arquitectura (3 slots +
  promoción + retiro + fondo nuevo) queda fija en el modelo de datos.

---

## D5. Evaluación de peso residual y cableado de `suction_capacity_mult`

- **Decision**: La entidad residual conserva su `weight_ratio` original (comportamiento pleno,
  sin factor de escala a la economía). El "despreciable (≤ 0.10)" se produce **cableando**
  `ScaleProgressionConfig.suction_capacity_mult(scale)` (definido en 008, hoy de solo lectura)
  al cálculo físico de succión:
  `effective_max_weight_capacity = BASE_MAX_WEIGHT_CAPACITY × suction_capacity_mult(scale)` y
  `effective_suction_power = BASE_SUCTION_POWER × suction_capacity_mult(scale)`.
  `SuctionPenalty` sigue computando `ratio = weight_ratio / effective_max_weight_capacity` con la
  curva canónica 006b (`penalty = 0.90 × ratio`, `lift = 1 − penalty`).
- **Rationale**: hace real la "diferencia de capacidad de succión entre escalas" (Asunción 131) sin
  añadir campos nuevos ni mutar el `weight_ratio`; convierte a 008 en física operativa.
- **Hallazgo de calibración** (no bloqueante para el diseño): con los multiplicadores heredados de
  008 (`{2.0, 4.5, 10.0}`), el tope `≤ 0.10` no se cumple para las residuales más pesadas en el
  salto más bajo (p. ej. `crushed_can` `1.1/2.0 = 0.55`, `cat` `0.85/2.0 = 0.425`). El diseño
  cablea el multiplicador y aserta la curva canónica; la confirmación de los valores exactos de
  `suction_capacity_mult` se registra como **nota de balance** en `Complexity Tracking` del
  `plan.md` (009 no altera la economía — Asunción 128).
- **Alternatives considered**:
  - Reducir `weight_ratio` residual por la razón ≤ 1/4: físicamente coherente pero la Asunción 131
    atribuye el "despreciable" a la capacidad de succión, no a un factor de peso.

---

## D6. Color del haz: verde brillante solo-residual vs. objetivo más pesado

- **Decision**: Ampliar el estado de color de `TractorBeamState` con `has_only_residual_prey:
  bool` y `heaviest_abducting_weight_ratio: float`. Si solo hay residuales abducidas → haz
  `SUCTION_COLOR_GREEN` (verde brillante). Si coexisten residuales y una principal de N+1 → el
  haz conserva el color del **objetivo más pesado** (la principal), aplicando el mapeo de color
  por eficiencia existente.
- **Rationale**: FR-006; reutiliza `AbductionLoopController._update_beam_color_state` y el
  gradiente `orange→yellow→green` ya implementado en `TractorBeamState.suction_color(...)`.
- **Alternatives considered**: un color dedicado constante para mixto: rechazado porque el spec
  exige "el color del objetivo más pesado" (dinámico).

---

## D7. Persistencia: sin cambios de esquema

- **Decision**: `GameState` no gana campos; el estado de retención/reducción/depuración de
  residuales y la jerarquía de paralaje se derivan exclusivamente de `scale_level` persistido
  (FR-011). `schema_version` y `checksum_sha256` quedan intactos, sin migración.
- **Rationale**: coherente con 006b/008; el estado es volátil de incursión activa (FR-018) y
  nunca se ejecuta en progreso offline.
- **Alternatives considered**: añadir `residual_state` persistido: rechazado (FR-011 explícito).
