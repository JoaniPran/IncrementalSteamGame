# Feature Specification: Cámara Dinámica 2.5D y Reescalado Proporcional del OVNI, Rayo Tractor y Entorno

**Feature Branch**: `[008-dynamic-camera-ufo-scaling]`

**Created**: 2026-12-16

**Status**: Draft

**Input**: User description: "Iteración 008-dynamic-camera-ufo-scaling: Cámara Dinámica 2.5D y Reescalado Proporcional del OVNI, Rayo Tractor y Entorno (Historias de Usuario 6.1.1 y 6.1.2). Extiende la progresión de Chatarra (M.I.) y Evolución de Escala del OVNI (007a) y el ecosistema de Zona 1 (Jardín — Escala 1) y Zona 2 (Granja — Escala 2) (007b), materializando la sensación física y visual de crecimiento monumental del OVNI en el entorno 2.5D sin interrumpir el flujo de la incursión."

## Clarifications

### Session 2026-12-16

- Q: Si el jugador cruza un nuevo umbral de escala mientras una transición de 1.0 s ya está en curso, ¿cómo debe completarse el salto hacia la nueva escala? → A: Reanclar desde el estado interpolado actual y ejecutar una transición suave de 1.0 s hacia la nueva escala destino sin saltos visuales.
- Q: Al alejarse el encuadre 2.5D durante una evolución de escala, ¿cómo debe anclarse verticalmente la vista respecto al terreno? → A: Anclado al plano del terreno/horizonte inferior (el suelo se mantiene en la parte baja de la pantalla y la vista se expande hacia arriba y a los lados).
- Q: Respecto a las proporciones entre el OVNI y las entidades del terreno al subir de escala, ¿cómo debe producirse la diferencia visual de tamaño? → A: Las entidades mantienen su tamaño intrínseco en el mundo; el alejamiento del encuadre y el crecimiento del OVNI hacen que las presas de escalas anteriores luzcan diminutas en pantalla mientras las de zonas superiores conservan su mayor tamaño intrínseco.
- Q: Al expandirse el encuadre 2.5D y crecer el casco del OVNI, ¿cómo deben comportarse los límites verticales de altitud navegable (techo máximo y altura mínima sobre el suelo)? → A: Tanto el techo aéreo navegable como la altura mínima sobre el suelo escalan proporcionalmente con el encuadre y el tamaño del casco para aprovechar el cielo ampliado y evitar que el casco roce el terreno.
- Q: Si se cruza un umbral adicional mientras una transición de escala ya está en curso (reanclando la transición), ¿cómo deben responder el destello energético del casco y el efecto sonoro ascendente? → A: Reiniciar limpiamente el destello energético y el efecto sonoro ascendente desde el nuevo umbral sin superponer dos voces de evolución.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Transición fluida de alejamiento de encuadre 2.5D y capas paralaje (Priority: P1)

Como jugador de BIO-HARVEST 2D en incursión activa, quiero que cada vez que mi Chatarra efectiva alcance o supere un umbral habilitado de Evolución de Escala, el sistema actualice de inmediato mi escala, eleve el piso mínimo irreversible y ejecute una transición automática, suave y continua de alejamiento del encuadre visual 2.5D y las capas paralaje, para sentir orgánicamente cómo se amplía mi campo de visión sin interrumpir la partida.

**Why this priority**: Materializa el impacto visual inmediato de la evolución de escala (ref. 6.1.1); sin un alejamiento fluido y automático del encuadre 2.5D y las capas paralaje, el jugador no percibe la ampliación de escala ni la expansión del mundo durante la incursión.

**Independent Test**: Puede probarse de manera independiente acumulando Chatarra efectiva hasta cruzar un umbral habilitado en `Escala 1`, `2` o `3`, verificando: actualización inmediata de la escala activa y del piso mínimo irreversible; inicio automático sin pausas ni confirmaciones de la interpolación de encuadre y capas paralaje; duración efectiva de `1.0` segundo por defecto (configurable entre `0.8` y `1.2` segundos, reemplazando el valor previo de `0.6` segundos de `007a`) consistente entre distintas tasas de fotogramas y ante picos de tiempo entre cuadros; y reproducción simultánea del efecto sonoro ascendente y destello energético breve en el casco del OVNI.

