# Constitution Compliance & Requirements Quality Checklist: Deriva Inercial por Tilt y Penalización de Succión por Peso (006b)

**Purpose**: Validar la calidad, completitud, consistencia, medibilidad y el alineamiento de los requisitos de `spec.md` (y su diseño en `plan.md`, `data-model.md` y `contracts/`) con los Principios I–VII y gates de `.specify/memory/constitution.md` (`v1.1.0`).
**Created**: 2026-12-17
**Feature**: [spec.md](../spec.md)

**Note**: Checklist personalizada generada por `/speckit-checklist` a partir del contexto de la feature (spec, plan, data-model y contracts).
**Review Ownership**: Artefacto de revisión de calidad de requisitos propiedad del revisor. Marca un ítem `[x]` solo cuando el revisor determine que el criterio de calidad de requisitos se cumple.
**Marker Semantics**: `[x]` significa que el criterio fue revisado y satisfecho en cuanto a calidad de requisitos. No significa que la implementación esté completa.

## I. Pureza del Núcleo y Separación de Capas (Principio I)

- [ ] CHK001 ¿El spec/plan declara que deriva, sustentación, sobreimpulso y penalización residen en `src/core/` como dominio puro `RefCounted`, sin dependencia de `Node`/`SceneTree`/`Autoload`? [Completeness, Plan §Constitution Check, Spec §FR-017]
- [ ] CHK002 ¿El plan identifica explícitamente las clases puras nuevas/modificadas (`UfoDriftState`, `SuctionPenalty`, `UfoFlightState`, `AbductionLoopController`, `IncursionSession`) y confirma que no se alteran escenas `.tscn` ni firmas de `GameSession`? [Clarity, Plan §Project Structure, §Scale/Scope]
- [ ] CHK003 ¿Se especifica que la entrada (mouse/teclado) y la salida visual pasan por la fachada `GameSession` sin acoplar la UI al dominio, y que el haz lee `flight_state.position` (incluida la deriva)? [Consistency, Plan §Architecture & Testing Strategy, contracts §3/§5]
- [ ] CHK004 ¿Los requisitos excluyen el uso de `Input`/`Time`/`Node` dentro de `src/core/` y dejan el paso temporal solo como `delta` inyectado? [Consistency, Spec §FR-009, Constitution §I]

## II. Tipado Estricto y Desacoplamiento (Principio II)

- [ ] CHK005 ¿El plan fija como restricción obligatoria el stack Godot `4.4.1`, GDScript estrictamente tipado, warnings de tipado a error y `gdlint`/`gdformat --check` limpios y `--warnings-as-error`? [Completeness, Plan §Technical Context, Constitution §II]
- [ ] CHK006 ¿Los contratos de dominio (secciones 1–4) especifican tipos explícitos (`float`, `Vector2`, `BigNumber`, `bool`) y colecciones tipadas sin `Variant` implícito? [Clarity, contracts §1–§4, data-model §1–§2]
- [ ] CHK007 ¿Los artefactos de diseño prohíben el acoplamiento por rutas frágiles de nodos (`get_node("../...")`)? [Consistency, Constitution §II, Plan §Constraints]
- [ ] CHK008 ¿La comunicación UI↔dominio se define mediante lectura de estado/señales tipadas en lugar de mutación directa, sin nuevas firmas ni signals? [Completeness, contracts §5]
- [ ] CHK009 ¿El dominio de penalización usa `BigNumber.div`/`from_non_negative` con retorno controlado ante divisor cero, sin exponer `Variant`? [Clarity, data-model §2, contracts §2]

## III. Precisión Matemática, TDD y Cobertura (Principio III)

