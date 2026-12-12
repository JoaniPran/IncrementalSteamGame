# Feature Specification: Ciclo Incursión y Nodriza MVP

**Feature Branch**: `[004-ciclo-incursion-nodriza]`

**Created**: 2026-12-10

**Status**: Draft

**Input**: User description: "Define la especificación funcional de producto para la iteración Ciclo Incursión & Nodriza MVP (SPEC-004), que cierra el bucle de recolección con un temporizador de ronda basado en Antimateria y habilita las dos primeras mejoras comprables de la Nave Nodriza (Fuerza de Succión y Metabolismo). Integra las historias 4.1.1, 4.1.2, 5.1.1 y 5.4.1."

## Clarifications

### Session 2026-12-10

- Q: ¿Qué dirección de redondeo debe aplicarse al calcular la recompensa de Biomasa = valorBase × factor de Metabolismo? → A: Hacia arriba (techo / ceil), garantizando que ningún valor positivo se trunque a 0.
- Q: ¿Cómo se traduce el nivel de Metabolismo en el factor multiplicador de Biomasa? → A: Lineal: factor = nivel (Nivel 1 → ×1.0, Nivel 2 → ×2.0, Nivel 3 → ×3.0, …).
- Q: ¿Cómo se traduce el nivel de Fuerza de Succión en la velocidad base de elevación de las presas? → A: Lineal aditivo: velocidad = velocidadBase × (1 + 0.25 × (nivel − 1)), es decir, +25 % por nivel (×1.0 en Nivel 1).
- Q: ¿Qué curva de coste rige el costo del siguiente nivel de cada mejora? → A: Geométrica ×1.5 por nivel: coste(nivel) = base × 1.5^(nivel − 1), con base inicial parametrizable.
- Q: ¿Qué disparadores de fin de ronda cubre esta iteración? → A: Solo el agotamiento de Antimateria (0 %). El aborto por Integridad 0 queda fuera de alcance; la secuencia de retirada se diseña reutilizable para ese disparador futuro.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Barra de combustible de Antimateria en el HUD (Priority: P1)

Como jugador de *bio-harvest* en Steam (Comandante del OVNI) durante una incursión activa, quiero visualizar en el HUD una barra de combustible de Antimateria que se consuma de forma continua y en tiempo real (con una capacidad base de 20 segundos ampliable mediante mejoras de la Nave Nodriza), para controlar en todo momento cuánto tiempo de vuelo efectivo me queda antes de tener que regresar a la Nave Nodriza.

**Why this priority**: La barra de Antimateria es el temporizador de ronda sobre el que se apoya todo el ciclo de incursión (US 4.1.1) y la condición de fin de ronda (US 4.1.2). Sin un temporizador visible, determinista y sin valores inválidos no existe el ciclo de recolección con retorno a la Nave Nodriza.

**Independent Test**: Puede probarse de manera independiente iniciando una incursión activa y verificando que la barra arranca al 100 %, desciende linealmente según el tiempo simulado, congela su valor exacto en Pausa y reanuda sin saltos, acota el descuento ante picos de delta entre cuadros y jamás presenta valores negativos ni inferiores a 0 %.

**Acceptance Scenarios**:

1. **Given** que el jugador inicia una incursión activa en cualquiera de las zonas (capacidad base de 20 segundos ampliable mediante mejoras de la Nave Nodriza), **When** comienza el despliegue, **Then** el HUD muestra una barra de combustible de Antimateria inicializada al 100 % que disminuye de forma continua y lineal conforme avanza el tiempo simulado de la incursión hasta alcanzar el 0 %.
2. **Given** que el jugador adquiere mejoras de capacidad de tanque (Batería Orgánica, contrato futuro) en la Nave Nodriza, **When** inicia una nueva incursión, **Then** la capacidad máxima de tiempo aumenta proporcionalmente y la barra del HUD arranca llena al 100 %, reflejando de forma precisa el porcentaje restante respecto al nuevo máximo.
3. **Given** que el jugador pausa la partida o abre un menú superpuesto durante una incursión, **When** la sesión entra en estado Pausado, **Then** el motor deja de descontar Antimateria manteniendo congelado el porcentaje exacto en el HUD, y reanuda el consumo de forma continua sin saltos ni pérdida de tiempo al volver a la incursión.
4. **Given** que ocurre una caída temporal de fotogramas (pico de tiempo transcurrido en un solo cuadro), **When** la simulación descuenta el combustible acumulado, **Then** acota el delta máximo procesado por cuadro y fija el límite inferior exacto en 0.0 segundos (0 %) para evitar valores negativos o desbordamientos visuales en la barra del HUD.