**Acceptance Scenarios**:

1. **Given** que el jugador se encuentra en una incursión activa en una escala inferior a la máxima (`Escala 1`, `2` o `3`) y su Chatarra efectiva (`Chatarra en banco + Chatarra pendiente de la incursión`, evaluada en aritmética escalable de números grandes) alcanza o supera un umbral habilitado de Evolución de Escala, **When** se acredita la Chatarra que cruza el umbral, **Then** el sistema actualiza de inmediato el nivel de escala activo y eleva el piso mínimo irreversible de Chatarra al umbral alcanzado.
2. **Given** que se ha disparado una Evolución de Escala durante una incursión activa, **When** comienza la transición, **Then** el sistema inicia automáticamente —sin pausar la partida ni solicitar confirmación— una interpolación suave de alejamiento del encuadre visual 2.5D y de las capas de profundidad paralaje hacia el factor correspondiente a la nueva escala.
3. **Given** que una transición de alejamiento está en curso con la duración por defecto de `1.0` segundo (o un valor configurado dentro del intervalo `0.8` a `1.2` segundos), **When** se ejecuta en entornos con distintas tasas de fotogramas (por ejemplo `30 FPS` frente a `144 FPS`) o sufre picos de tiempo entre cuadros, **Then** la duración total y el progreso de interpolación se mantienen estrictamente independientes de la tasa de fotogramas (desviación menor al `2%`) y acotan los picos temporales para evitar completar la transición de golpe.
4. **Given** que se inicia una transición de Evolución de Escala, **When** comienza el alejamiento visual, **Then** el sistema reproduce un efecto sonoro ascendente en el canal de efectos de sonido y muestra un destello energético breve en el casco del OVNI.

---

### User Story 2 - Reescalado proporcional del OVNI, rayo tractor y profundidad 2.5D del entorno (Priority: P1)

Como jugador de BIO-HARVEST 2D en incursión activa, quiero que durante y después de la transición de alejamiento el casco de mi OVNI, el alcance y ancho efectivo del rayo tractor y los planos 2.5D del entorno se reescalen en sincronía exacta cuadro a cuadro, para percibir físicamente que mi nave crece de forma monumental mientras las presas de escalas anteriores se ven diminutas y el rayo mantiene contacto limpio con el terreno.

**Why this priority**: Complementa el alejamiento de cámara (ref. 6.1.2) garantizando la coherencia física, geométrica y de profundidad 2.5D entre el OVNI, el rayo tractor, las presas y el escenario.

**Independent Test**: Puede probarse de manera independiente disparando una transición de escala con el rayo tractor activo e inactivo y con entidades de la escala anterior y de la escala activa presentes en el terreno, verificando cuadro a cuadro: reescalado continuo del casco, largo y diámetro efectivo del rayo tractor sincronizado con el encuadre; anclaje exacto del origen del rayo a la compuerta inferior del OVNI y contacto limpio de su extremo inferior con la superficie del terreno sin atravesarlo ni dejar brechas; y proporciones relativas coherentes entre capas paralaje y entidades en el terreno sin solapamientos visuales ni inversión de profundidad.

**Acceptance Scenarios**:

1. **Given** que está en curso una transición de Evolución de Escala, **When** avanza cada cuadro de la simulación, **Then** el casco del OVNI, el largo y el diámetro efectivo de captura del rayo tractor se reescalan de forma continua, proporcional e independiente de la tasa de fotogramas en sincronía exacta con el alejamiento del encuadre.
2. **Given** que el rayo tractor está activo durante o después de una transición de escala (en reposo o en desplazamiento), **When** cambia el tamaño del OVNI y la altura relativa del encuadre, **Then** el origen superior del rayo tractor permanece anclado con exactitud a la compuerta inferior del OVNI escalado y su extremo inferior toca limpiamente la superficie del terreno sin atravesarlo ni perder contacto.
3. **Given** que coexisten capas paralaje de fondo y primer plano junto con entidades y objetos metálicos sobre el terreno, **When** el OVNI evoluciona a una escala superior, **Then** cada plano 2.5D y las entidades aplican factores de escala relativos coherentes, haciendo que las presas de la escala anterior luzcan diminutas frente al nuevo casco del OVNI mientras las nuevas entidades y objetos metálicos de la escala activa conservan proporciones volumétricas coherentes y ordenamiento de profundidad limpio sin solapamientos visuales.

