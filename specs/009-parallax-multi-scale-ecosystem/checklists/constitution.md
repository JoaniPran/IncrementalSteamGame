# Checklist de Calidad y Cumplimiento Constitucional: Ecosistema Multi-Escala con Entidades Residuales y Paralaje 2.5D por Profundidad

**Purpose**: Validar la calidad, claridad, consistencia y trazabilidad de los requisitos de `spec.md`, `plan.md`, `data-model.md` y `contracts/` frente a los Principios I–VII de `.specify/memory/constitution.md` (`1.1.0`), antes de pasar a la descomposición de tareas.
**Created**: 2026-12-18
**Feature**: [spec.md](../spec.md) · [plan.md](../plan.md) · [constitution.md](../../../.specify/memory/constitution.md)

**Note**: Este checklist es un artefacto de revisión de calidad de requisitos generado por `/speckit-checklist` y propiedad del revisor. Evalúa lo que está escrito en los artefactos, no la implementación.
**Review Ownership**: Marcar `[x]` solo cuando el revisor determine que el criterio de calidad del requisito se cumple. `[x]` no significa que la implementación esté completa.
**Marker Semantics**: `[x]` significa que el criterio fue revisado y satisfecho en cuanto a calidad de requisitos.

## Pureza del Núcleo y Fronteras de Capas (Principio I)

- [ ] CHK001 - ¿Se especifica explícitamente que todas las clases nuevas o modificadas de `src/core/simulation/` (`ResidualBatchController`, `ResidualFrameEvents`, `ParallaxHierarchy`, `TerrainEntityState`, `TractorBeamState`, `AbductionLoopController`, `IncursionSession`) heredan exclusivamente de `RefCounted` y no de `Node`? [Completeness, Constitución §I; plan.md §Constitution Check]
- [ ] CHK002 - ¿Se documenta la prohibición de `SceneTree`, `Time`, `Engine.get_main_loop()`, `get_tree()`, `Timer` y Autoloads dentro de todo el código de dominio nuevo (incluidos `ParallaxProfile.sanitize()` y los controladores de lotes)? [Completeness, Constitución §I; contracts/core_simulation_contracts.md]
- [ ] CHK003 - ¿El plan define explicitamente que el único puente `SceneTree` ↔ simulación sigue siendo la fachada Autoload `GameSession`, con comandos tipados y señales tipadas, y que las vistas UI no contienen lógica matemática de dominio? [Clarity, Constitución §I; contracts/facade_and_presentation_contracts.md §1]
- [ ] CHK004 - ¿Se especifica que `ParallaxProfile` y `DepthSlotDefinition` son `Resource` estáticos inmutables y que ningún requisito prevé mutarlos en tiempo de ejecución ni almacenar en ellos estado volátil de partida? [Completeness, Constitución §I; plan.md §Structure Decision; data-model.md §3]
- [ ] CHK005 - ¿Se explicita el criterio de testabilidad headless del dominio nuevo (instanciable sin cargar escenas `.tscn` en GUT) y su inclusión en la suite de cobertura de `src/core/`? [Completeness, Constitución §I/§III; plan.md §Testing Strategy]

## Estándares GDScript 4.4+ y Desacoplamiento (Principio II)