---

### User Story 2 - Finalización automática al agotarse la Antimateria (Priority: P1)

Como jugador de *bio-harvest* en Steam, quiero que la incursión finalice automáticamente cuando mi reserva de Antimateria llegue al 0 %, trasladándome de vuelta a la Nave Nodriza con los recursos obtenidos, para cerrar cada ciclo de recolección de forma fluida y pasar a invertir mi botín en mejoras.

**Why this priority**: Cierra el ciclo de incursión (US 4.1.2) convirtiendo el temporizador en un fin de ronda fluido con liquidación del botín. Sin este fin automático, el agotamiento de Antimateria no produce retorno a la Nave Nodriza ni consolidación de recursos, dejando el bucle económico incompleto.

**Independent Test**: Puede probarse de manera independiente llevando la Antimateria a 0 % con entidades suspendidas en el haz y proyectiles enemigos en pantalla, verificando el apagado del rayo tractor, el cese de las alarmas, el bloqueo de entradas, la liberación por gravedad de las presas no procesadas, la invulnerabilidad durante la retirada, la liquidación en Magnitud Escalable de Biomasa y Chatarra, la conservación del nivel de escala y el guardado atómico local.

**Acceptance Scenarios**:

1. **Given** que el jugador se encuentra en una incursión activa, **When** la reserva de Antimateria desciende hasta 0.0 segundos (0 %), **Then** el sistema apaga automáticamente el rayo tractor, detiene cualquier alarma sonora de combustible crítico, bloquea las entradas de vuelo y dispara la secuencia de retirada del OVNI hacia la órbita.
2. **Given** que una o más entidades se encontraban suspendidas en el aire siendo atraídas por el rayo en el instante exacto en que la Antimateria llega a 0 %, **When** el rayo se desactiva por fin de tiempo, **Then** dichas entidades quedan liberadas bajo gravedad (cayendo hacia el suelo) y no se contabilizan en el botín final, salvo aquellas que hayan alcanzado previamente la compuerta de procesamiento del OVNI.
3. **Given** que se inicia la secuencia de retirada hacia la Nave Nodriza por agotamiento de Antimateria, **When** transcurre la transición de salida, **Then** el OVNI entra en estado de invulnerabilidad total frente a proyectiles enemigos restantes en pantalla, para evitar que un impacto tardío dañe la nave, reste botín o interrumpa el cierre de ronda.
4. **Given** que se completa la secuencia de salida y carga la interfaz de la Nave Nodriza, **When** se cierra la liquidación de la incursión, **Then** el sistema suma los saldos netos recolectados de Biomasa y Chatarra al banco global mediante aritmética de Magnitud Escalable, conserva el nivel de escala alcanzado y dispara automáticamente el guardado atómico local en `user://saves/`.

---

### User Story 3 - Mejora Fuerza de Succión (Priority: P2)

Como jugador de *bio-harvest* en Steam, quiero invertir mis recursos recolectados en la Nave Nodriza para subir el nivel de la mejora de Fuerza de Succión del OVNI, para elevar más rápido a las presas hacia la compuerta inferior y lograr despegar objetos pesados o metálicos que antes ofrecían alta resistencia.

**Why this priority**: Es la mejora de la Nave Nodriza que potencia directamente el bucle de abducción ya establecido en SPEC-003 (elevación y despegue de presas pesadas). Es la primera mejora comprable del MVP y valida el flujo de compra reutilizable para el resto del catálogo.

**Independent Test**: Puede probarse de manera independiente comprando niveles de Fuerza de Succión con saldo suficiente y luego proyectando el rayo tractor sobre entidades estándar, medianas/grandes y metálicas/rocosas, verificando el descuento exacto del costo, el incremento de nivel, la actualización del costo siguiente, el guardado atómico, la mayor velocidad de ascenso, la menor penalización de peso y el despegue de objetos antes anclados.

**Acceptance Scenarios**:

1. **Given** que el jugador se encuentra en la pantalla de mejoras de la Nave Nodriza y cuenta con saldo suficiente de recursos (Biomasa / M.O.) igual o superior al costo del siguiente nivel de Fuerza de Succión, **When** confirma la compra de la mejora, **Then** el sistema descuenta el costo exacto expresado en Magnitud Escalable, incrementa en una unidad el nivel de la mejora, actualiza el costo del próximo nivel según su curva geométrica coste(nivel) = base × 1.5^(nivel − 1) y dispara el guardado automático seguro de la partida.
2. **Given** que el jugador incrementa el nivel de Fuerza de Succión, **When** inicia una nueva incursión en el entorno visual 2.5D (física 2D lateral sin carriles Z colisionables) y proyecta el rayo tractor vertical sobre la sombra proyectada del OVNI, **Then** las entidades abducibles ascienden verticalmente hacia la compuerta a una velocidad base superior según la regla lineal aditiva (velocidad = velocidadBase × (1 + 0.25 × (nivel − 1))), calculada de forma independiente a la tasa de fotogramas y con el intervalo entre cuadros acotado.
3. **Given** que el jugador mejora su Fuerza de Succión, **When** el rayo tractor interactúa con entidades medianas, grandes u objetos metálicos/rocosos, **Then** disminuye la proporción relativa entre el peso del objetivo y la potencia actual del OVNI, reduciendo el porcentaje de penalización de velocidad y permitiendo levantar objetos que antes permanecían anclados al suelo por exceso de peso.
4. **Given** que el saldo disponible es inferior al costo del siguiente nivel o la mejora ya alcanzó su nivel máximo configurado para la etapa actual, **When** el jugador visualiza o intenta accionar el botón de compra en la Nave Nodriza, **Then** el control permanece deshabilitado visualmente con el costo formateado de manera legible (K, M, B, T, etc.) y rechaza cualquier intento de compra sin alterar el saldo ni el estado de la partida.
5. **Given** que el jugador realiza un reinicio de ciclo mediante Prestigio / Cosecha Total en etapas avanzadas, **When** se ejecuta el reinicio de progreso estándar de la ronda, **Then** el nivel de Fuerza de Succión vuelve a su valor inicial base (Nivel 1) mientras conserva intactos los multiplicadores permanentes derivados de los Cromosomas Mutantes.

---

### User Story 4 - Mejora Metabolismo (Priority: P3)

Como jugador de *bio-harvest* en Steam, quiero invertir mis recursos recolectados en la Nave Nodriza para subir el nivel de la mejora de Metabolismo del OVNI, para multiplicar el rendimiento base de Biomasa (Materia Orgánica / M.O.) extraída de cada ser vivo abducido y acelerar significativamente la economía de mejoras orgánicas.

**Why this priority**: Aporta el multiplicador económico de Biomasa que acelera la progresión, complementando a Fuerza de Succión (que acelera el ritmo de captura). Es la segunda mejora del MVP y reutiliza el mismo flujo de compra, por lo que se prioriza tras validar el patrón con la mejora anterior.

**Independent Test**: Puede probarse de manera independiente comprando niveles de Metabolismo y procesando entidades orgánicas en la compuerta (incluidas las presas de categorías previas), verificando la multiplicación del valor base, el redondeo determinista sin truncar valores bajos, la combinación con los multiplicadores neutros de racha pura y Cromosomas, la no afectación de Chatarra ni de la pérdida por daño, y el reinicio a Nivel 1 por prestigio.

**Acceptance Scenarios**:

