# Research & Technical Decisions: Desplazamiento del OVNI y Proyección del Rayo Tractor

**Feature**: `002-ufo-flight-tractor-beam` | **Date**: 2026-12-08 | **Spec**: [spec.md](./spec.md)

## 1. Seguimiento exponencial del cursor independiente de FPS

- **Decision**: Utilizar interpolación exponencial continua con factor `alpha = 1.0 - exp(-responsiveness * dt_clamped)` sobre el `delta` acotado por `SimulationEngine.MAX_FRAME_DELTA` (`0.25 s`), evaluando la velocidad efectiva `velocity = (next_pos - current_pos) / dt_clamped` y fijando `position = target_pos` y `velocity = Vector2.ZERO` cuando `current_pos.distance_to(target_pos) < 2.0` píxeles.
- **Rationale**: `lerp(pos, target, k * dt)` depende de la tasa de fotogramas y puede divergir o volverse inestable en picos de cuadro. `1.0 - exp(-r * dt)` es la solución analítica exacta de una ecuación diferencial de primer orden, por lo que `30 FPS` y `144 FPS` convergen a la misma trayectoria y distancia en cualquier instante `t`. La zona muerta `< 2.0 px` elimina el *jitter* de punto flotante cuando el cursor está quieto.
- **Alternatives considered**:
  - `lerp` lineal por frame (`k * dt`): descartado por dependencia directa de FPS y riesgo de sobrepaso si `dt` crece.
  - Simulación solo en ticks fijos de `20 Hz` (`FIXED_TICK_SECONDS = 0.05`): descartado para el movimiento visual del OVNI porque a `60–144 Hz` produciría micro-escalonamiento perceptible; en su lugar, el dominio puro recibe `dt_clamped` por frame (acotado y determinista) para el cálculo cinemático continuo sin perder la prueba unitaria `30 FPS` vs `144 FPS`.

## 2. Transición dinámica Mouse ↔ Teclado (`WASD` / Flechas) y escalado por zoom

- **Decision**: Modelar un estado explícito de modo de control (`ControlMode.MOUSE` | `ControlMode.KEYBOARD`) dentro del dominio puro (`UfoFlightState`). Al recibir un vector direccional de teclado no nulo (normalizado con `input_dir.normalized()`), cambiar a `ControlMode.KEYBOARD`, acelerar suavemente hacia `max_speed_scaled` y al soltar todas las teclas desacelerar suavemente hacia `Vector2.ZERO` manteniendo la posición alcanzada (sin volver al cursor quieto). Guardar `last_mouse_world_pos` al entrar en modo teclado y solo retornar a `ControlMode.MOUSE` cuando el desplazamiento del cursor supere el umbral anti-vibración (`4.5 px` en pantalla / mundo base). Escalar la velocidad máxima y aceleración por `1.0 / framing_scale` cuando `framing_scale < 1.0` (Zoom Out) para mantener constante el tiempo de cruce de punta a punta del área visible.
- **Rationale**: Evita saltos bruscos hacia un cursor olvidado en otra esquina de la pantalla y protege contra vibraciones involuntarias del mouse en el escritorio (`< 4.5 px`). El escalado inverso respecto a `framing_scale` (`zoom`) garantiza que al alejar la cámara (`zoom = 0.5`), el ancho visible en coordenadas del mundo se duplica y la rapidez en mundo también se duplica, manteniendo idéntico el tiempo de recorrido pantalla-a-pantalla.
- **Alternatives considered**:
  - Retomar modo mouse ante cualquier cambio de `1 px`: descartado por ser vulnerable a micro-vibraciones del sensor óptico del mouse.
  - Velocidad constante en unidades del mundo sin escalar por `framing_scale`: descartado porque haría que el OVNI se sienta cada vez más lento al evolucionar de escala y alejar la cámara.

## 3. Franja aérea segura y proyección pantalla → mundo con `Camera2D`

