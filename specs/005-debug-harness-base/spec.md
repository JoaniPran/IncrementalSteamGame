# Feature Specification: Debug Harness Base (SPEC-005)

**Feature Branch**: `005-debug-harness-base`  
**Created**: 2026-12-11  
**Status**: Draft  
**Input**: User description: "Define la especificación funcional de producto para la iteración: Debug Harness Base (SPEC-005), integrando las historias de usuario 1.1.1 (control del módulo mediante flag de compilación) y 1.1.2 (panel HUD minimalista y atajos de teclado de diagnóstico)."

## Clarifications

### Session 2026-12-11

- Q: ¿Los 5 atajos rápidos de diagnóstico deben ejecutarse únicamente cuando el panel HUD de depuración está visible, o también mientras está oculto? → A: Solo cuando el panel HUD de depuración está visible.
- Q: ¿Qué teclas específicas deben asignarse a los 5 atajos de diagnóstico? → A: Teclas de función F2 a F6 (F2 Biomasa, F3 Chatarra, F4 Cromosomas Mutantes, F5 Antimateria, F6 Escala).
- Q: Al ejecutar F3 (Inyectar Chatarra +1.000), ¿debe incrementarse solo el saldo disponible o también elevarse el Piso mínimo irreversible de Chatarra? → A: Incrementar únicamente el saldo disponible de Chatarra (+1.000), manteniendo intacto el Piso mínimo irreversible de Chatarra.
- Q: Cuando el panel HUD de depuración está visible, ¿debe ser completamente transparente a los eventos del ratón o permitir clics sobre él? → A: Transparente al ratón (no intercepta clics ni bloquea botones o modales debajo del panel).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Aislamiento por Modo de Compilación (US 1.1.1) (Priority: P1)

Como **Jugador Comercial (Steam)**, quiero que la versión de lanzamiento excluya por completo cualquier panel de pruebas, superposición diagnóstica y receptor de atajos de desarrollo, de modo que mi experiencia de juego, el rendimiento de la simulación y la integridad de mis partidas guardadas permanezcan idénticos y protegidos frente a pulsaciones accidentales.

Como **Desarrollador / Tester de QA**, quiero habilitar el subsistema de herramientas de depuración mediante un interruptor de compilación (`ENABLE_DEBUG_TOOLS = true`) en compilaciones internas, manteniendo intactas las reglas de economía, física 2D lateral sobre el entorno visual 2.5D (sin carriles Z colisionables), sombra proyectada del OVNI y persistencia del juego base.

**Why this priority**: Garantiza la separación estricta entre el producto comercial de Steam y las herramientas internas de QA; cualquier fuga de herramientas de depuración en compilación comercial o alteración de las reglas centrales compromete la integridad del juego y de las partidas.

**Independent Test**: Se puede probar compilando o ejecutando el juego con `ENABLE_DEBUG_TOOLS = false` y verificando que ninguna tecla reservada (`F1`, `~` o atajos de diagnóstico) muestra paneles ni altera saldos/estados en ninguna pantalla; y luego ejecutando con `ENABLE_DEBUG_TOOLS = true` para verificar que el juego arranca tras la carga normal de preferencias y partida guardada, manteniendo idéntico comportamiento en economía, física y guardado.

**Acceptance Scenarios**:

1. **Given** una compilación comercial con `ENABLE_DEBUG_TOOLS = false`, **When** el jugador presiona repetidamente `F1`, `~` o cualquier tecla de atajo de diagnóstico en el Menú Principal, Nave Nodriza, Incursión activa, Pausa o con un modal abierto, **Then** el sistema ignora por completo todas esas pulsaciones, no muestra ningún panel ni indicador oculto, no altera saldos ni estado físico, y no consume recursos adicionales sobre la simulación.
2. **Given** una compilación interna con `ENABLE_DEBUG_TOOLS = true`, **When** la aplicación inicia y completa la carga inicial de preferencias (`user://settings.cfg`) y de la partida guardada (`user://saves/`), **Then** el subsistema de depuración queda disponible en espera sin alterar ninguna fórmula estándar de economía, física de peso, colisiones 2D laterales, controles de vuelo (`WASD` / Flechas) ni rayo tractor.
3. **Given** dos sesiones equivalentes ejecutadas con `ENABLE_DEBUG_TOOLS = false` y `ENABLE_DEBUG_TOOLS = true` sin activar herramientas de diagnóstico, **When** se ejecuta un ciclo completo de vuelo, abducción y guardado, **Then** los resultados económicos, físicos y de persistencia son idénticos en ambos modos.