- [ ] CHK006 - ¿Los contratos tipan todas las colecciones y valores de retorno con tipos explícitos (`Array[T]`, `Dictionary[K, V]`) sin `Variant` implícito, o se justifica la excepción? En particular, `ResidualFrameEvents.spawn_batch: Array[Dictionary]` y `GameSession` con `Array[Dictionary]` dejan el valor del diccionario sin tipo declarado. [Clarity, Constitución §II; contracts/core_simulation_contracts.md §2; contracts/facade_and_presentation_contracts.md §1]
- [ ] CHK007 - ¿Se enumeran en el plan los mecanismos de verificación de tipado estricto exigidos por la Constitución (`untyped_declaration`, `inferred_declaration`, `unsafe_property_access`, `unsafe_method_access`, `unsafe_cast`, `unsafe_call_argument`, `return_value_discarded`, `unused_signal` elevados a error y `--warnings-as-error`), más `gdlint` y `gdformat --check`? [Coverage, Constitución §II; plan.md §Technical Context/Testing Strategy]
- [ ] CHK008 - ¿Se especifica que las señales nuevas de `GameSession` (`residual_batch_spawned`, `residual_recycled`, `residual_purged`, `parallax_hierarchy_changed`) son tipadas y que su emisión es la única vía de comunicación hacia la UI? [Clarity, Constitución §II; contracts/facade_and_presentation_contracts.md §1]
- [ ] CHK009 - ¿Se documenta la prohibición de `get_node("../...")`, `$../../...` y nombres mágicos, y la regla de dependencias por `@export` o `%NodeName` con `@onready` tipado en `IncursionZone1.tscn` para la nueva capa `%ForegroundParallax`? [Completeness, Constitución §II; plan.md §Constitution Check; contracts/facade_and_presentation_contracts.md §3]
- [ ] CHK010 - ¿El plan identifica todos los archivos nuevos y modificados que requieren `.uid` emparejado (scripts, escenas y recursos `.tres`) y aclara si los `.tres` de `src/data/parallax/` llevan `.uid` externo o solo UID embebido, sin dejar ambigüedad? [Clarity, Constitución §II/§VII; plan.md §Project Structure]

## Precisión Matemática, BigNumber y TDD (Principio III)

- [ ] CHK011 - ¿Se distingue con claridad qué magnitudes son económicas escalables y DEBEN usar `BigNumber` inmutable (valor residual acreditado) frente a las magnitudes acotadas representadas como `float` (ratio de peso, factor de profundidad, proporciones visuales), y se justifica que estas últimas no violan el Principio III? [Ambiguity, Constitución §III; spec.md §FR-017; data-model.md §2–§4]
- [ ] CHK012 - ¿Se especifica cómo se calcula la acreditación económica de una residual de escala N bajo la economía de N+1 (aplicación o no de multiplicadores de N+1) y se confirma que el valor base se conserva íntegro y nunca trunca a cero, incluyendo el invariante de normalización de `BigNumber`? [Clarity, Constitución §III; spec.md §FR-005; spec.md §Assumptions]
- [ ] CHK013 - ¿Los requisitos definen el saneamiento determinista de `NaN`, `INF`, `-INF` y negativos para valor residual, relación de peso, factor de profundidad y proporciones en todas las operaciones (no solo en la construcción de entidades)? [Completeness, Constitución §III; spec.md §FR-017; data-model.md §3 §5]
- [ ] CHK014 - ¿Se documenta el orden TDD obligatorio (Red → Green → Refactor) con los tests GUT previos o atómicos para cada fórmula/clase de dominio nueva, y la exigencia de 100% de cobertura en `src/core/` con `tests/tools/verify_core_coverage.gd`? [Traceability, Constitución §III; plan.md §Testing Strategy]
- [ ] CHK015 - ¿Se cubren en los requisitos los casos borde de dominio exigidos por la Constitución y los propios de la feature: `0`, mínimos, saltos de exponente, división por cero, `NaN`/`INF`, no-negatividad, ratio residual `= 0.10` y `> 0.10`, y proporción límite `= 0.25`? [Coverage, Constitución §III; spec.md §Edge Cases/§SC-003]
- [ ] CHK016 - ¿El conflicto detectado entre el umbral `ratio ≤ 0.10` (FR-004/SC-003) y los `suction_capacity_mult` heredados (`1.1/2.0 = 0.55` para `crushed_can`) está resuelto como requisito vinculante, con un criterio de aceptación único y no como una «nota de calibración» abierta? [Conflict, Constitución §III; plan.md §Complexity Tracking; data-model.md §5]

## Determinismo Temporal y Progreso Offline (Principio IV)

