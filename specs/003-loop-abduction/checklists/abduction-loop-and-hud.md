# Abduction Loop & Base HUD Checklist: Loop de Abducción Orgánica y HUD Base de Incursión

**Purpose**: Validar la calidad, completitud, claridad, consistencia y trazabilidad de los requisitos funcionales y técnicos de abducción orgánica, polifonía audiovisual, procesamiento en compuerta y HUD base antes de generar tareas e implementar.
**Created**: 2026-12-09
**Feature**: [spec.md](./../spec.md) · [plan.md](./../plan.md) · [data-model.md](./../data-model.md) · [abduction-loop-and-hud-contract.md](./../contracts/abduction-loop-and-hud-contract.md)

**Note**: Este checklist personalizado fue generado por `/speckit-checklist` basado en el contexto de la feature y sus requisitos.
**Review Ownership**: Este checklist es un artefacto de revisión de calidad de requisitos propiedad del revisor. Marca un ítem como `[x]` únicamente cuando el revisor determine que el criterio de calidad del requisito está satisfecho.
**Marker Semantics**: `[x]` significa que el criterio fue revisado y aprobado en cuanto a la calidad del requisito. No significa que la implementación esté completa.

## Completitud y Claridad de Detección, Elevación y Sobrecarga (US 3.1.1)

- [x] CHK001 ¿Están definidos de forma inequívoca los criterios de ingreso al volumen efectivo del haz (columna OBB heredada de `SPEC-002`) y la condición exacta que suspende la patrulla terrestre autónoma? [Clarity, Spec §FR-001, Spec §FR-002]
- [x] CHK002 ¿Está cuantificado el piso mínimo efectivo de succión (`min_suction_effectiveness = 0.20`) dentro del haz y aclarado que aplica a cualquier altitud válida del OVNI en la Franja Aérea Segura? [Measurability, Spec §FR-002, Spec §Clarifications, Research §1]
- [x] CHK003 ¿Está definida sin ambigüedades la frontera exacta entre entidad abducible (`weight_ratio <= 1.0`) y sobrecarga (`weight_ratio > 1.0`), incluyendo la coexistencia simultánea de presas válidas y pesadas en el mismo haz? [Clarity, Spec §FR-003, Spec §Edge Cases]
- [x] CHK004 ¿Queda explícitamente especificado que las entidades inorgánicas (Chatarra) son completamente inmunes a la detección, elevación, sobrecarga y acreditación de Biomasa en esta iteración? [Completeness, Spec §FR-004, Data Model §1.1]
- [x] CHK005 ¿Están enumerados todos los disparadores de transición a caída libre (apagado del haz, agotamiento de Antimateria, Integridad `0` o salida lateral del volumen efectivo) y los requisitos de aterrizaje limpio en `ground_y` sin otorgar Biomasa? [Completeness, Spec §FR-005, Data Model §1.2]

## Completitud y Claridad Audiovisual y Polifonía (US 3.1.2)

- [x] CHK006 ¿Están cuantificados los parámetros de la animación de pánico aérea (rango angular pendular `-15°` a `+15°` y estiramiento vertical) y el restablecimiento completo de escala/rotación al tocar el suelo? [Measurability, Spec §FR-006, Contract §3.2]
- [x] CHK007 ¿Están especificados el umbral mínimo de despegue (`10 píxeles` sobre `ground_y`), el mapeo por categoría de especie y el rango aleatorio de variación de tono (`0.9x–1.15x`) para vocalizaciones de pánico? [Clarity, Spec §FR-007, Data Model §1.4]
- [x] CHK008 ¿Está definida sin ambigüedades la política *drop-new* para el límite estricto de `<= 3` voces vocales simultáneas ante ráfagas de `8+` entidades en `< 0.25 s`? [Clarity, Spec §FR-007, Spec §Clarifications, Research §3]
- [x] CHK009 ¿Son consistentes los requisitos de congelamiento de movimiento, oscilación visual y silenciamiento inmediato de voces activas al entrar en estado `Pausado`, liberar una presa o procesarla en compuerta? [Consistency, Spec §FR-008, Contract §1.2]