---

### User Story 3 - Continuidad de navegación, límites aéreos y control durante la transición (Priority: P1)

Como jugador de BIO-HARVEST 2D que maniobra activamente con ratón o teclado, quiero que mientras la vista 2.5D se expande los límites del espacio aéreo navegable y la proyección del puntero se actualicen continuamente, para seguir pilotando con precisión sin saltos bruscos, tirones ni desincronización entre mi cursor y la nave.

**Why this priority**: Una transición en tiempo real sin pausar la partida solo es jugable si el control del jugador y los límites del escenario permanecen estables y predecibles durante toda la expansión.

**Independent Test**: Puede probarse de manera independiente manteniendo movimiento continuo con ratón y teclado durante todo el segundo que dura la transición y cerca de los bordes del escenario, verificando: actualización continua de los límites aéreos proporcionales al encuadre vigente; imposibilidad de que el encuadre o el OVNI rebasen los bordes válidos del escenario 2.5D; recalculación dinámica cuadro a cuadro de la proyección puntero-terreno sin teletransportaciones ni desfase entre cursor y nave; y escalado proporcional de la velocidad de desplazamiento del OVNI.

**Acceptance Scenarios**:

1. **Given** que el encuadre 2.5D se está expandiendo durante una transición de escala, **When** el OVNI se desplaza por el espacio aéreo, **Then** los límites navegables se actualizan continuamente en proporción al encuadre vigente sin permitir que el encuadre ni el OVNI rebasen los bordes válidos del escenario 2.5D.
2. **Given** que el jugador maniobra el OVNI con ratón o teclado durante la transición de `1.0` segundo, **When** el encuadre cambia de factor entre un cuadro y el siguiente, **Then** el sistema recalcula dinámicamente la proyección del puntero de pantalla a coordenadas del terreno y escala proporcionalmente la velocidad de desplazamiento del OVNI para evitar saltos bruscos, tirones o desincronización entre el cursor y la nave.

---

### User Story 4 - Contrato multiplicativo con mejoras, peso relativo y consistencia de catálogos por ronda (Priority: P1)

Como jugador de BIO-HARVEST 2D en progresión, quiero que el crecimiento de escala multiplique el ancho de mi rayo y reduzca el peso relativo de presas de escalas previas preservando intactas mis mejoras adquiridas, y que evolucionar a mitad de ronda no mezcle el bioma o catálogo de la zona siguiente en el terreno actual, para mantener la integridad de mi progreso y la coherencia temática de cada incursión.

**Why this priority**: Protege la economía de mejoras de la Nave Nodriza, garantiza la sensación de dominio sobre escalas anteriores y preserva la separación limpia de biomas y catálogos entre rondas definida en `007b`.

**Independent Test**: Puede probarse de manera independiente evolucionando de `Escala 1` a `Escala 2` durante una incursión activa en Zona 1 (Jardín) con mejoras previas de Ancho de Rayo y Fuerza de Succión adquiridas, verificando: cálculo multiplicativo del ancho efectivo (`ancho_base × factor_escala_vigente × multiplicador_mejoras_ancho`) sin alterar ni sobrescribir los niveles de mejora persistidos; exposición del factor de escala vigente como contrato multiplicativo para futuros Drones Mineros Autónomos; reducción del peso relativo de entidades de Zona 1; reclasificación inmediata de amenazas activas de Zona 1 como presas pasivas abducibles; ausencia total de entidades o chatarra de Zona 2 en esa misma ronda; y habilitación del catálogo y bioma de Zona 2 para el siguiente despliegue desde la Nave Nodriza.

**Acceptance Scenarios**:

