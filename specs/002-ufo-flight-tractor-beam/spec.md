# Feature Specification: Desplazamiento del OVNI y Proyección del Rayo Tractor

**Feature Branch**: `[002-ufo-flight-tractor-beam]`

**Created**: 2026-12-08

**Status**: Draft

**Input**: User description: "Definir la especificación funcional de producto para el control de vuelo 2D del OVNI y la proyección del rayo tractor vertical en bio-harvest (Historias 2.1.1 y 2.2.1)."

## Clarifications

### Session 2026-12-08

- Q: ¿Cómo deben comportarse los límites del espacio aéreo del OVNI respecto al suelo, los bordes visibles y la salida del cursor de la ventana? → A: Acotar el vuelo a una franja aérea segura: altura mínima por encima de la línea del suelo (sin tocar ni atravesar el terreno), techo en el borde superior visible y márgenes laterales dentro del área visible; si el cursor sale de la ventana, acotar el objetivo al borde válido más cercano.
- Q: En la transición dinámica entre control por teclado (WASD / Flechas como alternativa configurable) y seguimiento del cursor, ¿cómo debe comportarse el OVNI al soltar las teclas y qué se considera un nuevo movimiento del mouse? → A: Al soltar las teclas, el OVNI desacelera suavemente hasta detenerse en su posición actual (sin regresar automáticamente al cursor quieto), y solo retoma el seguimiento del mouse cuando el cursor se desplace más allá de un umbral mínimo (por ejemplo, `4`–`5` píxeles) para evitar micro-vibraciones accidentales.
- Q: ¿Qué debe ocurrir cuando el OVNI vuela a una altitud superior al alcance vertical máximo configurado del rayo tractor y el jugador lo activa? → A: El rayo visual y su contacto siempre llegan limpiamente hasta la línea del suelo sin importar la altitud del OVNI dentro de la franja aérea; el parámetro de alcance vertical afecta únicamente la efectividad/fuerza de succión dentro del haz, no su longitud visual ni la proyección del anillo de contacto sobre el suelo.
- Q: ¿Dónde se ubica la frontera de alcance de esta iteración frente a historias futuras (inclinación lateral 2.1.2, física de abducción 3.1.1/3.2.2, evolución de escala 3.2.4, auto-disparo 5.3.1 y mejoras 6.1.1/6.1.2)? → A: Acotar esta iteración al vuelo del OVNI (`2.1.1`) y a la proyección, área de detección activa y control del rayo tractor (`2.2.1`), dejando parametrizados los contratos con sistemas futuros (factor de escala/zoom, ángulo de inclinación, ancho y alcance efectivo del rayo, bandera de disparo automático y detección/liberación de entidades dentro del haz), sin implementar aún la física completa de elevación/abducción de entidades ni las mejoras de tienda.
- Q: Cuando la incursión entra en estado de Pausa o bloqueo y luego se reanuda, ¿cómo debe comportarse la reactivación del rayo tractor? → A: Al pausar, el OVNI congela su posición y velocidad y el rayo tractor se apaga de inmediato; al reanudar la incursión, el rayo solo vuelve a encenderse si el jugador realiza una nueva pulsación (o si tiene activado el futuro modo automático), evitando activaciones accidentales al cerrar el menú de pausa con un clic.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Proyectar el rayo atractor vertical hacia el suelo al mantener presionado el clic izquierdo o la barra espaciadora (Priority: P1)

Como jugador de bio-harvest en Steam, quiero proyectar el rayo tractor desde la compuerta inferior del OVNI hacia el suelo al mantener presionado el clic izquierdo del mouse o la barra espaciadora, para generar un área de succión activa que atrape y sostenga entidades dentro de su alcance mientras mantenga la acción sostenida.

**Why this priority**: Constituye la mecánica de interacción principal durante una incursión activa (prioridad Alta en el backlog); sin la capacidad de activar, proyectar, sostener y desactivar el rayo tractor sobre el terreno, el OVNI no puede interactuar con el mundo inferior ni habilitar el bucle futuro de abducción.

**Independent Test**: Puede probarse de manera independiente iniciando una incursión activa (con el OVNI en su posición inicial superior central y el rayo apagado por defecto), manteniendo presionado el clic izquierdo o la barra espaciadora para verificar el despliegue visual en menos de `0.1 segundos`, la proyección exacta hasta la línea del suelo con su anillo/resplandor de contacto acorde al ancho efectivo, la reproducción del bucle sonoro en SFX, el seguimiento del origen ante desplazamientos/inclinaciones y el apagado en menos de `0.08 segundos` al soltar o al dispararse un estado de bloqueo.

