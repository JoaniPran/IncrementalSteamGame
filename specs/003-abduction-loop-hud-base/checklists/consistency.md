# Consistency Checklist: Abduction Loop & Base HUD

**Purpose**: Validar la calidad de los requisitos en términos de consistencia interna (spec ↔ plan ↔ FRs ↔ clarificaciones) y alineación con la Constitución.
**Created**: 2025-01-01
**Feature**: [spec.md](../spec.md) · [plan.md](../plan.md)

**Note**: Este checklist es un artefacto de revisión de calidad de requisitos, propiedad del revisor. Marcar `[x]` solo cuando el criterio de calidad de requisitos esté satisfecho.
**Marker Semantics**: `[x]` significa que el criterio fue revisado y satisfecho para calidad de requisitos. No implica que el trabajo de implementación esté completo.

## Consistencia Spec ↔ Plan

- [ ] CHK001 - ¿Las rutas de archivos declaradas en el plan coinciden con la estructura de directorios real del repositorio (`src/core/{math,economy,simulation}`, `src/data`, `src/ui/incursion`, `tests/unit/...`)? [Consistency, Plan §Project Structure]
- [ ] CHK002 - ¿Los nombres de componentes nuevos del plan (`MagnitudeFormatter`, `BiomassRewardCalculator`, `OrganicEntityState`, `HatchCaptureResolver`) están alineados con la terminología usada en los FRs y User Stories? [Consistency, Spec §FR-007..FR-019]
- [ ] CHK003 - ¿El plan referencia explícitamente cada FR (FR-001..FR-019) en al menos una sección de diseño o fase? [Traceability, Plan §Phase 1]
- [ ] CHK004 - ¿Los edge cases listados en la spec (parcial, overload, free fall, ráfagas, size≥2.0, contacto en fin de incursión, duplicado, no-finito/negativo) tienen correspondencia en el plan de tests? [Consistency, Spec §Edge Cases ↔ Plan §tests]
- [ ] CHK005 - ¿Los umbrales numéricos clarificados (radio hatch 24 px, umbral moderado 380 px/s = 50% de 760, polifonía ≤4, formato K/M un decimal) aparecen consistentemente en spec, plan y contratos? [Consistency, Spec §Clarifications]
- [ ] CHK006 - ¿El plan declara "no cambios de schema de save" de forma consistente con el supuesto de que `pending_biomass` ya existe en `IncursionSession`? [Consistency, Plan §Assumptions ↔ IncursionSession.gd:17]

## Consistencia con la Constitución

- [ ] CHK007 - ¿El plan mantiene la pureza del núcleo (`RefCounted`, sin Node/SceneTree/Autoloads) para todos los componentes nuevos de `src/core/`? [Constitution §I, Plan §Constitution Check]
- [ ] CHK008 - ¿Las colecciones nuevas están tipadas (`Array[T]`, `Dictionary[K,V]`) conforme al Principio II? [Constitution §II, Plan §Project Structure]
- [ ] CHK009 - ¿El uso de `BigNumber` para Biomass es consistente con el Principio III (inmutable, normalizado, sin NaN/INF/negativos)? [Constitution §III, Spec §FR-008/FR-013]
- [ ] CHK010 - ¿El determinismo temporal (tick fijo, delta inyectado, prioridad fin de incursión) es consistente entre spec (FR-019) y plan (Phase 0/1)? [Constitution §IV, Spec §FR-019]
- [ ] CHK011 - ¿La persistencia (JSON canónico + SHA-256 + migración) se declara correctamente como "sin cambios" y se justifica con el estado existente? [Constitution §V, Plan §Constitution Check]
- [ ] CHK012 - ¿El aislamiento de plataforma (sin llamadas a Steam, paleta vía estado existente) es consistente con el Principio VI? [Constitution §VI, Plan §Constitution Check]
- [ ] CHK013 - ¿La estrategia de ramas/commits (rama activa, atómicos, `.uid` emparejados) es consistente con el Principio VII? [Constitution §VII, Plan §Constitution Check]

## Consistencia entre User Stories y FRs

- [ ] CHK014 - ¿Cada acceptance scenario de US1 y US2 mapea a al menos un FR sin contradicciones? [Consistency, Spec §User Stories ↔ §FR]
- [ ] CHK015 - ¿La prioridad declarada (US1 P1, US2 P2) es consistente con las dependencias (US2 depende de US1 para elevación)? [Consistency, Spec §User Stories]
- [ ] CHK016 - ¿Los Success Criteria (SC-001..SC-006) son verificables contra los FRs sin ambigüedad de alcance? [Measurability, Spec §SC]
- [ ] CHK017 - ¿Las asunciones (US 2.2.2, 2.2.4, 6.1.3, 4.1.4, 4.1.2, 1.2.1, 3.1.2) están referenciadas de forma consistente en spec y plan? [Traceability, Spec §Assumptions ↔ Plan §Assumptions]

## Consistencia de Señales y Contratos

- [ ] CHK018 - ¿Las señales tipadas propuestas en el plan (`entity_detected`, `entity_abducted`, `entity_released`, `entity_processed`, `overload_started`/`overload_cleared`, `incursion_finished`) son consistentes con el patrón de Signals de `GameSession` existente? [Consistency, Plan §contracts]
- [ ] CHK019 - ¿El contrato de `BiomassRewardCalculator.compute` (retorna null si inválido) es consistente con FR-013 (rechazo de no-finito/negativo)? [Consistency, Spec §FR-013 ↔ Plan §contracts]
- [ ] CHK020 - ¿El contrato de `MagnitudeFormatter.format` (siempre un decimal) es consistente con FR-017 y el ejemplo de clarificación? [Consistency, Spec §FR-017 ↔ §Clarifications]
- [ ] CHK021 - ¿El contrato de `HatchCaptureResolver` (radio circular) es consistente con FR-015 y la clarificación (24 px configurable)? [Consistency, Spec §FR-015 ↔ §Clarifications]

## Ambigüedades y Conflictos Detectados

- [ ] CHK022 - ¿Está resuelta la ambigüedad sobre "velocidad lateral moderada" (380 px/s) en todos los lugares donde se menciona centrado horizontal? [Clarity, Spec §FR-004/FR-016]
- [ ] CHK023 - ¿Hay conflicto entre `tractor_beam_state.captured_entity_ids` (lista de ids) y el nuevo `OrganicEntityState` por entidad? ¿Está definido el puente? [Conflict, Plan §Phase 0]
- [ ] CHK024 - ¿Está definido cómo se propaga la paleta Satirical Gore Mode (#39FF14 vs rojo caricatura) desde el estado existente al `ParticleJetEmitter` de UI? [Clarity, Spec §FR-010]
- [ ] CHK025 - ¿Está definido el comportamiento cuando `base_biomass` o `metabolism` son null en `BiomassRewardCalculator`? [Edge Case, Spec §FR-013]

## Notes

- Marcar `[x]` solo después de que la revisión confirme que el criterio de calidad de requisitos está satisfecho.
- Dejar sin marcar los ítems que aún requieren clarificación, corrección o evaluación del revisor.
- `/speckit-implement` lee el estado de los checkboxes como gate y no debe modificar los marcadores.