1. **Given** que el jugador posee niveles de mejora adquiridos en la Nave Nodriza (como Ancho de Rayo y Fuerza de Succión), **When** el OVNI evoluciona a una nueva escala, **Then** el sistema multiplica el diámetro base de captura del rayo tractor por el factor de escala vigente y los multiplicadores de mejora correspondientes (`ancho_efectivo = ancho_base × factor_escala_vigente × multiplicador_mejoras_ancho`), preservando intactos todos los niveles de mejora adquiridos y exponiendo el factor de escala vigente como contrato multiplicativo para futuros Drones Mineros Autónomos sin sobrescribir sus niveles.
2. **Given** que el OVNI sube a una escala superior mientras existen entidades de escalas previas en el terreno, **When** se evalúa la tracción del rayo tractor sobre dichas entidades, **Then** su peso relativo disminuye conforme a la curva de tracción vigente, reforzando la capacidad de abducción y la sensación de dominio del OVNI.
3. **Given** que el OVNI evoluciona de escala a mitad de una incursión activa (por ejemplo, de `Escala 1` a `Escala 2` dentro de Zona 1 — Jardín), **When** se completa la transición, **Then** el terreno actual **no** genera ni mezcla entidades ni chatarra de la zona siguiente (Zona 2 — Granja) en esa misma ronda; las amenazas activas de la escala anterior se reclasifican inmediatamente como presas pasivas abducibles y el catálogo y bioma de la nueva zona quedan habilitados para desplegarse a partir de la siguiente incursión desde la Nave Nodriza.

---

### User Story 5 - Persistencia atómica, rejugabilidad de zonas, Pausa, tope de Escala 4 y reinicio de ciclo (Priority: P1)

Como jugador de BIO-HARVEST 2D entre rondas y ciclos, quiero que mi escala y piso mínimo se guarden de forma segura, que al rejugar zonas anteriores o volver tras una pausa todo mantenga su estado exacto sin encogimientos ni animaciones repetidas, que la `Escala 4` actúe como tope limpio y que Nueva Partida o Cosecha Total restauren todo a `Escala 1`, para tener un ciclo de juego confiable de principio a fin.

**Why this priority**: Garantiza la integridad del ciclo completo de incursiones, persistencia, Pausa, límites superiores y reinicio de progreso en partidas reales.

**Independent Test**: Puede probarse de manera independiente recorriendo cinco flujos: (a) consolidar ronda o recargar partida y desplegarse tanto en la Nave Nodriza como rejugando Zona 1 teniendo `Escala 2+`; (b) activar y desactivar Pausa a mitad de una transición de `1.0` segundo; (c) recibir daño enemigo, gastar Chatarra en mejoras por debajo del umbral histórico o sufrir un Aborto de emergencia durante/después de evolucionar; (d) recolectar Chatarra y recibir daño estando en `Escala 4`; y (e) ejecutar Nueva Partida confirmada o Cosecha Total (Prestigio).

**Acceptance Scenarios**:

1. **Given** que el jugador consolida una ronda (por agotamiento de Antimateria o Aborto de emergencia) o recarga una partida guardada, **When** se guarda el estado, **Then** el nivel de escala y el piso mínimo irreversible de Chatarra en aritmética escalable se persisten mediante guardado atómico seguro sin alterar las preferencias globales de audio ni accesibilidad; y tanto la Nave Nodriza como cualquier incursión posterior —incluyendo rejugar una zona inferior como Zona 1 teniendo `Escala 2` o superior— inician directamente con el encuadre 2.5D y proporciones de la escala activa sin reproducir la animación de transición.
2. **Given** que una transición de alejamiento y reescalado está en progreso, **When** el jugador activa Pausa en cualquier instante, **Then** el sistema congela exactamente el progreso de la transición, el factor de encuadre, las capas paralaje, el tamaño del OVNI, la geometría del rayo y los efectos visuales/sonoros asociados, reanudándolos desde ese punto exacto sin pérdida de sincronía al despausar.
3. **Given** que el jugador ha alcanzado una escala superior a `1`, **When** recibe daño enemigo, gasta Chatarra en la Nave Nodriza quedando por debajo del umbral histórico o sufre un Aborto de emergencia (incluso durante una transición activa), **Then** el OVNI jamás se encoge, el nivel de escala jamás se revierte ni se reduce el piso mínimo irreversible de Chatarra.
4. **Given** que el jugador ha alcanzado la escala máxima (`Escala 4`), **When** continúa recolectando Chatarra o inicia nuevas incursiones, **Then** el factor de encuadre y las proporciones permanecen fijados en el límite de `Escala 4`, sin expandir la vista más allá de los bordes del escenario 2.5D ni disparar transiciones duplicadas.
5. **Given** que el jugador confirma una Nueva Partida o ejecuta un reinicio planetario mediante Cosecha Total (Prestigio), **When** se aplica el reinicio, **Then** el nivel de escala se restablece a `Escala 1` y el piso mínimo de Chatarra a `0`, restaurando instantáneamente el encuadre 2.5D (`1x`), el tamaño del OVNI, el rayo tractor y las capas paralaje a sus proporciones originales antes de iniciar la nueva incursión, dejando habilitadas las transiciones futuras `1 → 2 → 3 → 4`.

