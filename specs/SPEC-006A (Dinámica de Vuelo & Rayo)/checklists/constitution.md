# Constitution Compliance & Requirements Quality Checklist: Dinámica de Vuelo & Rayo (SPEC-006A)

**Purpose**: Validar la calidad, completitud, consistencia y medibilidad de los requisitos de `spec.md` y su alineamiento con los Principios I–VII y gates de `.specify/memory/constitution.md`.
**Created**: 2026-12-15
**Feature**: [spec.md](../spec.md)

**Note**: Checklist personalizada generada por `/speckit-checklist` a partir del contexto de la feature (spec, plan, data-model y contracts).
**Review Ownership**: Artefacto de revisión de calidad de requisitos propiedad del revisor. Marca un ítem `[x]` solo cuando el revisor determine que el criterio de calidad de requisitos se cumple.
**Marker Semantics**: `[x]` significa que el criterio fue revisado y satisfecho en cuanto a calidad de requisitos. No significa que la implementación esté completa.

## I. Pureza del Núcleo y Separación de Capas (Principio I)

- [x] CHK001 ¿El spec/plan declara que toda la lógica de vuelo, inclinación y péndulo del haz reside en `src/core/` como dominio puro `RefCounted`, sin dependencia de `Node`/`SceneTree`/`Autoload`? [Completeness, Spec §Clarifications, Plan §Constitution Check]
- [x] CHK002 ¿El plan identifica explícitamente las clases puras afectadas (`BeamPendulumState`, `UfoFlightState`, `TractorBeamState`, `IncursionSession`) y confirma que no se alteran escenas `.tscn`? [Clarity, Plan §Project Structure]
- [x] CHK003 ¿Se especifica que la entrada (mouse/teclado) y la salida visual pasan por la fachada `GameSession` sin acoplar la UI al dominio? [Consistency, Plan §Architecture & Testing Strategy, contracts §3]
- [x] CHK004 ¿Los requisitos excluyen el uso de `Input`/`Time`/`Node` dentro de `src/core/` y dejan el paso temporal solo como `delta` inyectado? [Consistency, Spec §FR-015, Constitution §I]

## II. Tipado Estricto y Desacoplamiento (Principio II)

- [x] CHK005 ¿El plan fija como restricción obligatoria el stack Godot `4.4.1`, GDScript estrictamente tipado, warnings de tipado a error y `gdlint`/`gdformat --check` limpios? [Completeness, Plan §Technical Context, Constitution §II]
- [x] CHK006 ¿Los contratos de dominio especifican tipos explícitos y colecciones tipadas (`Array[StringName]`, etc.) sin `Variant` implícito? [Clarity, contracts §1, data-model §1]
- [x] CHK007 ¿Los artefactos de diseño prohíben el acoplamiento por rutas frágiles de nodos (`get_node("../...")`)? [Consistency, Constitution §II, Plan §Constraints]
- [x] CHK008 ¿Se define la comunicación UI↔dominio mediante lectura de estado/señales tipadas en lugar de mutación directa? [Completeness, contracts §3]

## III. Precisión Matemática, TDD y Cobertura (Principio III)

- [x] CHK009 ¿El spec/plan exige el 100% de cobertura de tests unitarios GUT en `src/core/` para el dominio nuevo/modificado? [Completeness, Plan §Testing, Constitution §III]
- [x] CHK010 ¿La FR-014 define el saneo determinista de entradas inválidas (`NaN`/`INF`/escala `≤0`) sin propagación silenciosa? [Completeness, Spec §FR-014, contracts §6]
- [x] CHK011 ¿Los umbrales numéricos clave (zona muerta `2→64 px`, retoma `4.5 px`, delta `0.25 s`, casco `±0.35 rad`, haz `±0.18 rad`) están cuantificados de forma medible? [Measurability, Spec §FR-003, §FR-005, §FR-008, §FR-011, §FR-015]
- [x] CHK012 ¿Se fijan valores por defecto concretos del péndulo (ζ, ωₙ) o criterios verificables que hagan determinista el comportamiento? [Clarity, Plan §Technical Decisions, data-model §1]
- [x] CHK013 ¿La cota de sobreimpulso (`≤20%` del ángulo objetivo acoplado y siempre dentro de `±0.18 rad`) es objetivamente verificable? [Measurability, Spec §FR-010, §SC-006]
- [x] CHK014 ¿El plan describe la estrategia TDD (Red→Green→Refactor) y el criterio de verificación de cobertura? [Completeness, Plan §Architecture & Testing Strategy, Constitution §III]

## IV. Determinismo Temporal (Principio IV)

- [x] CHK015 ¿La FR-015 exige que el cálculo dependa solo del `delta` inyectado (sin reloj del sistema) y acotado a `0.25 s` por cuadro? [Clarity, Spec §FR-015]
- [x] CHK016 ¿El spec cuantifica la equivalencia entre tasas de fotogramas (30 vs 144 FPS) con una tolerancia medible? [Measurability, Spec §SC-001, §SC-007]
- [x] CHK017 ¿El plan justifica un método de integración (forma cerrada) que garantice la independencia de FPS del péndulo? [Consistency, Plan §Technical Decisions, data-model §1]
- [x] CHK018 ¿Se cubre `alt-tab`/picos de cuadro como caso borde con tope de delta? [Coverage, Spec §Edge Cases]