**Acceptance Scenarios**:

1. **Given** que el jugador se encuentra en una incursión activa con el rayo tractor apagado, **When** presiona y mantiene el botón izquierdo del mouse o la barra espaciadora, **Then** el sistema activa el estado de succión, despliega visualmente el cono del rayo tractor desde la compuerta inferior del OVNI en menos de `0.1 segundos` y habilita su área efectiva de detección para capturar entidades abducibles dentro de su volumen.
2. **Given** que el rayo tractor se encuentra activo y su haz proyectado alcanza la superficie del terreno, **When** hace contacto con la línea del suelo, **Then** el sistema reproduce en el canal de efectos de sonido (SFX) el bucle sonoro característico del rayo (theremin / zumbido energético) y proyecta un anillo o resplandor de contacto sobre el suelo que refleja con exactitud el ancho efectivo de captura actual.
3. **Given** que el OVNI se desplaza por el cielo, cambia de altitud dentro de la franja aérea o varía su ángulo de inclinación lateral mientras el rayo está activo, **When** cambia su posición o inclinación, **Then** el origen del haz permanece anclado con exactitud a la compuerta inferior del OVNI y ajusta dinámicamente su longitud y ángulo de proyección para tocar limpiamente la línea del suelo sin atravesar el terreno (aplicando el parámetro de alcance vertical vigente al cálculo de efectividad de succión).
4. **Given** que el jugador mantiene el rayo activo con entidades suspendidas en el aire que aún no han alcanzado la compuerta y el modo de disparo automático no está activado, **When** suelta el botón izquierdo del mouse y la barra espaciadora, **Then** el sistema desactiva de inmediato el área de succión, retrae o desvanece el haz visual en menos de `0.08 segundos`, detiene el bucle sonoro del rayo y libera cualquier entidad suspendida para que caiga por gravedad.
5. **Given** que la partida entra en estado de Pausa, se agota la reserva de Antimateria, se dispara el aborto por Integridad `0` o el jugador se encuentra en la pantalla de la Nave Nodriza, **When** el jugador presiona o mantiene el clic izquierdo o la barra espaciadora (o ya los mantenía presionados al ocurrir el evento), **Then** el sistema bloquea la proyección del rayo tractor y fuerza su apagado inmediato si se encontraba encendido, requiriendo una nueva pulsación al reanudar una incursión para volver a activarlo (salvo que el futuro modo automático esté activo).

---

### User Story 2 - Desplazar el OVNI libremente por el cielo 2D mediante seguimiento suave del cursor y teclado alternativo (Priority: P2)

Como jugador de bio-harvest en Steam, quiero controlar la posición de mi OVNI en el cielo 2D mediante un seguimiento suave e interpolado hacia la posición del cursor del mouse (con entradas direccionales alternativas de teclado WASD / Flechas configurables), para maniobrar con precisión sobre los objetivos del suelo, esquivar amenazas y sentir una respuesta de vuelo fluida y con inercia orgánica.

**Why this priority**: Complementa al rayo tractor otorgando movilidad precisa e independiente de la tasa de fotogramas (prioridad Media en el backlog), permitiendo al jugador posicionar el haz sobre distintos objetivos del escenario y preparar la experiencia de vuelo ante futuros cambios de escala y zoom.

**Independent Test**: Puede probarse de manera independiente moviendo el cursor por distintos puntos de la ventana (y fuera de sus bordes), dejándolo quieto para verificar ausencia de micro-vibraciones por debajo de `2 píxeles`, alternando entre teclado (`WASD` / Flechas) y mouse para comprobar la desaceleración suave y el umbral de reactivación del cursor, verificando consistencia de tiempo de cruce bajo distintos factores de zoom/escala y comprobando el congelamiento de controles durante Pausa o fin de ronda.

**Acceptance Scenarios**:

1. **Given** que el jugador se encuentra en una incursión activa y mueve el puntero del mouse dentro de la ventana del juego, **When** el cursor cambia de posición en pantalla, **Then** el OVNI se desplaza suavemente dentro de la franja aérea segura (sin tocar ni atravesar la línea del suelo ni salir de los márgenes visibles) hacia las coordenadas equivalentes en el espacio del mundo aplicando una interpolación exponencial independiente de la tasa de fotogramas (con acotamiento de picos de tiempo entre cuadros), evitando saltos bruscos o teletransportaciones.
2. **Given** que el cursor permanece quieto en una posición fija dentro del área válida (o acotado al borde si salió de la ventana), **When** el OVNI alcanza una distancia menor a `2 píxeles` respecto a su posición objetivo, **Then** la nave estabiliza su velocidad en exactamente `0` sin producir micro-vibraciones (*jitter*) en su representación visual.
3. **Given** que el jugador presiona teclas direccionales configuradas (`W`, `A`, `S`, `D` o las flechas del teclado) durante una incursión activa, **When** existe entrada activa desde el teclado, **Then** el sistema cambia dinámicamente al modo de desplazamiento por vector direccional normalizado (aplicando aceleración suave hasta velocidad máxima y desaceleración suave hasta detenerse en su posición actual al soltar las teclas, sin regresar al cursor quieto) y mantiene este modo hasta que el jugador mueva el cursor del mouse más allá de un umbral mínimo anti-vibración (`4`–`5` píxeles).
4. **Given** que el OVNI evoluciona de escala y la cámara ejecuta un alejamiento de encuadre (*Zoom Out*), **When** el jugador mueve el cursor o utiliza el teclado, **Then** el sistema proyecta correctamente las coordenadas del puntero al espacio del mundo bajo el nivel de zoom activo y escala proporcionalmente la velocidad de desplazamiento para que el tiempo que tarda el OVNI en cruzar el área visible de punta a punta se mantenga consistente.
5. **Given** que la partida entra en estado de Pausa, se muestra la pantalla de la Nave Nodriza o inicia la secuencia de retirada de fin de ronda (por agotamiento de Antimateria o Integridad `0`), **When** el jugador mueve el cursor o presiona teclas de dirección, **Then** el sistema ignora las entradas de vuelo, congela la posición y velocidad actuales durante Pausa (o desactiva el control manual en Nave Nodriza / retirada) y no acumula desplazamientos pendientes al reanudar.

---

### Edge Cases