---

### Edge Cases

- **Salto múltiple de escalas en una sola captura**: Si una sola captura de Chatarra cruza dos o más umbrales habilitados consecutivos, el sistema transiciona suavemente en un ciclo de duración configurada (`1.0 s` por defecto) hacia la escala máxima alcanzada; si cruza un umbral adicional mientras una transición ya está en curso, reancla el origen en los valores interpolados actuales y ejecuta una nueva transición suave completa (`1.0 s` por defecto) hacia la nueva escala destino sin saltos visuales, fijando el piso mínimo irreversible en el umbral superior alcanzado.
- **Pausa en mitad de la transición de `1.0` segundo**: Activar Pausa en cualquier punto de la interpolación congela exactamente el encuadre, el casco, el rayo, las capas paralaje y el audio de evolución, y al reanudar completa exactamente el tiempo restante sin saltos ni desincronización.
- **Maniobra continua con ratón o teclado durante la transición**: Mover el cursor o mantener pulsadas teclas direccionales mientras el encuadre se expande mantiene el OVNI sincronizado con el puntero y contenido dentro de los límites aéreos válidos, sin tirones ni teletransportaciones.
- **Picos de tiempo entre cuadros (*alt-tab* o caída severa de FPS)**: Un delta temporal anómalamente grande entre dos cuadros consecutivos es acotado antes de avanzar la transición, evitando que el alejamiento se complete instantáneamente o que el rayo tractor se desalinee respecto al terreno.
- **Rejugar Zona 1 estando en `Escala 2+`**: Seleccionar Zona 1 desde la Nave Nodriza teniendo `Escala 2` o superior desbloqueada inicia la incursión inmediatamente en el encuadre y proporciones de la escala activa (haciendo que las entidades de Zona 1 se vean diminutas) sin reproducir la animación de transición.
- **Gasto de Chatarra en la Nave Nodriza por debajo del umbral histórico**: Gastar Chatarra en mejoras quedando por debajo de `400 M.I.` conserva intactos el nivel de `Escala 2`, su encuadre 2.5D, sus proporciones de OVNI/rayo y el piso mínimo irreversible.
- **Daño enemigo o Aborto de emergencia durante una transición activa**: Recibir impactos o abortar la incursión mientras progresa el reescalado nunca encoge al OVNI ni revierte la escala recién alcanzada; al regresar a la Nave Nodriza, el nuevo nivel de escala y su piso mínimo quedan persistidos de forma atómica.
- **Variaciones de Chatarra o daño en `Escala 4` (escala máxima)**: Recolectar Chatarra adicional o recibir impactos en `Escala 4` no dispara transiciones duplicadas ni expande el encuadre más allá de los bordes válidos del escenario 2.5D.
- **Nueva Partida confirmada o Cosecha Total (Prestigio)**: Restablece instantáneamente el encuadre a `1x` y las proporciones a `Escala 1` antes del primer despliegue, reactivando el ciclo de transiciones `1 → 2 → 3 → 4`.
- **Entradas numéricas extremas o inválidas**: Ninguna evaluación de Chatarra, factor de encuadre, escala o geometría de rayo puede producir o propagar `NaN`, `INF`, `-INF` ni valores nulos o negativos.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: El sistema DEBE evaluar continuamente la Chatarra efectiva disponible (`Chatarra en banco + Chatarra pendiente de la incursión`) en aritmética escalable de números grandes durante la incursión activa y, al alcanzar o superar un umbral habilitado de Evolución de Escala en una escala inferior a la máxima (`Escala 1`, `2` o `3`), actualizar de inmediato el nivel de escala activo y elevar el piso mínimo irreversible al umbral alcanzado.
- **FR-002**: El sistema DEBE iniciar automáticamente la transición de Evolución de Escala sin pausar la partida ni pedir confirmación, interpolando de forma suave el encuadre visual 2.5D y las capas paralaje hacia el factor de la nueva escala en una duración autoritativa por defecto de `1.0` segundo (configurable en el intervalo `0.8` a `1.2` segundos, reemplazando la duración previa de `0.6` segundos definida en `007a`), manteniendo el encuadre anclado al plano del terreno/horizonte inferior para que el suelo permanezca en la parte baja de la pantalla mientras la vista se expande hacia arriba y horizontalmente.
- **FR-003**: El sistema DEBE acompañar el inicio de cada transición de Evolución de Escala con un efecto sonoro ascendente en el canal de efectos de sonido y un destello energético breve en el casco del OVNI; si se reancla una transición al cruzar un umbral adicional en curso, DEBE reiniciar limpiamente ambos efectos sin superponer dos voces de evolución.
- **FR-004**: El sistema DEBE reescalar de forma continua y sincronizada cuadro a cuadro con el encuadre 2.5D el casco del OVNI, el largo y el diámetro efectivo de captura del rayo tractor y los factores de profundidad de las capas paralaje, mientras las entidades sobre el terreno conservan su tamaño intrínseco en coordenadas del mundo (de modo que el alejamiento del encuadre junto al crecimiento del OVNI haga lucir diminutas a las presas de escalas anteriores y mantenga proporciones volumétricas coherentes para las entidades de zonas superiores) con ordenamiento de profundidad 2.5D limpio sin solapamientos visuales.
- **FR-005**: El sistema DEBE mantener el origen superior del rayo tractor anclado con exactitud a la compuerta inferior del OVNI escalado y su extremo inferior tocando limpiamente la superficie del terreno (sin brechas ni penetración) en todo cuadro, tanto en reposo y desplazamiento como durante la transición.
- **FR-006**: El sistema DEBE ejecutar la interpolación de transición, el movimiento escalado del OVNI y la proyección del puntero de forma estrictamente independiente de la tasa de fotogramas, acotando los picos de tiempo entre cuadros.
- **FR-007**: El sistema DEBE actualizar continuamente los límites del espacio aéreo navegable (tanto horizontales como el techo aéreo máximo y la altura mínima de despeje sobre el suelo) en proporción al encuadre vigente y al tamaño del casco del OVNI durante y después de la transición, impidiendo que el encuadre o el OVNI rebasen los bordes válidos del escenario 2.5D o rocen el terreno. Además, al subir de escala, la altura base de vuelo del OVNI (`target_altitude_offset_y`, parametrizada por escala en `UfoFlightState.SCALE_ALTITUDE_OFFSETS`) DEBE elevarse progresivamente (Y más negativo) mediante interpolación suave sin alterar `position.x`, manteniendo siempre la sombra del OVNI anclada en `(ufo.position.x, ground_z)` (escalando tamaño/opacidad según la mayor altura) y el rayo tractor extendido limpiamente desde la compuerta hasta `ground_z`.
- **FR-008**: Si el jugador maniobra el OVNI con ratón o teclado durante la transición, el sistema DEBE recalcular dinámicamente la proyección del puntero de pantalla a coordenadas del terreno y escalar proporcionalmente la velocidad de desplazamiento del OVNI para evitar saltos bruscos, tirones o desincronización.
- **FR-009**: El sistema DEBE calcular el diámetro efectivo del rayo tractor multiplicativamente como `ancho_efectivo = ancho_base × factor_escala_vigente × multiplicador_mejoras_ancho` (preservando intactos los niveles de mejora de la Nave Nodriza), reducir el peso relativo de entidades de escalas previas conforme a la curva de tracción vigente y exponer el factor de escala vigente como contrato multiplicativo para futuros Drones Mineros Autónomos sin sobrescribir sus niveles.
- **FR-010**: Cuando ocurre una Evolución de Escala a mitad de una incursión activa, el sistema NO DEBE mezclar ni generar entidades ni chatarra de la zona siguiente en el terreno de esa misma ronda; en su lugar, DEBE reclasificar inmediatamente las amenazas activas de la escala anterior como presas pasivas abducibles y habilitar el catálogo y bioma de la nueva zona para desplegarse a partir de la siguiente incursión desde la Nave Nodriza.
- **FR-011**: Si una sola captura cruza múltiples umbrales consecutivos habilitados, el sistema DEBE transicionar suavemente hacia la escala máxima alcanzada en una sola transición; si se cruza un umbral adicional mientras una transición ya está en curso, DEBE reanclar el punto de partida en el estado interpolado actual y ejecutar una transición suave completa hacia la nueva escala destino sin saltos bruscos, fijando el piso mínimo irreversible en el umbral superior correspondiente.
- **FR-012**: Al consolidar una ronda (por agotamiento de Antimateria o Aborto de emergencia) o recargar una partida, el sistema DEBE persistir el nivel de escala y el piso mínimo irreversible mediante guardado atómico seguro sin alterar preferencias globales de audio ni accesibilidad, e iniciar tanto la Nave Nodriza como cualquier incursión posterior —incluyendo rejugar zonas inferiores— directamente en el encuadre 2.5D y proporciones de la escala activa sin reproducir la animación de transición.
- **FR-013**: El sistema DEBE congelar exactamente el progreso de la transición, el factor de encuadre, las capas paralaje, el tamaño del OVNI, la geometría del rayo y los efectos visuales/sonoros al activar Pausa, reanudándolos desde ese punto exacto al despausar.
- **FR-014**: El sistema DEBE garantizar la monotonicidad irreversible dentro de un ciclo activo (`escala_nueva >= escala_anterior` acotada entre `1` y `4` y `piso_minimo_nuevo >= piso_minimo_anterior`), impidiendo cualquier reducción de escala o piso por daño enemigo, gasto de Chatarra en la Nave Nodriza o Aborto de emergencia; y fijar el tope en `Escala 4` sin disparar transiciones duplicadas ni exceder los bordes del escenario 2.5D.
- **FR-015**: Al confirmar una Nueva Partida o ejecutar un reinicio planetario mediante Cosecha Total (Prestigio), el sistema DEBE restablecer el nivel de escala a `Escala 1` y el piso mínimo de Chatarra a `0`, restaurando instantáneamente el encuadre 2.5D (`1x`), el tamaño del OVNI, el rayo tractor y las capas paralaje a sus proporciones originales antes de iniciar la nueva incursión.
- **FR-016**: El sistema DEBE sanear todas las magnitudes escalables y factores de escala/encuadre para impedir la generación o propagación de `NaN`, `INF`, `-INF` o valores nulos o negativos.