1. **Given** que el jugador se encuentra en la pantalla de mejoras de la Nave Nodriza y cuenta con saldo suficiente igual o superior al costo del siguiente nivel de Metabolismo, **When** confirma la compra de la mejora, **Then** el sistema descuenta el costo exacto expresado en Magnitud Escalable, incrementa en una unidad el nivel de la mejora, actualiza el costo del próximo nivel según su curva geométrica coste(nivel) = base × 1.5^(nivel − 1) y dispara el guardado automático seguro de la partida.
2. **Given** que el jugador posee un nivel mejorado de Metabolismo e inicia una incursión activa en el entorno visual 2.5D (física 2D lateral sin carriles Z colisionables), **When** una entidad orgánica ingresa en la compuerta inferior del OVNI y es procesada, **Then** el sistema multiplica el valor base de Biomasa de dicha entidad por el factor de Metabolismo igual al nivel (lineal: factor = nivel) utilizando aritmética de Magnitud Escalable, con redondeo determinista hacia arriba (techo) y sin truncar jamás valores bajos a 0.
3. **Given** que el jugador mantiene activa una Racha Pura orgánica o posee multiplicadores permanentes provenientes de Cromosomas Mutantes (ambos como contratos neutros en esta iteración), **When** procesa un ser vivo durante la incursión con la mejora de Metabolismo activa, **Then** el rendimiento final de Biomasa combina de forma determinista el valor base multiplicado por Metabolismo, el multiplicador de la racha vigente y los bonificadores permanentes activos, mostrando el monto resultante formateado de manera legible (K, M, B, T, etc.).
4. **Given** que el jugador abduce objetos metálicos o rocosos (Chatarra) o sufre un impacto enemigo que descuenta un porcentaje de Biomasa acumulada, **When** el sistema procesa dichas operaciones, **Then** la mejora de Metabolismo aplica exclusivamente a la extracción de Biomasa (M.O.), sin alterar el rendimiento base de Chatarra ni mitigar el porcentaje de pérdida por daño.
5. **Given** que el saldo disponible es inferior al costo del siguiente nivel o la mejora ya alcanzó su nivel máximo configurado, **When** el jugador visualiza o intenta accionar el botón de compra en la Nave Nodriza, **Then** el control permanece deshabilitado visualmente con el costo formateado de manera legible (K, M, B, T, etc.) y rechaza cualquier intento de compra sin alterar el saldo ni el estado de la partida.
6. **Given** que el jugador ejecuta un reinicio de ciclo mediante Prestigio / Cosecha Total, **When** se restablecen las mejoras estándar de la Nave Nodriza, **Then** el nivel de Metabolismo vuelve a su valor inicial base (Nivel 1), conservando únicamente las bonificaciones permanentes derivadas de los Cromosomas Mutantes.

---

### Edge Cases