- **Picos de tiempo entre cuadros (*frame spikes*) o cambio de ventana (*alt-tab*)**: Si transcurre un intervalo anormalmente largo entre un cuadro y el siguiente, el paso temporal utilizado por la interpolación exponencial y por el movimiento de teclado se acota a un máximo seguro por cuadro, evitando que el OVNI se teletransporte fuera de la franja aérea o cruce de golpe todo el escenario.
- **Tasas de fotogramas heterogéneas (por ejemplo, `30 FPS` vs. `144 FPS`)**: La trayectoria de acercamiento exponencial hacia el cursor y la curva de aceleración/desaceleración por teclado producen tiempos de llegada y distancias recorridas equivalentes con independencia de la frecuencia de actualización visual.
- **Cursor fuera de la ventana del juego o por debajo de la línea del suelo**: Si el jugador lleva el puntero fuera de los bordes de la ventana o sobre la zona terrestre, la posición objetivo del OVNI se acota determinísticamente al punto más cercano dentro de la franja aérea segura (respetando la altitud mínima sobre el suelo, el techo superior y los márgenes laterales).
- **Pulsación simultánea de teclas opuestas (por ejemplo, `A + D` o `W + S`) o movimiento diagonal**: Las componentes opuestas se anulan de forma limpia (`0` en ese eje) y las combinaciones diagonales se normalizan para que la rapidez resultante nunca supere la rapidez cardinal máxima.
- **Micro-movimientos involuntarios del mouse mientras se juega con teclado**: Vibraciones menores al umbral mínimo (`4`–`5` píxeles) no arrebatan el control al modo teclado ni hacen que el OVNI se desplace inesperadamente hacia el puntero.
- **Pulsación combinada de clic izquierdo y barra espaciadora**: Si el jugador presiona ambos botones y suelta solo uno de ellos, el rayo tractor permanece activo mientras al menos una de las dos entradas siga sostenida, apagándose únicamente cuando cesan ambas (o ante un evento de bloqueo).
- **Clic de reanudación desde Pausa o cambio de pantalla con botón sostenido**: Si el jugador mantenía presionado el clic izquierdo o la barra espaciadora al pausar, o hace clic para cerrar el menú de Pausa, el rayo no se reactiva automáticamente al reanudar la incursión hasta que se registre una nueva pulsación intencional posterior al retorno al estado activo.
- **Variación extrema de altitud o inclinación mientras el rayo está activo**: Incluso en el techo máximo de la franja aérea o con inclinación lateral activa, el haz permanece anclado a la compuerta inferior y alcanza limpiamente la línea del suelo sin atravesarla ni generar parpadeos en el anillo de contacto.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: El sistema DEBE restringir el movimiento del OVNI durante una incursión activa a una franja aérea segura delimitada por una altitud mínima estrictamente superior a la línea del suelo (impidiendo tocar o atravesar el terreno), un techo en el borde superior visible y márgenes laterales dentro del área visible, acotando cualquier coordenada objetivo externa al punto válido más cercano dentro de dicha franja.
- **FR-002**: En modo de control por mouse, el sistema DEBE proyectar la posición del puntero desde pantalla al espacio del mundo considerando el factor de zoom/encuadre activo y desplazar el OVNI mediante interpolación exponencial independiente de la tasa de fotogramas, acotando los picos de tiempo entre cuadros para evitar saltos bruscos o teletransportaciones.
- **FR-003**: Cuando el cursor permanezca fijo y la distancia entre la posición actual del OVNI y su objetivo acotado sea menor a `2 píxeles`, el sistema DEBE detener el movimiento fijando la velocidad exactamente en `0` y evitando cualquier micro-vibración (*jitter*).
- **FR-004**: El sistema DEBE permitir controlar el OVNI mediante teclas direccionales configuradas (`W`, `A`, `S`, `D` o flechas del teclado) como alternativa dinámica: al detectar entrada de teclado, DEBE cambiar a desplazamiento por vector direccional normalizado con aceleración y desaceleración suave; al soltar las teclas, el OVNI DEBE desacelerar suavemente hasta detenerse en su posición actual sin volver hacia el cursor quieto, y DEBE retomar el modo mouse únicamente cuando el cursor se desplace por encima de un umbral mínimo anti-vibración (`4`–`5` píxeles).
- **FR-005**: Cuando cambie la escala del OVNI y el factor de alejamiento de cámara (*Zoom Out*), el sistema DEBE escalar proporcionalmente la velocidad de desplazamiento en ambos modos de control para mantener constante el tiempo que tarda el OVNI en cruzar de punta a punta el área visible.
- **FR-006**: Durante una incursión activa, el sistema DEBE activar el estado de succión y desplegar visualmente el cono del rayo tractor desde la compuerta inferior del OVNI en menos de `0.1 segundos` al presionar y mantener el botón izquierdo del mouse o la barra espaciadora, habilitando simultáneamente su área efectiva de detección para identificar entidades abducibles dentro de su volumen.
- **FR-007**: Mientras el rayo tractor esté activo, el sistema DEBE mantener su origen anclado con exactitud a la compuerta inferior del OVNI —adaptándose dinámicamente a cambios de posición, altitud e inclinación lateral— y proyectar el haz hasta hacer contacto limpio con la línea del suelo sin atravesar el terreno, exhibiendo sobre la superficie un anillo o resplandor de contacto cuyo tamaño refleje con exactitud el ancho efectivo de captura actual y reproduciendo en el canal SFX el bucle sonoro característico del rayo.
- **FR-008**: El sistema DEBE aceptar parámetros configurables para el ancho efectivo de captura y el alcance vertical efectivo del rayo tractor, aplicando el alcance vertical al cálculo de efectividad de succión dentro del haz sin interrumpir la proyección visual hasta el suelo ni el anillo de contacto.
- **FR-009**: Al soltar tanto el botón izquierdo del mouse como la barra espaciadora (siempre que no esté activa una bandera de disparo automático), el sistema DEBE desactivar de inmediato el área de succión, retraer o desvanecer el haz visual en menos de `0.08 segundos`, detener el bucle sonoro del rayo y emitir la liberación de cualquier entidad suspendida en el aire que aún no haya alcanzado la compuerta para que caiga por gravedad.
- **FR-010**: Cuando la partida entre en estado de Pausa, se encuentre en la pantalla de la Nave Nodriza o inicie la secuencia de retirada de fin de ronda (por agotamiento de Antimateria o Integridad `0`), el sistema DEBE ignorar toda entrada de vuelo (congelando posición y velocidad durante Pausa), bloquear nuevas activaciones del rayo tractor y forzar su apagado inmediato si estaba encendido; al reanudar desde Pausa, el rayo DEBE requerir una nueva pulsación intencional para reactivarse (salvo cuando el modo automático esté activo).