### Key Entities *(include if feature involves data)*

- **Perfil de Escala (`ScaleTierConfig`)**: Conjunto de parámetros configurables y estrictamente crecientes por cada nivel (`Escala 1` a `Escala 4`), incluyendo umbral de Chatarra (M.I.), factor de encuadre visual 2.5D, factor de tamaño visual del OVNI, multiplicador de ancho del rayo tractor y factor de capacidad de succión.
- **Estado de Transición de Escala (`ScaleTransitionState`)**: Estado temporal congelable en Pausa que registra la escala origen, la escala destino, el progreso normalizado de interpolación, la duración configurada (`0.8` a `1.2` s, por defecto `1.0` s) y el factor interpolado vigente de encuadre y proporciones.
- **Estado Persistente de Progresión de Escala**: Datos de ciclo activo guardados de forma atómica que incluyen el nivel de escala desbloqueado (`1` a `4`) y el piso mínimo irreversible de Chatarra en aritmética escalable de números grandes.
- **Contrato Multiplicativo de Escala**: Valores vigentes derivados de la escala activa (factor de escala de ancho de rayo, factor de capacidad de succión y factor de escala operativo expuesto para futuros Drones Mineros Autónomos) que se combinan multiplicativamente con los niveles de mejora adquiridos en la Nave Nodriza sin modificarlos.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: El `100%` de las transiciones de Evolución de Escala (`1 → 2`, `2 → 3`, `3 → 4`, incluyendo saltos múltiples) se inician automáticamente sin interrumpir la incursión y completan la interpolación dentro de la duración configurada (`1.0` s por defecto, intervalo válido `0.8`–`1.2` s) con una desviación inferior al `2%` entre `30 FPS` y `144 FPS`.
- **SC-002**: En el `100%` de los cuadros evaluados (reposo, maniobra activa con ratón/teclado, transición en curso y picos de tiempo entre cuadros), el origen del rayo tractor coincide con la compuerta inferior del OVNI y su base inferior hace contacto limpio con el plano del terreno sin brechas ni penetración, y ni el encuadre ni el OVNI rebasan los bordes válidos del escenario 2.5D.
- **SC-003**: El `100%` de los eventos de Pausa durante una transición congelan el progreso, encuadre, proporciones y audio en el valor exacto del instante de pausa y completan exactamente el tiempo restante tras despausar sin saltos ni desincronización.
- **SC-004**: El `100%` de las operaciones de guardado y carga atómica preservan exactamente el nivel de escala (`1`–`4`) y el piso mínimo irreversible de Chatarra sin alterar preferencias globales; rejugar una zona inferior en `Escala 2+` inicia el `100%` de las veces directamente en la escala activa sin reproducir la transición; y Nueva Partida o Cosecha Total restauran `Escala 1` y encuadre `1x` en el `100%` de los casos.
- **SC-005**: El `100%` de las evoluciones a mitad de ronda mantienen el catálogo y bioma de la zona activa sin mezclar entidades ni chatarra de la zona siguiente en esa ronda, preservan intactos los niveles de mejoras adquiridas en la Nave Nodriza mediante composición multiplicativa exacta y no producen `NaN`, `INF`, `-INF` ni valores negativos en ninguna magnitud.