---

### User Story 2 - Panel HUD Minimalista y Telemetría en Tiempo Real (US 1.1.2) (Priority: P2)

Como **Desarrollador / Tester de QA** en una compilación con `ENABLE_DEBUG_TOOLS = true`, quiero mostrar u ocultar en caliente un panel superpuesto minimalista mediante `F1` (o `~` como alternativa opcional) en cualquier pantalla del juego, para inspeccionar métricas en tiempo real de rendimiento, estado físico del OVNI y economía sin pausar la simulación ni degradar la fluidez.

**Why this priority**: Permite observar el comportamiento real de la simulación a 60 FPS en tiempo de ejecución sin interrumpir el bucle de juego ni alterar el flujo normal de pantallas y pausas.

**Independent Test**: Se puede probar en una compilación con `ENABLE_DEBUG_TOOLS = true` verificando que el panel inicia oculto, alterna instantáneamente al presionar `F1` o `~` en todas las pantallas (incluyendo Pausa formal y modales), actualiza sus métricas cuadro a cuadro durante una incursión activa sin caída de FPS ni bloqueo del vuelo, y no reanuda una partida pausada al alternarse.

**Acceptance Scenarios**:

1. **Given** una compilación con `ENABLE_DEBUG_TOOLS = true` recién iniciada, **When** el usuario observa cualquier pantalla inicial (Menú Principal o Nave Nodriza), **Then** el panel de depuración permanece oculto por defecto.
2. **Given** una incursión activa en curso con el OVNI volando y el rayo tractor operando, **When** el usuario presiona `F1` (o `~`), **Then** el panel semitransparente aparece o desaparece de forma instantánea en una esquina de la pantalla sin pausar la simulación, sin interrumpir los controles de vuelo ni el rayo tractor, y manteniendo la fluidez de 60 FPS.
3. **Given** el panel visible durante una incursión activa, **When** transcurren los cuadros de simulación, **Then** el panel muestra actualizados en tiempo real: tasa de cuadros por segundo (FPS), cantidad de entidades activas en escena, nivel de escala actual del OVNI y factor de encuadre de vista, segundos restantes de Antimateria, saldos formateados con el formato legible canónico para `Biomasa`, `Chatarra` y `Cromosomas Mutantes`, el `Piso mínimo irreversible de Chatarra`, y el estado físico resumido del OVNI (posición, velocidad y estado activo/inactivo del rayo tractor).
4. **Given** la aplicación en estado de Pausa formal o con un cuadro modal de confirmación activo (como Nueva Partida o Cosecha Total / Prestigio), **When** el usuario presiona `F1` (o `~`), **Then** el panel se muestra u oculta normalmente sin reanudar la simulación pausada ni cerrar o alterar el modal activo.

---

### User Story 3 - Atajos Rápidos de Diagnóstico y Protección de Estado (US 1.1.2) (Priority: P3)

Como **Desarrollador / Tester de QA** en una compilación con `ENABLE_DEBUG_TOOLS = true`, quiero disponer de un conjunto acotado de atajos de teclado deterministas para inyectar recursos, recargar Antimateria o avanzar el nivel de escala del OVNI, con bloqueo en contextos no permitidos y respeto estricto de las invariantes del dominio y persistencia.

**Why this priority**: Acelera la verificación de progresión económica, transiciones de escala, consumo de Antimateria y ciclos de Prestigio sin necesidad de jugar manualmente cada iteración desde cero, protegiendo al mismo tiempo la consistencia matemática y los archivos del jugador.

**Independent Test**: Se puede probar ejecutando cada uno de los 5 atajos en contextos permitidos (Nave Nodriza / Incursión activa según corresponda) y en contextos bloqueados (Menú Principal, Pausa formal, modales), verificando el efecto en memoria, la confirmación visual discreta sin audio, el cumplimiento de topes/pisos, y la persistencia atómica solo al ocurrir un hito normal del juego.

**Acceptance Scenarios**:

1. **Given** una sesión activa en Nave Nodriza o Incursión (sin Pausa formal ni modales activos) con `ENABLE_DEBUG_TOOLS = true`, **When** el usuario activa los atajos de inyección de `Biomasa` (`+1.000`), `Chatarra` (`+1.000`) o `Cromosomas Mutantes` (`+10`), **Then** el saldo correspondiente en memoria se incrementa exactamente en esa cantidad, se respeta la no negatividad y validez de `BigNumber` así como el `Piso mínimo irreversible de Chatarra`, y se muestra una confirmación visual discreta dentro del panel sin reproducir efectos sonoros ni fanfarrias.
2. **Given** una incursión activa (sin Pausa ni modales), **When** el usuario activa el atajo de recarga de Antimateria, **Then** la reserva de Antimateria se restaura exactamente al 100 % de su capacidad máxima vigente dentro del rango válido `[0, capacidad_máxima]` y se muestra confirmación visual discreta en el panel.
3. **Given** una sesión activa fuera de Menú Principal, Pausa y modales, **When** el usuario activa el atajo de avanzar escala (`+1`) estando por debajo del tope máximo, **Then** el nivel de escala del OVNI aumenta en `1` dentro del rango `[1, escala_máxima]`, actualizando en vivo el indicador de escala actual (manteniendo el factor de encuadre desacoplado en esta iteración).
4. **Given** una sesión en Menú Principal, en estado de Pausa formal o con un cuadro modal de confirmación activo (Nueva Partida o Cosecha Total / Prestigio), **When** el usuario presiona cualquiera de los 5 atajos de mutación, **Then** la acción es bloqueada por completo sin modificar saldos, Antimateria ni escala.
5. **Given** que el usuario ejecutó atajos de diagnóstico en memoria durante la sesión, **When** finaliza una incursión, compra una mejora o ejecuta Cosecha Total (Prestigio), **Then** el estado mutado se persiste mediante el protocolo normal de guardado atómico en `user://saves/` sin haber disparado autoguardados por pulsación y manteniendo intactas las preferencias locales en `user://settings.cfg`.

---

### Edge Cases