- **0 % exacto con presas a punto de tocar la compuerta**: Si una presa está a pocos píxeles de la compuerta pero aún no entra en la zona de captura en el instante en que la Antimateria llega a 0 %, no se acredita Biomasa; la entidad se libera a caída libre y no se contabiliza en el botín.
- **Pico extremo de delta entre cuadros (*alt-tab*, suspensión del SO)**: El descuento de Antimateria se acota al techo por cuadro y se fija el suelo exacto en 0.0 s; el resto de la simulación (ascenso, caída libre, retirada) permanece coherente sin que las entidades atraviesen el suelo ni salten la compuerta.
- **Tres o más presas con porcentajes y magnitudes con decimales**: El redondeo determinista de Metabolismo garantiza que ninguna recompensa válida se trunque a 0 y que el valor final sea exacto y repetible en Magnitud Escalable.
- **Valores de Biomasa muy pequeños**: El redondeo determinista jamás trunca un valor positivo a 0; toda recompensa estrictamente positiva se acredita con su representación exacta.
- **Costo de mejora justo igual al saldo**: Cuando el saldo es exactamente igual al costo del siguiente nivel, la compra es válida y deja el saldo en 0 exacto, sin rechazos indebidos por redondeo.
- **Saldo insuficiente por una unidad mínima**: Si el saldo queda una unidad mínima por debajo del costo, el control permanece deshabilitado y la compra se rechaza sin alterar el estado.
- **Compra en el nivel máximo**: Al alcanzar el nivel máximo configurado, el control de compra queda deshabilitado y el costo no sigue creciendo indefinidamente.
- **Incremento de capacidad de tanque y nuevo máximo**: Si la capacidad máxima cambia entre incursiones (contrato futuro de Batería Orgánica), la barra debe arrancar al 100 % sobre el nuevo máximo sin arrastrar el porcentaje de la incursión anterior.
- **Reinicio de ciclo con mejoras subidas de nivel**: Tras un prestigio, las mejoras vuelven a Nivel 1 mientras los multiplicadores permanentes (Cromosomas) se conservan intactos y se reflejan en el rendimiento siguiente.
- **Coincidencia de fin de ronda con proyectiles en vuelo**: Un proyectil enemigo en tránsito al iniciarse la retirada no daña al OVNI invulnerable ni reduce el botín ni interrumpe la liquidación.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Durante toda incursión activa, el HUD DEBE mostrar una barra de combustible de Antimateria inicializada al 100 % de la capacidad máxima vigente y que disminuya de forma continua y lineal conforme avanza el tiempo simulado hasta alcanzar el 0 %.
- **FR-002**: La capacidad máxima de Antimateria DEBE ser parametrizable (base de 20 segundos) y ampliable mediante el contrato futuro de mejora de tanque (Batería Orgánica); la barra DEBE reflejar el porcentaje restante respecto al máximo vigente (arrancando al 100 % en cada nueva incursión).
- **FR-003**: Al entrar la sesión en estado Pausado (o al abrirse un menú superpuesto), el sistema DEBE dejar de descontar Antimateria, congelando el porcentaje exacto en el HUD, y reanudar el consumo continuo sin saltos ni pérdida de tiempo al volver a la incursión.
- **FR-004**: El descuento de Antimateria DEBE ser independiente de la tasa de fotogramas: DEBE acotar el delta máximo procesado por cuadro y fijar el límite inferior exacto en 0.0 segundos (0 %), sin generar jamás valores negativos ni desbordes visuales en la barra.
- **FR-005**: Cuando la reserva de Antimateria descienda hasta 0.0 segundos (0 %), el sistema DEBE apagar automáticamente el rayo tractor, detener cualquier alarma sonora de combustible crítico, bloquear las entradas de vuelo y disparar la secuencia de retirada del OVNI hacia la órbita. En esta iteración, el agotamiento de Antimateria es el único disparador automático de fin de ronda; el aborto por Integridad 0 (referenciado en SPEC-002/003) queda fuera de alcance y la secuencia de retirada se diseña reutilizable para ese disparador futuro.
- **FR-006**: Las entidades suspendidas en el haz en el instante del agotamiento DEBEN quedar liberadas bajo gravedad (cayendo hacia el suelo) y NO DEBEN contabilizarse en el botín final, salvo aquellas que hayan alcanzado previamente la compuerta de procesamiento del OVNI.
- **FR-007**: Durante la secuencia de retirada por agotamiento, el OVNI DEBE entrar en invulnerabilidad total frente a proyectiles enemigos restantes, de modo que un impacto tardío no dañe la nave, no reste botín ni interrumpa el cierre de ronda.
- **FR-008**: Al completarse la secuencia de salida y cargar la interfaz de la Nave Nodriza, el sistema DEBE sumar los saldos netos recolectados de Biomasa y Chatarra al banco global mediante aritmética de Magnitud Escalable, conservar el nivel de escala alcanzado y disparar automáticamente el guardado atómico local en `user://saves/`.
- **FR-009**: Para toda mejora de la Nave Nodriza (Fuerza de Succión y Metabolismo), con saldo suficiente (igual o superior al costo del siguiente nivel), al confirmar la compra el sistema DEBE descontar el costo exacto en Magnitud Escalable, incrementar en una unidad el nivel, actualizar el costo del próximo nivel según su curva geométrica coste(nivel) = base × 1.5^(nivel − 1) y disparar el guardado automático seguro de la partida.
- **FR-010**: Al incrementar el nivel de Fuerza de Succión, la velocidad base de elevación DEBE escalar de forma lineal aditiva según la regla velocidad = velocidadBase × (1 + 0.25 × (nivel − 1)) (×1.0 en Nivel 1, +25 % por nivel), y la velocidad resultante DEBE calcularse de forma independiente a la tasa de fotogramas y con el intervalo entre cuadros acotado.
- **FR-011**: Al incrementar el nivel de Fuerza de Succión, DEBE disminuir la proporción relativa entre el peso del objetivo y la potencia del OVNI, reduciendo el porcentaje de penalización de velocidad y permitiendo levantar objetos medianos, grandes o metálicos/rocosos que antes permanecían anclados por exceso de peso.
- **FR-012**: Cuando el saldo sea inferior al costo del siguiente nivel o la mejora haya alcanzado su nivel máximo configurado, el control de compra DEBE permanecer deshabilitado visualmente, mostrar el costo formateado de manera legible (K, M, B, T, etc.) y rechazar cualquier intento de compra sin alterar el saldo ni el estado de la partida.
- **FR-013**: Al procesar una entidad orgánica en la compuerta, el sistema DEBE multiplicar su valor base de Biomasa por el factor de Metabolismo igual al nivel (lineal: factor = nivel, siendo ×1.0 en Nivel 1) utilizando aritmética de Magnitud Escalable, con redondeo determinista hacia arriba (techo) y sin truncar jamás valores bajos a 0.
- **FR-014**: El rendimiento final de Biomasa DEBE combinar de forma determinista el valor base multiplicado por Metabolismo, el multiplicador de la racha vigente (contrato neutro) y los bonificadores permanentes activos (contrato neutro de Cromosomas Mutantes), mostrando el monto resultante formateado de manera legible (K, M, B, T, etc.).
- **FR-015**: La mejora de Metabolismo DEBE aplicar exclusivamente a la extracción de Biomasa (M.O.), sin alterar el rendimiento base de Chatarra ni mitigar el porcentaje de pérdida por daño enemigo.
- **FR-016**: Al ejecutarse un reinicio de ciclo mediante Prestigio / Cosecha Total, las mejoras de Fuerza de Succión y Metabolismo DEBEN volver a su nivel inicial base (Nivel 1), conservando únicamente los multiplicadores permanentes derivados de los Cromosomas Mutantes (contrato neutro).
- **FR-017**: Toda aritmética económica y temporal involucrada (Antimateria, Biomasa, Chatarra, costos y niveles) DEBE usar Magnitud Escalable determinista y no negativa, rechazando o saneando de forma explícita cualquier valor `NaN`, infinito o negativo, sin propagación silenciosa.