## Completitud y Claridad de Compuerta, Biomasa y HUD Base (US 3.1.3)

- [x] CHK010 ¿Está formalmente especificada la fórmula de recompensa (`BiomasaBase * MultiplicadorTamaño * MultiplicadorMetabolismo`) en aritmética `BigNumber` no negativa con valor base `1.0` de Metabolismo y retiro compatible con pool? [Completeness, Spec §FR-009, Data Model §1.3]
- [x] CHK011 ¿Están definidos todos los detalles de formato para el popup flotante `+` y el acumulador de Biomasa del HUD (`BigNumber.format_display()`: estándar `< 1.000.000` y científico compacto `X.XXeY` desde `10^6`)? [Measurability, Spec §FR-010, Spec §FR-011, Research §4]
- [x] CHK012 ¿Están cuantificados los requisitos de retroalimentación en compuerta: duración del micro-impulso del casco (`< 0.12 s`), escalado de intensidad para `size_multiplier >= 2.0`, paleta de partículas (`Modo Gore Satírico` rojo vs `#39FF14`) y tope de polifonía en `SFX` para licuadora? [Measurability, Spec §FR-010, Spec §Edge Cases, Research §3]
- [x] CHK013 ¿Queda claramente especificado qué indicadores integran el HUD base de incursión (`Zona`, `Antimateria`, `Integridad`, `Biomasa` iniciando en `0` y `Racha` visible únicamente cuando `racha >= 1`), junto con las reglas de reinicio a `0` de la racha? [Clarity, Spec §FR-011, Spec §Clarifications, Contract §3.1]

## Determinismo, Casos Borde y Fronteras de Alcance

- [x] CHK014 ¿Están especificados los requisitos de acotamiento de `delta` (`SimulationEngine.MAX_FRAME_DELTA`) y consistencia de trayectorias entre `30 FPS`, `144 FPS` y *frame spikes* para garantizar `0` penetraciones del suelo y `0` capturas omitidas en compuerta? [Non-Functional, Spec §FR-012, Spec §SC-005, Research §2]
- [x] CHK015 ¿Están claramente acotadas las exclusiones de alcance (`SB-001`, `SB-002`: mejoras de Nave Nodriza, decaimiento de racha US 4.1.4, `Swarm Pooling` US 3.3.2, recolección de Chatarra, menú completo de Pausa, auto-fire US 5.3.1, Zona 2+) frente a los contratos parametrizados? [Scope, Spec §SB-001, Spec §SB-002, Spec §Assumptions]

## Alineación Arquitectónica y Constitucional

- [x] CHK016 ¿Garantizan los artefactos de diseño que toda clase nueva o modificada en `src/core/simulation/` hereda únicamente de `RefCounted` sin dependencias a `Node`, `Area2D`, `SceneTree`, `Input` o Autoloads, manteniendo `Resource` estáticos `.tres` aislados en `src/data/`? [Constitution §I, Plan §Constitution Check]
- [x] CHK017 ¿Están definidos el tipado estático estricto, las Signals tipadas en `GameSession`, el aislamiento de `IncursionHud.tscn` con `%UniqueName` + `@onready`, la cobertura `100%` en `src/core/` y el emparejamiento de archivos `.uid`? [Constitution §II, Constitution §III, Constitution §VII, Contract §1-3]

## Notes

- Marca ítems como `[x]` únicamente después de confirmar que el criterio de calidad del requisito está satisfecho.
- Deja ítems sin marcar cuando aún requieran clarificación, corrección o evaluación del revisor.
- `/speckit-implement` lee el estado de los checkboxes del checklist como gate y no debe modificar los marcadores.
- `checklists/requirements.md` mantiene un ciclo de vida separado gestionado por `/speckit-specify` y `/speckit-clarify`.