- [ ] CHK017 - ¿Se especifica que la simulación de residuales, paralaje y seguimiento de cámara usa exclusivamente `delta` inyectado con tope `MAX_FRAME_DELTA = 0.25 s` y subpaso fijo `1/120 s`, sin consultar el reloj del sistema? [Completeness, Constitución §IV; spec.md §FR-018; contracts/core_simulation_contracts.md §2]
- [ ] CHK018 - ¿Se definen criterios de aceptación medibles de equivalencia de resultados entre `30 FPS` y `144 FPS` para el agrupado por lotes, la promoción de paralaje y el reciclaje, incluyendo el tratamiento explícito de picos de `delta`? [Measurability, Constitución §IV; spec.md §Edge Cases/§SC-002]
- [ ] CHK019 - ¿Se especifica que estos mecanismos son estado volátil exclusivo de incursión activa, que NO se ejecutan en progreso offline, y existe un requisito/tarea de test que demuestre «0 ejecuciones» durante la simulación offline? [Completeness, Constitución §IV; spec.md §FR-018/§SC-008]
- [ ] CHK020 - ¿Los requisitos definen de forma verificable el congelamiento exacto en Pausa y Retirada orbital (posición/velocidad, ascenso/caída, audio, paralaje) y la reanudación desde el punto exacto, sin estados residuales filtrados? [Clarity, Constitución §IV; spec.md §FR-008/§FR-016]
- [ ] CHK021 - ¿Se documenta que la protección contra retroceso de reloj y `MAX_OFFLINE_SECONDS` no aplica a mecánicas offline porque estas están excluidas, evitando contradicción con el Principio IV? [Consistency, Constitución §IV; spec.md §FR-018]

## Persistencia, Integridad y Compatibilidad (Principio V)

- [ ] CHK022 - ¿Se especifica que el estado de residuales y paralaje se deriva exclusivamente de `scale_level` persistido, sin nuevos campos de guardado, sin cambio de `schema_version` y sin migración (`FR-011`)? [Completeness, Constitución §V; spec.md §FR-011; contracts/facade_and_presentation_contracts.md §4]
- [ ] CHK023 - ¿Se define la separación entre estado volátil nuevo (`origin_scale_tier`, `is_residual`, `residual_visual_ratio`, `PURGED`, `ParallaxHierarchy`) y datos persistidos, y se prohíbe que los nuevos campos se serialicen en el sobre JSON canónico? [Clarity, Constitución §V; data-model.md §1/§7; contracts/core_simulation_contracts.md §1]
- [ ] CHK024 - ¿Existe un requisito o test de no-regresión que garantice que los guardados actuales siguen validando `checksum_sha256` y que el round-trip determinista (mismos bytes/SHA-256) permanece inalterado tras 009? [Coverage, Constitución §V; spec.md §FR-011; quickstart.md]
- [ ] CHK025 - ¿Se documenta que ningún requisito de esta feature escribe en `user://settings.cfg` ni introduce datos dependientes del dispositivo en `user://saves/`? [Consistency, Constitución §V; contracts/facade_and_presentation_contracts.md §1]

## Aislamiento de Plataforma (Principio VI)

- [ ] CHK026 - ¿Se especifica que ninguna clase de `src/core/simulation/` ni de `src/ui/incursion/` referencia símbolos de `Steam`/`GodotSteam` y que toda dependencia de plataforma pasa por `PlatformService`? [Completeness, Constitución §VI; plan.md §Constitution Check]
- [ ] CHK027 - ¿El plan incluye como criterio de verificación que la suite GUT completa y la validación de cobertura pasan en headless bajo `MockPlatformBackend`, sin cliente ni extensión Steam? [Coverage, Constitución §VI; plan.md §Constitution Check/Testing Strategy]

## Higiene Git, Godot y CI/CD (Principio VII)

- [ ] CHK028 - ¿La rama declarada en el plan (`sprint-2/009-parallax-multi-scale-ecosystem`) es consistente con la rama del spec (`009-parallax-multi-scale-ecosystem`) y con la regla de la Constitución §VII de implementar directamente sobre la rama activa del spec (o sub-rama opcional `feature/us-XX`), o se justifica la excepción? [Conflict, Constitución §VII; plan.md encabezado; spec.md encabezado]
- [ ] CHK029 - ¿Se documenta que las modificaciones a `project.godot`, `Main.tscn` y `export_presets.cfg` quedan excluidas de esta feature (la nueva capa se cablea en la sub-escena aislada `IncursionZone1.tscn`), cumpliendo la regla «un solo dueño por PR»? [Clarity, Constitución §VII; plan.md §Constitution Check]
- [ ] CHK030 - ¿Se especifican los commits atómicos con Conventional Commits y alcance de US/tarea (`feat(us-XX)`, `test(us-XX)`), y la inclusión de `.uid` en el mismo commit que cada archivo nuevo? [Completeness, Constitución §VII; plan.md §Constitution Check]
- [ ] CHK031 - ¿Se documenta el gate de CI (Godot 4.4.1-stable headless + GUT completo + cobertura 100% core + `gdlint` + `gdformat --check`) y la Four-Eyes Review como condiciones de merge, con los comandos concretos referenciados en `quickstart.md`? [Traceability, Constitución §VII; plan.md §Testing Strategy; quickstart.md]