- **Pulsación repetida en compilación comercial**: Al mantener o pulsar repetidamente `F1`, `~` o cualquiera de los atajos de diagnóstico con `ENABLE_DEBUG_TOOLS = false` durante vuelo activo, Nave Nodriza, Menú Principal o modales, no debe producirse ninguna reacción visual, sonora, lógica ni impacto perceptible en rendimiento.
- **Alternancia e intento de mutación en Pausa o Modales**: Si el usuario alterna el panel (`F1` / `~`) estando en Pausa formal o frente a un modal de confirmación (Nueva Partida o Cosecha Total), el panel responde visualmente pero la simulación continúa pausada y todo atajo de mutación queda bloqueado.
- **Recarga de Antimateria fuera de incursión**: Si el usuario presiona el atajo de recarga de Antimateria al 100 % estando en la Nave Nodriza o en el Menú Principal, la acción no tiene efecto sobre reservas ni genera errores ni mutaciones espurias.
- **Avance de escala en el tope máximo**: Si el OVNI ya se encuentra en su nivel máximo de escala permitido (`escala_máxima`), presionar el atajo de avanzar escala (`+1`) no supera el tope, no produce desbordamiento ni error, y mantiene el estado consistente.
- **Persistencia diferida e integridad post-inyección**: Tras inyectar recursos con atajos de depuración, si el juego se cierra antes de un hito normal de guardado no deben quedar guardados parciales corruptos; si el jugador completa una incursión, compra una mejora o ejecuta Cosecha Total (Prestigio), el guardado atómico en `user://saves/` debe reflejar el estado válido sin alterar ni corromper `user://settings.cfg` (volúmenes de audio ni configuración visual).
- **Invariantes de Magnitud Escalable (`BigNumber`)**: Ninguna operación de inyección o lectura en el HUD puede introducir valores negativos, `NaN`, `INF` o `-INF`, ni vulnerar el `Piso mínimo irreversible de Chatarra`.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: El subsistema de herramientas de depuración DEBE estar gobernado por un interruptor de compilación (`ENABLE_DEBUG_TOOLS`) cuyo valor por defecto en compilaciones comerciales de lanzamiento sea `false`.
- **FR-002**: Cuando `ENABLE_DEBUG_TOOLS = false`, el sistema DEBE excluir por completo la interfaz del panel de depuración, su receptor de entrada de teclado y su lógica de diagnóstico en todas las pantallas (Menú Principal, Nave Nodriza, Incursiones, Pausa y Modales), con cero consumo de recursos y sin interferir con el bucle de simulación, controles de vuelo (`WASD` / Flechas), rayo tractor ni saldos.
- **FR-003**: Cuando `ENABLE_DEBUG_TOOLS = true`, el sistema DEBE habilitar el subsistema de depuración tras completar la carga inicial de preferencias locales y de la partida guardada, operando de forma aislada respecto a las fórmulas centrales de economía, física 2D lateral sobre el entorno visual 2.5D, sombra dinámica del OVNI, persistencia atómica y aritmética `BigNumber`.
- **FR-004**: En modo `ENABLE_DEBUG_TOOLS = true`, el panel HUD minimalista de depuración DEBE iniciar oculto por defecto al abrir la aplicación.
- **FR-005**: En modo `ENABLE_DEBUG_TOOLS = true`, el usuario DEBE poder mostrar u ocultar instantáneamente el panel HUD semitransparente en una esquina de la pantalla mediante la tecla principal `F1` (y `~` como alternativa opcional) en todas las pantallas (Menú Principal, Nave Nodriza, Incursión activa, Pausa formal y con modales activos).
- **FR-006**: Alternar la visibilidad del panel HUD JAMÁS debe pausar una simulación activa ni reanudar o alterar el estado de Pausa formal o de un modal de confirmación activo; además, cuando el panel esté visible DEBE ser transparente a los eventos del ratón para no interceptar clics ni bloquear botones o modales subyacentes.
- **FR-007**: Mientras el panel HUD esté visible, DEBE mostrar actualizados cuadro a cuadro sin degradar la tasa objetivo de 60 FPS los siguientes indicadores:
  - Tasa de cuadros por segundo vigente (FPS).
  - Cantidad de entidades activas en escena.
  - Nivel de escala actual del OVNI y factor de encuadre de vista.
  - Segundos restantes de Antimateria.
  - Saldos formateados con el formato legible canónico del juego para `Biomasa`, `Chatarra` y `Cromosomas Mutantes`, junto con el `Piso mínimo irreversible de Chatarra`.
  - Estado físico resumido del OVNI (posición, velocidad y estado activo/inactivo del rayo tractor).
- **FR-008**: Cuando `ENABLE_DEBUG_TOOLS = true`, el sistema DEBE proveer exactamente los siguientes cinco atajos rápidos deterministas de diagnóstico:
  1. `F2` — Inyectar `Biomasa`: suma `+1.000` al saldo de `Biomasa`.
  2. `F3` — Inyectar `Chatarra`: suma `+1.000` únicamente al saldo disponible de `Chatarra`, sin modificar el `Piso mínimo irreversible de Chatarra`.
  3. `F4` — Inyectar `Cromosomas Mutantes`: suma `+10` al saldo de `Cromosomas Mutantes`.
  4. `F5` — Recargar Antimateria al 100 %: restaura la reserva de Antimateria a su capacidad máxima vigente (aplicable únicamente durante una incursión activa).
  5. `F6` — Avanzar Escala (`+1`): incrementa en `1` el nivel de escala del OVNI, respetando estrictamente el tope máximo de escala del juego.
- **FR-009**: Los cinco atajos de mutación DEBEN requerir que el panel HUD de depuración esté visible y bloquearse automáticamente cuando el panel esté oculto, o cuando el usuario se encuentre en el Menú Principal, en estado de Pausa formal o mientras exista cualquier cuadro modal de confirmación activo en pantalla. El atajo de recarga de Antimateria DEBE además bloquearse fuera de una incursión activa.
- **FR-010**: Cada atajo de diagnóstico ejecutado con éxito DEBE mostrar una confirmación visual discreta dentro del propio panel de depuración, sin reproducir efectos sonoros ni fanfarrias de juego.
- **FR-011**: Todas las mutaciones provocadas por atajos de depuración DEBEN respetar las invariantes de `BigNumber` (no negativo, sin `NaN`, `INF` ni `-INF`), el `Piso mínimo irreversible de Chatarra`, los límites válidos de Antimateria `[0, capacidad_máxima]` y los límites de Escala `[1, escala_máxima]`.
- **FR-012**: Los atajos de depuración DEBEN mutar únicamente el estado en memoria de la sesión activa sin disparar autoguardado por pulsación; la persistencia en `user://saves/` DEBE ocurrir únicamente cuando se dispare un hito normal de guardado del juego (fin de incursión, compra de mejora o Cosecha Total / Prestigio).
- **FR-013**: Ninguna operación del subsistema de depuración DEBE modificar, sobrescribir ni corromper las preferencias locales del dispositivo almacenadas en `user://settings.cfg`.