### Scope Boundaries *(Fuera de Alcance de esta Iteración)*

- **SB-001**: Queda fuera de alcance el catálogo definitivo y la interfaz completa de mejoras de la Nave Nodriza más allá de Fuerza de Succión y Metabolismo, incluyendo la mejora de capacidad de tanque «Batería Orgánica» (se modela como contrato futuro con capacidad base de 20 segundos), las mejoras de Chasis/capacidad de peso (US 2.2.4) y las variantes/paletas completas de sobrecarga (US 2.2.2). La UI de la Nave Nodriza filtra las semillas placeholder del catálogo (`bio_seed_01`, `eng_seed_01`, `gen_seed_01`) y muestra únicamente las mejoras activas de esta iteración (Fuerza de Succión y Metabolismo).
- **SB-002**: Quedan fuera de alcance la Racha Pura orgánica (US 3.1.4), la recolección/contador de Chatarra inorgánica (US 3.2.1), el combate y daño enemigo (US 4.3.1) y el consiguiente aborto por Integridad 0, los enemigos convertidos en presas (US 4.2.3), el sistema completo de Cromosomas Mutantes / Prestigio, el `Swarm Pooling` y oleadas continuas (US 3.3.2), el interruptor UI de disparo automático (US 5.3.1) y la progresión hacia Zona 2+; todos ellos se conectan únicamente mediante contratos parametrizados con valores neutros funcionales para Escala 1.

### Key Entities *(include if feature involves data)*