## Consistencia, Ambigüedades y Cobertura Transversal

- [ ] CHK032 - ¿Los factores de profundidad heredados en Asunciones (`cielo 0`, `horizonte lejano 0.45`, `plano medio 0.22`, `suelo 1:1`) son consistentes con FR-012 («más lenta en los planos lejanos») y con la garantía del contrato `far < mid < near < 1.0`? Actualmente 0.45 (horizonte) > 0.22 (plano medio) contradice el orden esperado. [Conflict, Constitución §II/§III; spec.md §Assumptions; contracts/core_simulation_contracts.md §3]
- [ ] CHK033 - ¿Se define numéricamente «sin cortes ni costuras visibles» y «transición visual limpia sincronizada con el encuadre de cámara», o existe un criterio medible sustituto para aceptar FR-012/FR-016/SC-007? [Ambiguity, Constitución §III; spec.md §FR-012/§FR-016/§SC-007]
- [ ] CHK034 - ¿El criterio de rendimiento «tiempo de cuadro sostenido ≤ 16,67 ms con caída ≤ 10% respecto a la misma incursión sin residuales» define método de medición, duración, plataforma/hardware de referencia y tolerancia, para que sea objetivamente verificable? [Measurability, Constitución §III/§IV; spec.md §FR-002/§SC-002]
- [ ] CHK035 - ¿Los defaults configurables de lote y tope (`batch_size ≤ 8`, `max_simultaneous` heredado `4`/`5`) están fijados como requisito/shall con valores por defecto concretos y límites válidos para Escalas 1–4 y Zonas 1–2? [Clarity, Constitución §III; spec.md §FR-002; contracts/core_simulation_contracts.md §2]
- [ ] CHK036 - ¿Se cubren en requisitos los escenarios de estado vacío y límite: primera incursión en Escala 1 sin residuales, arranque directo en Escala ≥ 2, salto directo `1→3` (y superiores), retiro de todos los slots decorativos al promover, y reinicio por Prestigio/Cosecha Total? [Coverage, Constitución §III/§IV; spec.md §Edge Cases/§FR-009/§FR-010]
- [ ] CHK037 - ¿Existe una matriz de trazabilidad que vincule cada FR/SC con los contratos de dominio/fachada y los tests GUT planificados, de modo que toda obligación constitucional tenga un artefacto y una prueba asociados? [Traceability, Gap; plan.md §Testing Strategy; contracts/]
- [ ] CHK038 - ¿El `plan.md` documenta que las dos «notas de calibración» abiertas (ratio de peso y factores exactos de paralaje) se resolverán antes de `/speckit-tasks`/implementación, o deben promoverse a requisitos cerrados para no dejar el cumplimiento constitucional condicionado? [Assumption, Constitución §Gobernanza; plan.md §Complexity Tracking]

## Notes

- Marcar `[x]` solo tras revisar y confirmar que el criterio de calidad del requisito se satisface.
- Mantener sin marcar los ítems que requieran aclaración, corrección o evaluación del revisor.
- `/speckit-implement` lee el estado de los checkboxes como gate y no debe modificar los marcadores.
- `checklists/requirements.md` tiene un ciclo de vida separado mantenido por `/speckit-specify` y `/speckit-clarify`.
- Añadir comentarios o hallazgos en línea; enlazar a recursos o documentación relevante.
- Los ítems están numerados secuencialmente para referencia rápida.
- No existe todavía `tasks.md` para esta feature; los ítems relativos a tareas/pruebas evalúan lo declarado en `plan.md`, `contracts/` y `quickstart.md`.