- [ ] CHK010 ¿El spec/plan exige el 100% de cobertura de tests unitarios GUT en `src/core/` para el dominio nuevo/modificado? [Completeness, Plan §Testing, Constitution §III]
- [ ] CHK011 ¿La FR-012/FR-016 y el contrato de saneo definen el tratamiento determinista de `NaN`/`INF`/negativos y potencia `≤0` sin propagación silenciosa? [Completeness, Spec §FR-012, §FR-016, contracts §7]
- [ ] CHK012 ¿Los umbrales numéricos clave están cuantificados de forma medible: topes `5%`/`10%`, ángulo `10°`, saturación `±0.35 rad`, umbrales `25%`/`5%`, delta `0.25 s` y asentamiento `<0.35 s`? [Measurability, Spec §FR-002, §FR-003, §FR-005, §FR-007]
- [ ] CHK013 ¿La curva de penalización `90%×ratio` con cota `[0, 90%]`, `ratio ≤ 0.10` ⇒ `≤9%` y suelo `10%` en `ratio = 1.0` está cuantificada y es objetivamente verificable? [Measurability, Spec §FR-010, §FR-011, §SC-004]
- [ ] CHK014 ¿El plan/data-model fijan constantes de tuning de la deriva (`ζ = 0.6`, `ωₙ = 20`) o criterios verificables que hagan determinista el comportamiento? [Clarity, Plan §Technical Decisions 3–5, data-model §1]
- [ ] CHK015 ¿La cota de sobreimpulso (`≤20%`), los topes exactos (`5%`/`10%`) y el mecanismo de clamp por eje (sin re-inyección de energía) son objetivamente verificables? [Measurability, Spec §SC-002, data-model §1]
- [ ] CHK016 ¿El plan describe la estrategia TDD (Red→Green→Refactor) y el criterio de verificación de cobertura (`verify_core_coverage.gd`)? [Completeness, Plan §Architecture & Testing Strategy, Constitution §III]
- [ ] CHK017 ¿El ratio canónico `weight_ratio / max_weight_capacity` y la sustitución de `resistance_factor` están declarados como decisión trazable y coherente con SB-002? [Traceability, Plan §Technical Decisions 1–2, Spec §SB-002]

## IV. Determinismo Temporal (Principio IV)

- [ ] CHK018 ¿La FR-009 exige que deriva, sustentación, sobreimpulso y amortiguado dependan solo del `delta` inyectado (sin reloj del sistema) y acotado a `0.25 s` por cuadro? [Clarity, Spec §FR-009]
- [ ] CHK019 ¿El spec cuantifica la equivalencia entre tasas de fotogramas (`30` vs `144 FPS`) con una tolerancia medible (`<2%` del ancho visible)? [Measurability, Spec §SC-003]
- [ ] CHK020 ¿El plan justifica la integración por forma cerrada de 2º orden para garantizar la independencia de FPS de la deriva? [Consistency, Plan §Technical Decisions 3–4, data-model §1]
- [ ] CHK021 ¿Se cubre `frame spikes`/`alt-tab` como caso borde con tope de delta? [Coverage, Spec §Edge Cases, Plan §Constraints]
- [ ] CHK022 ¿Se declara que estas mecánicas no se ejecutan en progreso offline ni fuera de una incursión activa? [Completeness, Spec §FR-017, Plan §Technical Context]

## V. Persistencia y Plataforma (Principios V y VI)

- [ ] CHK023 ¿El plan declara impacto nulo sobre `GameState`/`schema_version`/serialización/checksum, justifica el estado efímero por incursión y descarta campos nuevos o migración? [Consistency, Plan §Constitution Check, Spec §FR-017, §Assumptions]
- [ ] CHK024 ¿Se documenta la ausencia de acoplamiento a Steamworks y la ejecutabilidad headless de la suite completa? [Completeness, Plan §Constitution Check, Constitution §VI]

## VI. Higiene Git/Godot y CI (Principio VII)

- [ ] CHK025 ¿El plan exige el commit emparejado de cada `.uid` junto a su `.gd`/`.tscn` y commits atómicos Conventional Commits? [Completeness, Plan §Constitution Check, Constitution §VII]
- [ ] CHK026 ¿Se identifica la rama activa (`develop/sprint-2-006b`) y la política de no tocar `project.godot`/`Main.tscn` sin PR dedicado? [Traceability, Plan header, Constitution §VII]
- [ ] CHK027 ¿El plan declara los gates de CI (GUT headless + `gdlint` + `gdformat --check`)? [Completeness, Plan §Testing, Constitution §VII]

## VII. Cobertura de Escenarios y Casos Borde