- **Reserva de Antimateria (temporizador de incursión)**: Estado de la incursión activa compuesto por `capacidad máxima` (segundos, parametrizable, base 20 s), `Antimateria restante` (Magnitud Escalable no negativa, suelo exacto 0.0 s) y `estado de drenado` (`activo` o `pausado`), fuente del porcentaje mostrado en la barra del HUD.
- **Estado de Incursión y HUD**: Registro en tiempo real que integra la barra de Antimateria junto a los indicadores existentes (`Zona`, `Integridad` del OVNI, `Biomasa` acumulada y `racha de abducción manual`), así como el saldo de `Chatarra` acumulada pendiente de liquidación.
- **Mejora de Nave Nodriza**: Entidad de progresión compuesta por `identificador` (Fuerza de Succión o Metabolismo), `nivel` (entero, base 1), `costo del siguiente nivel` (Magnitud Escalable, según curva de progresión) y `efecto` parametrizado (factor de velocidad de succión / factor multiplicador de Biomasa).
- **Liquidación de Incursión**: Registro de cierre de ronda que consolida los `saldos netos de Biomasa y Chatarra` hacia el banco global (Magnitud Escalable), preservando el `nivel de escala` alcanzado y disparando el guardado atómico local.
- **Entidad Orgánica Abducible** (existente de SPEC-003): Elemento de fauna caracterizado por `relación de peso`, `multiplicador de tamaño`, `BiomasaBase` y `estado de ciclo`; su valor de Biomasa se ve afectado por el factor de Metabolismo al procesarse en la compuerta.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: El `100 %` de las incursiones activas muestran la barra de Antimateria arrancando al `100 %` y descendiendo de forma continua y lineal hasta `0 %`, con `0` valores negativos, `0` desbordes visuales y un suelo exacto de `0.0` segundos en toda la duración de la ronda.
- **SC-002**: En pruebas comparativas entre `30 FPS` y `144 FPS` (incluyendo picos simulados de retardo entre cuadros y suspensiones tipo *alt-tab*), el descuento acumulado de Antimateria y la evolución de la barra son idénticos dentro de tolerancia, con `0` valores negativos y `0` pérdidas de tiempo al pausar y reanudar.
- **SC-003**: El `100 %` de los eventos de agotamiento (0 %) disparan la secuencia completa de fin de ronda: apagado del rayo tractor, cese de alarmas, bloqueo de entradas, invulnerabilidad durante la retirada y liberación por gravedad de las entidades suspendidas; el `100 %` de las presas no procesadas quedan excluidas del botín y el `100 %` de las ya procesadas se conservan.
- **SC-004**: El `100 %` de las liquidaciones de incursión suman exactamente los saldos netos de Biomasa y Chatarra al banco global en Magnitud Escalable, conservan el nivel de escala y completan un guardado atómico local sin corrupción ni escrituras parciales.
- **SC-005**: El `100 %` de las compras válidas de Fuerza de Succión y Metabolismo descuentan el costo exacto, incrementan el nivel en una unidad y actualizan correctamente el costo siguiente; el `100 %` de los intentos inválidos (saldo insuficiente o nivel máximo) son rechazados sin alterar el saldo ni el estado, mostrando el costo formateado (K, M, B, T, etc.).
- **SC-006**: El `100 %` de los procesamientos orgánicos en compuerta aplican el factor de Metabolismo con redondeo determinista (sin truncar a 0 ningún valor positivo) y el rendimiento final combina de forma exacta los multiplicadores neutros; el `100 %` de las operaciones de Chatarra y de pérdida por daño permanecen inalteradas por el Metabolismo.
- **SC-007**: Tras un reinicio de ciclo (Prestigio / Cosecha Total), el `100 %` de las mejoras vuelven a Nivel 1 conservando únicamente los multiplicadores permanentes de Cromosomas Mutantes (neutros en esta iteración).

## Assumptions

- La capacidad base de Antimateria es de `20` segundos y permanece como contrato parametrizado ampliable; la mejora de tanque «Batería Orgánica» queda fuera de alcance en esta iteración (decisión de alcance confirmada).
- Las mecánicas referenciadas de otras historias —Racha Pura (US 3.1.4), recolección de Chatarra (US 3.2.1), daño enemigo (US 4.3.1), enemigos convertidos en presas (US 4.2.3) y Cromosomas Mutantes / Prestigio— se modelan como contratos parametrizados con valores neutros funcionales para Escala 1 (racha pura inactiva, Cromosomas neutros, sin Chatarra recolectable ni daño enemigo), siguiendo el patrón de SPEC-003 (SB-001/SB-002).
- La secuencia de retirada por agotamiento formaliza y completa el disparador de fin de ronda ya contemplado en SPEC-002 (apagado del rayo y bloqueo de entradas), añadiendo invulnerabilidad y liquidación del botín.
- El procesamiento en compuerta, la `racha de abducción manual` y el `MultiplicadorMetabolismo` parten de los contratos establecidos en SPEC-003; esta iteración convierte `PotenciaSuccion` y `Metabolismo` en mejoras reales con niveles y curva de coste.
- La regla de formato numérico (estándar por debajo de `1.000.000` y notación compacta legible K/M/B/T en adelante) y el guardado atómico local en `user://saves/` heredan las definiciones canónicas de SPEC-001.
- La barra de Antimateria complementa el indicador existente de `Antimateria restante` del HUD base, presentándolo como barra con consumo continuo en tiempo real.