## Assumptions

- Los umbrales por defecto y reglas de desbloqueo de Chasis de `007a` (`400 M.I.` para Escala 2, `4.000 M.I.` para Escala 3 y `40.000 M.I.` para Escala 4) permanecen vigentes como base de progresión, actualizándose únicamente la duración autoritativa de transición visual de `0.6 s` (`007a`) a `1.0 s` por defecto (intervalo configurable `0.8`–`1.2 s`) en esta iteración.
- Las curvas de suavizado exactas (por ejemplo, curva de aceleración/desaceleración suave) y los factores numéricos concretos de cámara/tamaño por escala dentro de los límites del escenario 2.5D se calibrarán en la fase de planificación técnica (`/speckit-plan`) respetando la estricta positividad y crecimiento monotónico entre `Escala 1` y `Escala 4`.
- La configuración global de audio y accesibilidad (incluyendo volúmenes y Modo Gore Satírico) se mantiene separada del estado de partida guardada.

## Out of Scope

- Implementación de Drones Mineros Autónomos (esta iteración solo define y expone el contrato multiplicativo del factor de escala vigente que consumirán al implementarse).
- Árbol completo e interfaz de compra de mejoras de la Nave Nodriza (Ancho de Rayo, Fuerza de Succión, Chasis); solo se consumen los multiplicadores vigentes garantizando que no se sobrescriban.
- Implementación del flujo completo de Cosecha Total / Prestigio (solo se define el contrato de restablecimiento instantáneo a `Escala 1` y encuadre `1x` cuando dicho reinicio ocurra).
- Escenas jugables y arte final de Zona 3 y Zona 4 (aunque la configuración de factores y límites de `Escala 1` a `Escala 4` queda soportada).
- Nuevas amenazas, nueva inteligencia artificial enemiga o cambios al balance de daño y botín ya definido en `007b`.