- [ ] CHK028 ¿Se cubre la trayectoria recta sin deriva por debajo de `umbral_deriva` (FR-001) y la doble compuerta velocidad+ángulo (FR-002)? [Coverage, Spec §US1, §FR-001, §FR-002]
- [ ] CHK029 ¿Se define la deriva lateral proporcional con tope exacto `5%` del ancho visible y la sustentación `∝ sin(inclinación)` con techo `10%` de la franja, saturando en `±0.35 rad`? [Clarity, Spec §FR-003, §FR-005]
- [ ] CHK030 ¿Se cubre la inversión brusca a velocidad máxima con sobreimpulso `≤20%` del desplazamiento objetivo y sin atravesar los límites del espacio aéreo? [Coverage, Spec §FR-004, §Edge Cases]
- [ ] CHK031 ¿Se define el acompañamiento continuo de la base del haz y su anillo de contacto durante la deriva, sin desincronización ni pérdida de contacto? [Clarity, Spec §FR-006, contracts §3]
- [ ] CHK032 ¿Se cubre el amortiguado completo `<0.35 s` al caer bajo `umbral_reposo`, sin oscilación pendular sostenida? [Coverage, Spec §FR-007, §Edge Cases]
- [ ] CHK033 ¿Se distinguen sin ambigüedad Pausa (congelar), Retirada orbital (anular deriva instantánea + congelar lateral + nivelar) y nueva incursión (reset a `0`), incluida la Pausa en plena Retirada? [Coverage, Spec §FR-008, §Edge Cases]
- [ ] CHK034 ¿Se cubren las fronteras exactas de penalización (`ratio ≤ 0.10` → `≤9%`, `ratio = 1.0` → `10%`, `ratio > 1.0` → sobrecarga) y la preservación del umbral binario (SB-003)? [Coverage, Spec §FR-011, §FR-012, §Edge Cases, data-model §2]
- [ ] CHK035 ¿Se cubre la penalización individual de múltiples entidades simultáneas, permitiendo que las ligeras adelanten a las pesadas sin bloquear el haz? [Coverage, Spec §FR-013, §US2.4]
- [ ] CHK036 ¿Se cubre la caída por gravedad al abandonar el área activa de succión (apagar rayo / salir de alcance / aborto / agotamiento) y la congelación de la posición aérea en Pausa? [Coverage, Spec §FR-015, §Edge Cases]
- [ ] CHK037 ¿Se cubre el recálculo del ratio al cambiar la potencia de succión o el nivel de escala (FR-014) y el saneo de potencia `≤0`/no finita (FR-012)? [Coverage, Spec §FR-014, §FR-012, §Edge Cases]

## VIII. Ambigüedades, Conflictos y Supuestos

- [ ] CHK038 ¿La terminología «potencia de succión» de FR-012 es consistente con la definición canónica del plan (`max_weight_capacity` en lugar de `suction_power`) y con `weight_ratio` como peso efectivo? [Consistency, Spec §FR-012, Plan §Technical Decisions 1]
- [ ] CHK039 ¿La definición de «velocidad horizontal máxima vigente» aclara si incluye el `speed_multiplier` temporal de abducción (`0.40`)? [Ambiguity, Spec §FR-002, Plan §Technical Decisions 7]
- [ ] CHK040 ¿Se define de forma medible «desplazamiento objetivo» para la cota de sobreimpulso `≤20%`? [Ambiguity, Spec §FR-004, §SC-002]
- [x] CHK041 ¿Se aclara si «límites laterales del espacio aéreo jugable» (FR-004) es consistente con `horizontal_bounded = false` de Zona 1 heredado de `006a`? [Conflict, Spec §FR-004, Plan §Scope Control] — *Resuelto (2026-12-17): FR-004/SC-002/US1-esc3/edge reescritos sin «límites laterales»; la deriva se acota por `5%` del ancho visible y la vertical por la franja, con eje horizontal ilimitado heredado de `002`/`006a`.*
- [ ] CHK042 ¿La definición de «ancho visible» (`1920×framing_scale`) y «franja aérea» (`max_y−min_y`) está documentada y trazable a su fuente de inyección? [Clarity, Plan §Technical Decisions 6, data-model §1]
- [x] CHK043 ¿El supuesto «sin bloquearse ni superponerse» en entidades simultáneas está acotado o declarado fuera de alcance? [Coverage, Spec §US2.4, §Edge Cases] — *Resuelto (2026-12-17): suavizado a «sin bloquear el flujo del haz» (penalización individual); la no-superposición visual queda fuera de esta iteración.*
- [ ] CHK044 ¿Los supuestos heredados (variante Grande `5.6.2`, chatarra `1.8x–2.5x`, Aborto `4.3.3` como contrato futuro neutro) están documentados sin contradecir el alcance? [Assumption, Spec §Assumptions, §SB-001]
- [ ] CHK045 ¿El alcance excluye explícitamente lo fuera de esta iteración (`SB-001`/`SB-002`/`SB-003`) y los criterios `SC-001`..`SC-007` son medibles y rastreables a las FR? [Completeness/Traceability, Spec §SB-001–§SB-003, §Success Criteria]

## Notes

- Marca ítems `[x]` solo tras revisión que confirme que el criterio de calidad de requisitos se satisface
- Deja sin marcar los ítems que aún requieran aclaración, corrección o evaluación del revisor
- `/speckit-implement` lee el estado de los checkboxes como gate y no debe modificar los marcadores
- `checklists/requirements.md` tiene un ciclo de vida propio mantenido por `/speckit-specify` y `/speckit-clarify`
- Añade hallazgos o comentarios en línea y enlaza recursos relevantes
- Ítems numerados secuencialmente (`CHK001`–`CHK045`) para referencia rápida
