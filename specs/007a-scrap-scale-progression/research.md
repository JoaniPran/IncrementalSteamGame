# Research & Technical Decisions: Feature 007a — Progresión de Chatarra (M.I.) y Evolución de Escala del OVNI

**Feature**: `007a-scrap-scale-progression`  
**Date**: 2026-12-14  
**Spec**: [spec.md](./spec.md)

## 1. Persistencia y `schema_version` (`GameState` + `SaveMigrator`)

- **Decision**: Mantener `SaveEnvelope.CURRENT_SCHEMA_VERSION = 2` sin incrementar la versión de esquema, reutilizando los campos ya existentes en `GameState` (`scrap: BigNumber`, `scale_level: int`, `irreversible_scrap_floor: BigNumber`).
- **Rationale**: La inspección de `src/core/simulation/game_state.gd` y `src/core/persistence/save_migrator.gd` confirma que los tres campos persistentes requeridos por 007a ya forman parte del esquema v2 y están cubiertos por `CanonicalJson` y `Checksum`. Al cruzar un umbral de Escala en tiempo real, `GameSession` aplica la actualización monotónica (`scale_level = max(old, new)`, `irreversible_scrap_floor = max(old, threshold)`) sobre `GameState` y dispara un guardado atómico inmediato vía `SaveStore`.
- **Alternatives considered**: Crear un esquema v3 con campos duplicados (`ufo_scale_level`, `scrap_floor`). Rechazado porque duplicaría estado ya normalizado en v2 y rompería compatibilidad innecesariamente.

## 2. Unificación de Entidades Orgánicas e Inorgánicas en `TerrainEntityState`

- **Decision**: Extender `EntitySpeciesConfig` / `EntitySpeciesDefinition` con un discriminador tipado (`EntityKind { ORGANIC = 0, INORGANIC = 1 }`), categoría de masa (`MassCategory { SMALL, MEDIUM, HEAVY, COLOSSAL }`), `scrap_base: BigNumber`, `scale_tier: int` (1..4) y `is_static_ground: bool`. Reutilizar `TerrainEntityState` y `AbductionLoopController` para ambos tipos.
- **Rationale**: `TerrainEntityState` ya modela `CycleState` (`GROUND_PATROL`, `ABDUCTING`, `FREE_FALL`, `PROCESSED`), `is_overloaded`, `overload_shake_phase` y `active_voice_slot`. Extenderlo evita duplicar física de rayo tractor, acotamiento de `delta`, congelamiento por Pausa y retiro de escena, garantizando comportamiento 100% determinista entre 30 FPS y 144 FPS.
- **Alternatives considered**: Crear una jerarquía separada `ScrapEntityState` + `ScrapAbductionController`. Rechazado por duplicación de lógica del rayo tractor y mayor riesgo de divergencia en Pausa y evaluación de sobrecarga mixta.

## 3. Evaluación Individual de Peso en `BigNumber` y Haz Mixto

- **Decision**: Evaluar cada entidad dentro del haz de forma individual en aritmética `BigNumber`: `weight_ratio = entity_effective_mass / max_suction_capacity`. Si `weight_ratio <= 1.0` (exactamente `1.0` inclusive), la entidad despega; si `weight_ratio > 1.0`, permanece anclada en `is_overloaded = true` con vibración y chispas magnéticas sin bloquear a entidades livianas simultáneas. El estado visual de sobrecarga del haz (`TractorBeamState.is_overloaded`) se activa si al menos un objeto dentro del haz tiene `is_overloaded == true`.
- **Rationale**: Alineado con la clarificación de 2026-12-14 y con `FR-007` / `FR-011`. Usar comparación exacta `BigNumber` (`entity_mass.lte(max_capacity)`) elimina errores de punto flotante en la frontera `1.0` vs `1.0001`.
- **Alternatives considered**: Sobrecarga global bloqueante o suma de masas en el haz. Rechazado explícitamente en fase de clarificación para mantener fluidez de juego.

## 4. Polifonía Independiente para Audio Inorgánico

- **Decision**: Extender `AbductionPolyphonyTracker` (o instanciar trackers independientes por canal lógico dentro de `AbductionLoopController`) con:
  - Canal de tensión magnética: tope estricto de `3` voces simultáneas bajo política *drop-new* (disparado al superar `10 px` de elevación).
  - Canal de impacto metálico/trituradora en compuerta: tope estricto de `3` voces simultáneas con variación ligera de tono (`pitch_scale`).
- **Rationale**: Consistente con `specs/003` (tope de `3` voces *drop-new* para vocalizaciones orgánicas) y con la clarificación de 2026-12-14. Mantener contadores separados evita que vocalizaciones orgánicas silencien la tensión magnética o viceversa.
- **Alternatives considered**: Compartir un único pool de 3 voces entre audio orgánico e inorgánico. Rechazado porque en capturas mixtas el audio orgánico podría ahogar por completo el feedback metálico.

## 5. Evolución de Escala en Tiempo Real y Transición de 0.6 s

- **Decision**: Introducir dos clases puras en `src/core/simulation/`:
  - `ScaleProgressionConfig` (umbrales configurables por defecto: `400`, `4.000`, `40.000` M.I., factores de escala visual del OVNI, ancho de haz, capacidad máxima de peso/succión y `framing_scale` 2.5D por nivel `1..4`).
  - `ScaleEvolutionTransition` (estado temporal puro con duración `0.6 s`, `from_scale`, `to_scale`, `elapsed`, `is_active`, congelable en Pausa, interpolación suave `t = clamp(elapsed / 0.6, 0.0, 1.0)` y soporte nativo de saltos múltiples `from_scale -> max_crossed_scale`).
- **Rationale**: Mantiene 100% de la lógica temporal y matemática en `src/core/` (testeable sin `SceneTree` a 30 FPS vs 144 FPS y con congelamiento exacto en Pausa), mientras `incursion_zone_1.gd` simplemente lee los valores interpolados cada frame.
- **Alternatives considered**: Usar un `Tween` de Godot en `incursion_zone_1.gd`. Rechazado porque acoplaría la interpolación de capacidad de succión y ancho de haz al `SceneTree`, violando el Principio I de `constitution.md`.

## 6. Liquidación de Incursión: Cierre Normal vs. Aborto de Emergencia

- **Decision**: Extender `IncursionSession.FinishReason` con `ABORTO_EMERGENCIA = 1`.
  - En `AGOTAMIENTO_ANTIMATERIA` (cierre normal): `GameState.apply_incursion_liquidation` acredita `100%` de `pending_biomass` y `100%` de `pending_scrap` al banco.
  - En `ABORTO_EMERGENCIA`: `pending_scrap` (y `pending_biomass`) de la incursión se descartan sin sumarse al banco, pero `scale_level` y `irreversible_scrap_floor` ya alcanzados y persistidos durante la incursión permanecen estrictamente intactos.
- **Rationale**: Cumple exactamente `FR-022` y la clarificación de 2026-12-14, protegiendo el piso mínimo irreversible sin anular el riesgo del Aborto de emergencia.
- **Alternatives considered**: Acreditar Chatarra pendiente en Aborto. Rechazado en clarificación.