### Out of Scope

- Modos de invencibilidad ("God Mode") o alteración manual de colisiones/física.
- Generadores arbitrarios de entidades o editores de oleadas/escenarios.
- Consola de comandos de texto libre (CLI/parser) o editor directo de archivos de guardado.
- Interruptores en tiempo de ejecución para habilitar herramientas de depuración en compilaciones comerciales.
- Telemetría remota o superposiciones de depuración del SDK de Steam.

### Key Entities

- **Configuración de Compilación (`ENABLE_DEBUG_TOOLS`)**: Bandera de compilación booleana (`false` por defecto en release comercial, `true` en desarrollo/QA) que determina la inclusión o exclusión total del subsistema de depuración.
- **Panel HUD de Depuración**: Superposición visual minimalista y semitransparente ubicada en una esquina de la pantalla, con estado de visibilidad inicial oculto, que presenta telemetría en vivo y confirmaciones discretas de atajos.
- **Instantánea de Telemetría**: Conjunto de métricas observables en tiempo real (FPS, entidades activas, escala y encuadre, segundos de Antimateria, saldos canónicos, piso de Chatarra y estado físico del OVNI).
- **Acción Rápida de Diagnóstico (Hotkey)**: Comando determinista de QA con reglas de habilitación contextual (pantalla activa, estado de pausa y presencia de modales) e invariantes de dominio asociadas.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: En compilación comercial (`ENABLE_DEBUG_TOOLS = false`), el 100 % de las pulsaciones de teclas reservadas para QA (`F1`, `~` y atajos de diagnóstico) en todas las pantallas no producen ningún elemento visual ni cambio de estado, y la tasa de cuadros por segundo (60 FPS) permanece indistinguible frente a sesiones sin pulsaciones.
- **SC-002**: En compilación de desarrollo/QA (`ENABLE_DEBUG_TOOLS = true`), la alternancia de visibilidad del panel mediante `F1` o `~` responde en el mismo frame (latencia visual imperceptible, < 16.7 ms a 60 FPS) sin pausar la simulación ni degradar la estabilidad de 60 FPS con el panel abierto durante incursiones activas.
- **SC-003**: El 100 % de los indicadores de telemetría requeridos en el panel muestran valores consistentes con el estado real de la sesión en tiempo real y en formato legible canónico para los saldos.
- **SC-004**: El 100 % de los atajos de diagnóstico respetan las reglas de bloqueo contextual (Menú Principal, Pausa formal, modales activos y restricción de incursión activa para Antimateria) y las invariantes matemáticas de dominio (`BigNumber` válido no negativo, piso de Chatarra, límites de Antimateria y tope de Escala).
- **SC-005**: El 100 % de las pruebas de persistencia tras usar atajos de diagnóstico completan el ciclo de guardado atómico en `user://saves/` en hitos normales del juego (fin de incursión, mejora o Cosecha Total / Prestigio) con 0 modificaciones ni corrupción en `user://settings.cfg`.

## Assumptions

- Las teclas asignadas (`F1` / `~` para alternar el panel y `F2`–`F6` para los cinco atajos de diagnóstico) no entran en conflicto con los controles de vuelo (`WASD` / Flechas) ni con las interacciones estándar de UI, y quedan indicadas de forma resumida dentro del propio panel para referencia de QA.
- El formato legible canónico de saldos reutiliza las reglas de formateo de Magnitud Escalable (`BigNumber`) ya definidas por la economía del juego para garantizar consistencia entre el HUD normal y el panel de depuración.
- El panel HUD minimalista se posiciona en una esquina que no obstruye los controles críticos ni los cuadros modales de confirmación, y permanece legible sobre los fondos habituales del Menú Principal, Nave Nodriza e Incursiones.