## V. Persistencia y Plataforma (Principios V y VI)

- [x] CHK019 ¿El plan declara el impacto nulo sobre `GameState`/`schema_version`/serialización y justifica el estado efímero por incursión? [Consistency, Plan §Constitution Check, Spec §Assumptions]
- [x] CHK020 ¿Se documenta la ausencia de acoplamiento a Steamworks y la ejecutabilidad headless de la suite? [Completeness, Plan §Constitution Check, Constitution §VI]

## VI. Higiene Git/Godot y CI (Principio VII)

- [x] CHK021 ¿El plan exige el commit emparejado de cada `.uid` junto a su `.gd`/`.tscn` y commits atómicos Conventional Commits? [Completeness, Plan §Constitution Check, Constitution §VII]
- [x] CHK022 ¿Se identifica la rama activa del spec y la política de no tocar `project.godot`/`Main.tscn` sin PR dedicado? [Traceability, Plan header, Constitution §VII]
- [x] CHK023 ¿El plan declara los gates de CI (GUT headless + `gdlint` + `gdformat --check`)? [Completeness, Constitution §VII, Plan §Testing]

## VII. Cobertura de Escenarios y Casos Borde

- [x] CHK024 ¿Se cubre el escenario primario de desplazamiento con mouse y teclado alimentando la misma tubería física? [Coverage, Spec §US1, §FR-001, §FR-005]
- [x] CHK025 ¿Se define el comportamiento al soltar teclas (desacelerar sin regresar al cursor) y al retomar el mouse por encima de `4.5 px`? [Clarity, Spec §FR-005]
- [x] CHK026 ¿Se cubren las entradas opuestas simultáneas y el movimiento diagonal normalizado? [Coverage, Spec §Edge Cases]
- [x] CHK027 ¿Se define la proyección pantalla→mundo con zoom/escala y la invariancia del tiempo de cruce? [Clarity, Spec §FR-006, §SC-003]
- [x] CHK028 ¿Se distinguen sin ambigüedad los estados de Pausa (congelar), Retirada orbital (nivelar a 0°, velocidad 0) y nueva incursión (reset)? [Coverage, Spec §FR-007, §FR-013, §SC-008]
- [x] CHK029 ¿Se cubre el acople del haz a la inclinación (`×0.5`, tope `±0.18 rad`) y su inercia pendular amortiguada? [Coverage, Spec §US2, §FR-009, §FR-010]
- [x] CHK030 ¿Se define la sombra vertical bajo el OVNI y el anillo de contacto en la intersección del eje inclinado con el suelo? [Clarity, Spec §FR-012, §SC-005]
- [x] CHK031 ¿Se especifica el acotado estricto de la inclinación del casco a `±0.35 rad` y su respuesta ante inversiones bruscas? [Clarity, Spec §FR-008, §FR-011]

## VIII. Ambigüedades, Conflictos y Supuestos

- [x] CHK032 ¿La definición de «zona muerta suave» (`0` a `2 px`, rampa hasta `64 px`) es consistente entre FR-003, FR-004 y los escenarios de aceptación? [Consistency, Spec §FR-003, §FR-004, §US1]
- [x] CHK033 ¿La semántica de «congelar» en Pausa es uniforme en FR-007, FR-013, SC-002 y SC-008? [Consistency, Spec §FR-007, §FR-013, §SC-002, §SC-008]
- [x] CHK034 ¿El supuesto de suelo horizontal continuo está documentado y acotado al cálculo de franja y punto de contacto? [Assumption, Spec §Assumptions]
- [x] CHK035 ¿Los valores de inclinación heredados de `002` (`±0.35` / `±0.18` / acople `0.5`) están declarados sin contradecir los nuevos límites? [Assumption, Spec §Assumptions, §Clarifications]
- [x] CHK036 ¿El alcance excluye explícitamente las historias/features fuera de esta iteración (`SB-001`/`SB-002`)? [Completeness, Spec §SB-001, §SB-002]
- [x] CHK037 ¿Los criterios de éxito (`SC-001`..`SC-008`) son medibles y rastreables a los requisitos funcionales? [Traceability, Spec §Success Criteria]
- [x] CHK038 ¿El estado del spec y los artefactos de diseño son coherentes con la checklist de requisitos aprobada? [Traceability, Spec header, checklists/requirements.md]

## Notes

- Marca ítems `[x]` solo tras revisión que confirme que el criterio de calidad de requisitos se satisface
- Deja sin marcar los ítems que aún requieran aclaración, corrección o evaluación del revisor
- `/speckit-implement` lee el estado de los checkboxes como gate y no debe modificar los marcadores
- `checklists/requirements.md` tiene un ciclo de vida propio mantenido por `/speckit-specify` y `/speckit-clarify`
- Añade hallazgos o comentarios en línea y enlaza recursos relevantes
- Ítems numerados secuencialmente (`CHK001`–`CHK038`) para referencia rápida