### Scope Boundaries *(Fuera de Alcance de esta Iteración)*

- **SB-001**: Quedan fuera de alcance la animación y dinámica completa de inclinación lateral del OVNI (US `2.1.2`), la física completa de elevación/resistencia/captura de entidades y liquidación de botín (US `3.1.1` / `3.2.2`), la progresión de evolución de escala y cámara (US `3.2.4`), el interruptor de disparo automático en interfaz (US `5.3.1`) y las mejoras comprables de ancho/alcance del rayo (US `6.1.1` / `6.1.2`); todos ellos se conectan en esta iteración mediante parámetros y contratos verificables sin implementar sus lógicas propias ni interfaces de compra.
- **SB-002**: Queda fuera de alcance la pantalla completa de configuración de remapeo de teclas (tratándose `WASD` / Flechas como las entradas alternativas configuradas en el comportamiento base de vuelo).

### Key Entities *(include if feature involves data)*

- **Estado de Vuelo del OVNI**: Representación espacial y cinemática de la nave durante la incursión compuesta por `posición` en coordenadas del mundo (acotada a la franja aérea segura), `velocidad` actual (`0` exacto en reposo), `modo de control activo` (`mouse` o `teclado`), `última posición de referencia del cursor` (para evaluar el umbral anti-vibración), `ángulo de inclinación` recibido y `factor de escala/zoom` vigente.
- **Estado del Rayo Tractor**: Representación operativa del haz compuesta por `estado de activación` (`apagado`, `desplegando`, `activo`, `retrayendo`), `origen en compuerta inferior`, `punto de contacto en suelo`, `ancho efectivo de captura`, `alcance vertical efectivo`, `bandera de disparo automático` y `colección de entidades detectadas dentro del área de succión` sujetas a liberación al desactivarse.
- **Franja Aérea Segura**: Límites espaciales del cielo 2D definidos por `altitud mínima sobre la línea del suelo`, `techo superior` y `márgenes laterales` dentro del área visible, escalados de forma coherente con el nivel de zoom activo.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: El `100%` de las activaciones válidas del rayo tractor durante incursión activa despliegan el haz visual y habilitan el área de detección en menos de `0.1 segundos`, y el `100%` de las desactivaciones válidas retraen/desvanecen el haz y detienen el bucle sonoro en menos de `0.08 segundos`.
- **SC-002**: En pruebas comparativas entre `30 FPS` y `144 FPS` (e incluyendo picos de retardo de cuadro simulados), la posición resultante del OVNI tras un desplazamiento controlado converge con una desviación inferior al `2%` del ancho visible y con `0` teletransportaciones fuera de la franja aérea segura.
- **SC-003**: El `100%` de las detenciones sobre cursor fijo por debajo de `2 píxeles` alcanzan velocidad exactamente `0` sin oscilaciones visuales (*jitter*), y el `100%` de los eventos de Pausa, Nave Nodriza o fin de ronda apagan el rayo tractor y bloquean el control manual en el mismo ciclo de actualización sin reactivaciones accidentales al reanudar.
- **SC-004**: El `100%` de los cambios de escala/zoom mantienen el tiempo de cruce horizontal de punta a punta del área visible dentro de una tolerancia de `±5%` respecto al tiempo base de Escala 1.

## Assumptions

- Los contratos de entrada/salida con futuras historias (`inclinación lateral`, `ancho y alcance del rayo`, `disparo automático`, `factor de zoom/escala` y `entidades abducibles`) se modelan con valores por defecto funcionales correspondientes a `Escala 1` (encuadre `1x`, inclinación `0`, disparo automático `desactivado`).
- La línea del suelo de la zona de incursión se considera una superficie horizontal continua conocida dentro del espacio del mundo para calcular la altura mínima segura de vuelo y el punto de contacto del rayo tractor.
- El bucle sonoro del rayo tractor utiliza el canal de audio `Efectos/SFX` ya definido en las Preferencias Globales del Dispositivo de la especificación `001`.