- **Decision**: Definir `SafeAirspaceBounds` en coordenadas del mundo en función de `ground_y` (`820.0` en `Zona 1`), el rectángulo visible del viewport (`1920x1080`) y `framing_scale`: `min_y` (techo visible + margen superior HUD), `max_y = ground_y - min_altitude_above_ground`, y `[min_x, max_x]` dentro de los márgenes laterales visibles. La capa de presentación convierte la posición del mouse en viewport a mundo usando `get_canvas_transform().affine_inverse() * viewport_mouse_pos` (o `get_global_mouse_position()` sobre el `Node2D` del mundo) y el dominio puro acota cualquier objetivo fuera de `SafeAirspaceBounds` mediante `clampf`.
- **Rationale**: Garantiza que aunque el cursor salga de la ventana o apunte sobre el terreno (`y >= ground_y`), el OVNI nunca toque ni atraviese el suelo ni se salga del área visible.
- **Alternatives considered**:
  - `StaticBody2D` / `CharacterBody2D` con colisión física contra el suelo: descartado porque violaría la separación pura de `src/core/` (Principio I) y añadiría dependencia de `PhysicsServer2D` para un simple acotamiento rectangular.

## 4. Geometría del rayo tractor: columna rectangular uniforme rotada y recorte en suelo

- **Decision**: Modelar el rayo tractor en `TractorBeamState` como un segmento central que nace en `hatch_origin` (posición de la compuerta inferior rotada según `tilt_angle`) con dirección unitaria `dir = Vector2.DOWN.rotated(tilt_angle)`. Como `tilt_angle` está acotado a ángulos de inclinación lateral donde `dir.y > 0`, la intersección exacta con la línea horizontal `y = ground_y` es `t_hit = (ground_y - hatch_origin.y) / dir.y` y `ground_contact_point = hatch_origin + dir * t_hit`. El volumen de detección es una columna rectangular uniforme (OBB — *Oriented Bounding Box*) centrada en el eje del rayo de ancho `effective_width` y longitud `t_hit`. La prueba de inclusión de una entidad abducible en `(entity_pos)` transforma el vector `entity_pos - hatch_origin` a coordenadas locales del rayo (`proj_along = delta.dot(dir)`, `proj_perp = abs(delta.dot(perp))`), verificando `0.0 <= proj_along <= t_hit` y `proj_perp <= effective_width * 0.5`.
- **Rationale**: Es 100% pura (`RefCounted`, sin `Area2D` ni `RayCast2D` requeridos en `src/core/`), determinista, extensible a rotación exacta por `tilt_angle`, y garantiza que el visual `Polygon2D` del haz y el anillo de contacto en `ground_contact_point` coincidan al píxel con el volumen lógico de detección.
- **Alternatives considered**:
  - `Area2D` con `CollisionShape2D` en la escena para detectar entidades: descartado como fuente de verdad porque impediría probar la geometría y el recorte en suelo al 100% en GUT headless sin instanciar escenas.

## 5. Ciclo de vida del rayo, `require_fresh_press` y bucle SFX

- **Decision**: Implementar una máquina de 4 estados en `TractorBeamState`: `OFF`, `DEPLOYING` (duración `< 0.1 s`, ej. `0.06 s`), `ACTIVE` y `RETRACTING` (duración `< 0.08 s`, ej. `0.05 s`). El área efectiva de detección se habilita desde que inicia `DEPLOYING` / `ACTIVE` y se desactiva de inmediato al pasar a `RETRACTING` o `OFF`, liberando las entidades retenidas (`beam_entities_released`). Agregar el guard `require_fresh_press: bool` que se activa al iniciar la incursión y cada vez que ocurre un bloqueo (`is_paused`, `Mothership`, `antimatter <= 0`, `integrity <= 0`): mientras `require_fresh_press` sea `true`, mantener presionado clic/espacio no enciende el rayo hasta observar una liberación previa (`input_held == false`) seguida de una nueva pulsación (`input_held == true`). En `IncursionZone1`, un `AudioStreamPlayer` asignado al bus `GameSession.BUS_SFX` reproduce un bucle sintetizado/procedimental o recurso `.wav`/`.ogg` tipo theremin mientras el rayo está en `DEPLOYING`/`ACTIVE` y se detiene al instante al entrar en `RETRACTING`/`OFF`.
- **Rationale**: Cumple con todos los umbrales temporales (`< 0.1 s`, `< 0.08 s`) y evita activaciones accidentales al hacer clic en "Iniciar Incursión" o cerrar el menú de Pausa.
- **Alternatives considered**:
  - `Tween` de Godot para los tiempos de despliegue/retracción: descartado en el núcleo porque el `Tween` vive en el `SceneTree`; el progreso normalizado `[0.0, 1.0]` se calcula en `TractorBeamState` dentro de `src/core/` y la escena simplemente interpola su opacidad/escala visual con ese valor.
