# Flight & Tractor Beam Checklist: Desplazamiento del OVNI y Proyección del Rayo Tractor

**Purpose**: Validar la calidad, completitud, claridad, consistencia y trazabilidad de los requisitos funcionales y técnicos de vuelo 2D y rayo tractor antes de generar tareas e implementar.
**Created**: 2026-12-08
**Feature**: [spec.md](./../spec.md) · [plan.md](./../plan.md) · [data-model.md](./../data-model.md) · [incursion-flight-beam-facade.md](./../contracts/incursion-flight-beam-facade.md)

**Note**: Este checklist personalizado fue generado por `/speckit-checklist` basado en el contexto de la feature y sus requisitos.
**Review Ownership**: Este checklist es un artefacto de revisión de calidad de requisitos propiedad del revisor. Marca un ítem como `[x]` únicamente cuando el revisor determine que el criterio de calidad del requisito está satisfecho.
**Marker Semantics**: `[x]` significa que el criterio fue revisado y aprobado en cuanto a la calidad del requisito. No significa que la implementación esté completa.

## Completitud y Claridad de Vuelo 2D (US 2.1.1)

- [x] CHK001 ¿Están cuantificados todos los límites de la franja aérea segura (`min_altitude_above_ground`, techo superior y márgenes laterales) respecto al viewport base y a la línea del suelo? [Completeness, Spec §FR-001, Data Model §1]
- [x] CHK002 ¿Está especificado de forma inequívoca el comportamiento de acotamiento (*clamping*) cuando el puntero del mouse sale de la ventana del juego o se posiciona por debajo de la línea del suelo? [Clarity, Spec §FR-001, Spec §Edge Cases]
- [x] CHK003 ¿Está formalmente definida la fórmula de interpolación exponencial independiente de FPS y el umbral de parada (`< 2 píxeles`) que fija la velocidad exactamente en `0` sin *jitter*? [Clarity, Spec §FR-002, Spec §FR-003, Research §1]
- [x] CHK004 ¿Están cuantificados los criterios de transición dinámica Mouse ↔ Teclado (`WASD` / Flechas), incluyendo la desaceleración en posición actual al soltar teclas y el umbral anti-vibración (`4.5 píxeles`) para retomar el mouse? [Completeness, Spec §FR-004, Data Model §2]
- [x] CHK005 ¿Está especificada la relación matemática entre el factor de escala/zoom (`framing_scale`) y el escalado de velocidad para preservar constante el tiempo de cruce horizontal? [Measurability, Spec §FR-005, Spec §SC-004, Research §2]

## Completitud y Claridad del Rayo Tractor (US 2.2.1)

- [x] CHK006 ¿Están cuantificados los umbrales máximos de tiempo para el despliegue visual (`< 0.1 s`) y la retracción/desvanecimiento (`< 0.08 s`) del rayo tractor? [Measurability, Spec §FR-006, Spec §FR-009, Spec §SC-001]
- [x] CHK007 ¿Está definida sin ambigüedades la forma geométrica del área efectiva de detección como columna rectangular uniforme de ancho igual al ancho efectivo de captura vigente? [Clarity, Spec §FR-006, Data Model §3]
- [x] CHK008 ¿Está especificado que el haz y su columna de detección permanecen siempre alineados al eje vertical descendente hacia la sombra del OVNI (aunque el casco se incline visualmente) y se recortan limpiamente en `ground_y` sin atravesar el terreno 2.5D? [Completeness, Spec §FR-007, Spec §Clarifications]
- [ ] CHK018 ¿Están especificados el comportamiento continuo independiente de FPS de la sombra proyectada del OVNI (`ufo.position.x`), su variación de tamaño/nitidez por altitud y Escala `1..4`, el resaltado de contorno con rayo activo y su congelamiento en Pausa? [Completeness, Spec §FR-011, Spec §SC-005]
- [ ] CHK019 ¿Están definidos el entorno visual 2.5D sin carriles Z colisionables, el orden Z estricto de `9` capas y la dirección de arte *Castle Crashers* (`Sprite2D`/`PNG` con variantes por escala `1..4`, trazos `2px`–`4px`, *cel-shading* duro y *squash & stretch*)? [Completeness, Spec §FR-012, Spec §FR-013, Spec §SC-006]
- [x] CHK009 ¿Queda explícitamente diferenciado el rol del parámetro `effective_vertical_reach` (efectividad de succión) frente a la longitud visual del haz (que siempre alcanza la línea del suelo)? [Clarity, Spec §FR-008, Spec §Clarifications]
- [x] CHK010 ¿Están definidos los requisitos de sincronización del anillo/resplandor de contacto en el suelo y del bucle sonoro en el canal `SFX` al hacer contacto y al soltar ambas entradas? [Completeness, Spec §FR-007, Spec §FR-009, Contract §3]

## Consistencia, Bloqueos y Casos Borde

- [x] CHK011 ¿Son consistentes los requisitos de bloqueo ante `Pausa`, pantalla `Nave Nodriza`, agotamiento de `Antimateria` e `Integridad 0` entre US `2.1.1` y US `2.2.1`? [Consistency, Spec §FR-010, Contract §1]
- [x] CHK012 ¿Está especificado el requisito `require_fresh_press` tanto al iniciar una incursión desde otra pantalla como al reanudar desde Pausa, evitando activaciones accidentales por clics de UI? [Coverage, Spec §FR-010, Spec §Edge Cases]
- [x] CHK013 ¿Están cubiertos en los requisitos los casos borde de pulsación simultánea de clic izquierdo + barra espaciadora, teclas opuestas simultáneas (`A + D`, `W + S`) y picos extremos de tiempo entre cuadros (*alt-tab* / *frame spikes*)? [Edge Cases, Spec §Edge Cases]
- [x] CHK014 ¿Están claramente acotadas las fronteras de alcance frente a historias futuras (`2.1.2`, `3.1.1`/`3.2.2`, `3.2.4`, `5.3.1`, `6.1.1`/`6.1.2`) y documentados sus contratos parametrizados? [Scope, Spec §SB-001, Contract §1, Contract §4]

## Alineación Arquitectónica y Constitucional

- [ ] CHK015 ¿Garantizan los artefactos de diseño que toda la lógica cinemática, geométrica y de estados en `src/core/simulation/` hereda únicamente de `RefCounted` sin dependencias a `Node`, `SceneTree`, `Input` o Autoloads? [Constitution §I, Plan §Constitution Check]
- [x] CHK016 ¿Están definidos los comandos tipados, signals tipadas y reglas de acceso por `%UniqueName` + `@onready` tipado sin rutas relativas frágiles (`get_node("../...")`)? [Constitution §II, Contract §1-3]
- [ ] CHK017 ¿Están especificados los requisitos de cobertura unitaria `100%` en `src/core/` mediante GUT headless, validación `gdlint`/`gdformat --check` y emparejamiento de archivos `.uid`? [Constitution §III, Constitution §VII, Quickstart §2]

## Notes

- Marca ítems como `[x]` únicamente después de confirmar que el criterio de calidad del requisito está satisfecho.
- Deja ítems sin marcar cuando aún requieran clarificación, corrección o evaluación del revisor.
- `/speckit-implement` lee el estado de los checkboxes del checklist como gate y no debe modificar los marcadores.
- `checklists/requirements.md` mantiene un ciclo de vida separado gestionado por `/speckit-specify` y `/speckit-clarify`.
