# Data Model: Desplazamiento del OVNI y Proyección del Rayo Tractor

**Feature**: `002-ufo-flight-tractor-beam` | **Date**: 2026-12-08 | **Spec**: [spec.md](./spec.md)

Todas las entidades descritas aquí residen en `res://src/core/simulation/` como clases puras `RefCounted` en GDScript 4.4+ estrictamente tipado.

---

## 1. `SafeAirspaceBounds` (Value Object / `RefCounted`)

Representa los límites válidos del cielo 2D dentro del área visible para una escala/zoom dado.

| Campo | Tipo | Invariante | Descripción |
|-------|------|------------|-------------|
| `min_x` | `float` | `< max_x` | Margen izquierdo válido dentro del área visible |
| `max_x` | `float` | `> min_x` | Margen derecho válido dentro del área visible |
| `min_y` | `float` | `< max_y` | Techo superior válido (debajo del HUD superior) |
| `max_y` | `float` | `== ground_y - min_altitude_above_ground` | Altitud mínima segura sobre la línea del suelo (`max_y < ground_y`) |
| `ground_y` | `float` | `> max_y` | Coordenada Y continua de la superficie del suelo (`820.0` en Zona 1) |
| `horizontal_bounded` | `bool` | `true` | Cuando es `false`, `clamp_position` deja pasar `pos.x` sin acotar (solo acota `pos.y`) y `contains` ignora el eje `x`; habilita el vuelo horizontal ilimitado de **FR-015** |

**Operación clave**:
- `clamp_position(pos: Vector2) -> Vector2`: acota `pos.x` a `[min_x, max_x]` (solo si `horizontal_bounded`) y `pos.y` a `[min_y, max_y]`, rechazando `NaN`/`INF` hacia el centro seguro.
- `contains(pos: Vector2) -> bool`: verifica pertenencia; el eje `x` solo se comprueba si `horizontal_bounded`.
- `from_viewport(viewport_size: Vector2, framing_scale: float, ground_y: float, ..., horizontal_bounded: bool = true) -> SafeAirspaceBounds`: recalcula los límites visibles cuando cambia `framing_scale`, preservando `horizontal_bounded`.

---

## 2. `UfoFlightState` (`RefCounted`)

Estado espacial y cinemático del OVNI durante una incursión activa.

| Campo | Tipo | Valor Inicial | Invariante |
|-------|------|---------------|------------|
| `position` | `Vector2` | `IncursionSession.ZONE_1_UFO_SPAWN_ANCHOR` `(960.0, 140.0)` | Siempre dentro de `SafeAirspaceBounds` |
| `velocity` | `Vector2` | `Vector2.ZERO` | Exactamente `Vector2.ZERO` si `distance < 2.0 px` en modo mouse o tras desacelerar en modo teclado |
| `control_mode` | `ControlMode` (`MOUSE = 0`, `KEYBOARD = 1`) | `ControlMode.MOUSE` | Cambia a `KEYBOARD` ante vector de teclado `!= Vector2.ZERO`; vuelve a `MOUSE` solo si el cursor supera `4.5 px` desde `keyboard_entry_mouse_pos` |
| `target_world_pos` | `Vector2` | `position` | Último objetivo acotado del cursor |
| `keyboard_entry_mouse_pos` | `Vector2` | `position` | Posición del cursor registrada al activar modo teclado (para evaluar umbral `4.5 px`) |
| `tilt_angle_rad` | `float` | `0.0` | Inclinación lateral del casco, **derivada automáticamente** de `velocity.x` en `step()` (suavizado exponencial `k≈8`); `set_tilt_angle` conserva el clamp duro `[-0.6, 0.6]` rad |
| `framing_scale` | `float` | `1.0` | Factor de escala/zoom vigente (`> 0.0`, contrato para US `3.2.4`) |
| `speed_multiplier` | `float` | `1.0` | Multiplicador de velocidad aplicado durante abducción activa (`0.40` en `ABDUCTING`, `1.0` en reposo); lo fija `IncursionSession.step_frame` |
| `current_altitude_offset_y` | `float` | `0.0` | Offset vertical actual por escala (Y negativo = más alto sobre el suelo), interpolado suavemente hacia `target_altitude_offset_y` en `step()` |
| `target_altitude_offset_y` | `float` | `0.0` | Offset vertical objetivo según `SCALE_ALTITUDE_OFFSETS` (`1: 0.0`, `2: -40.0`, `3: -85.0`, `4: -135.0`); `snap` al iniciar incursión en Escala `>= 2` |

**Constantes de tuning**:
- `CURSOR_STOP_THRESHOLD_PX: float = 2.0` (zona muerta sin *jitter*)
- `MOUSE_RETAKE_THRESHOLD_PX: float = 4.5` (umbral anti-vibración para retomar modo mouse)
- `CURSOR_RESPONSIVENESS: float = 14.0` (tasa exponencial independiente de FPS)
- `BASE_KEYBOARD_MAX_SPEED: float = 760.0` (px/s en `framing_scale = 1.0`, escalada por `1.0 / framing_scale`)
- `BASE_KEYBOARD_ACCEL: float = 6000.0` (px/s² en `framing_scale = 1.0`, escalada por `framing_scale`; en contra-giro horizontal usa `decel + accel · 0.5`)
- `BASE_KEYBOARD_DECEL: float = 4200.0` (px/s² en `framing_scale = 1.0`, escalada por `1.0 / framing_scale`)
- `TILT_PER_SPEED: float = 0.00045` (rad por px/s de `velocity.x`)
- `MAX_DERIVED_TILT_RAD: float = 0.35` (tope del tilt auto-derivado)
- `TILT_SMOOTHNESS: float = 8.0` (tasa exponencial del suavizado de tilt)
- `SCALE_ALTITUDE_OFFSETS: Dictionary = {1: 0.0, 2: -40.0, 3: -85.0, 4: -135.0}` (offset Y base por escala; negativo = mayor altura)
- `ALTITUDE_SMOOTHNESS: float = 5.0` (tasa exponencial de transición suave de altura al subir de escala; la sombra del OVNI permanece siempre anclada en `(ufo.position.x, ground_z)`)

---

## 3. `TractorBeamState` (`RefCounted`)

Estado operativo, ciclo de vida temporal y geometría del rayo tractor.

| Campo | Tipo | Valor Inicial | Invariante |
|-------|------|---------------|------------|
| `phase` | `BeamPhase` (`OFF = 0`, `DEPLOYING = 1`, `ACTIVE = 2`, `RETRACTING = 3`) | `BeamPhase.OFF` | Solo `DEPLOYING`/`ACTIVE` habilitan `is_suction_enabled()` |
| `phase_progress` | `float` | `0.0` | Normalizado en `[0.0, 1.0]` (`0.0` en `OFF`, `1.0` en `ACTIVE`) |
| `auto_fire_enabled` | `bool` | `false` | Contrato para US `5.3.1` |
| `require_fresh_press` | `bool` | `true` | Se activa al iniciar incursión y tras cualquier bloqueo; exige `input_held == false` antes de aceptar un nuevo `input_held == true` |
| `hatch_local_offset` | `Vector2` | `Vector2(0.0, 24.0)` | Anclaje de la compuerta inferior en coordenadas locales del OVNI |
| `effective_width` | `float` | `88.0` | Ancho horizontal inferior del cono/tubo de captura (`DEFAULT_EFFECTIVE_WIDTH = DEFAULT_TOP_WIDTH = 88.0` en Nivel 1 tubo vertical; escala multiplicativamente con `ufo_visual_scale` y `beam_width_factor` hasta el `45%` del ancho visible de cámara) |
| `top_width` | `float` | `88.0` | Ancho de la base superior (compuerta del OVNI) del trapecio visual (`DEFAULT_TOP_WIDTH = 88.0` en Nivel 1; parametrizable vía `set_tractor_beam_params`); la contención física interpola `width_at_height_t(t) = lerp(effective_width, top_width, t)` y exige `world_point.y >= hatch_world_origin.y` |
| `effective_depth` | `float` | `72.0` | Profundidad proyectada en el eje Z (`DEFAULT_TOP_DEPTH = 72.0`, escalada con `ufo_visual_scale` y `beam_width_factor`, acotada al `100%` de la franja jugable Z = `400.0` px); paridad 1:1 con la elipse suave de `48` segmentos de `%BeamGroundRing` |
| `effective_vertical_reach` | `float` | `720.0` | Alcance efectivo para cálculo de fuerza/efectividad de succión (`> 0.0`, contrato para US `6.1.2`, no recorta el haz visual antes del suelo) |
| `beam_tilt_angle_rad` | `float` | `0.0` | Ángulo del eje del rayo tras acople `0.5` y suavizado exponencial (`k≈10`), acotado a `±0.18 rad` |
| `hatch_world_origin` | `Vector2` | `(960.0, 164.0)` | `ufo_pos + hatch_local_offset.rotated(beam_tilt_angle_rad)` |
| `beam_direction` | `Vector2` | `Vector2.DOWN` | `Vector2.DOWN.rotated(beam_tilt_angle_rad)` (eje de captura inclinado) |
| `ground_contact_point` | `Vector2` | `(960.0, 820.0)` | Ancla vertical de sombra/anillo/cámara: `(ufo_pos.x, ground_y)` (NO rota con el tilt) |
| `beam_axis_ground_intersect` | `Vector2` | `(960.0, 820.0)` | Intersección del eje inclinado del rayo con `ground_y` (recorte del polígono) |
| `beam_length` | `float` | `656.0` | Distancia `hatch_world_origin` → `beam_axis_ground_intersect` (`>= 0.0`) |
| `captured_entity_ids` | `Array[StringName]` | `[]` | Entidades detectadas dentro de la columna; se vacía y notifica liberación al pasar a `RETRACTING` / `OFF` |
| `is_overloaded` | `bool` | `false` | `true` cuando al menos una entidad orgánica en el haz supera `max_weight_capacity`; lo fija `AbductionLoopController` cada frame |
| `has_active_prey` | `bool` | `false` | `true` cuando existe al menos una presa en `ABDUCTING`; lo fija `AbductionLoopController` cada frame (gobierna gradiente vs. color de reposo) |
| `active_radial_efficiency` | `float` | `1.0` | Eficiencia radial **mínima** entre las presas en `ABDUCTING` (`[0.25, 1.0]`, la de mayor esfuerzo); `1.0` cuando no hay presas; alimenta `suction_color(...)` |

**Constantes de tuning (acople de tilt y gradiente radial)**:
- `BEAM_TILT_COUPLING: float = 0.5` (acople multiplicativo `beam_angle = tilt · 0.5`)
- `MAX_BEAM_TILT_RAD: float = 0.18` (tope del ángulo del eje del rayo)
- `BEAM_TILT_SMOOTHNESS: float = 10.0` (tasa exponencial del suavizado del ángulo del rayo)
- `RADIAL_EDGE_FLOOR: float = 0.25` (piso de eficiencia radial en el borde lateral)
- `RADIAL_FALLOFF_EXPONENT: float = 2.0` (exponente de la caída cuadrática)
- `SUCTION_COLOR_ORANGE: Color = Color(1.0, 0.45, 0.10)` (naranja, borde / eficiencia mínima `0.25`)
- `SUCTION_COLOR_YELLOW: Color = Color(1.0, 0.90, 0.15)` (amarillo, eficiencia media `0.625`)
- `SUCTION_COLOR_GREEN: Color = Color(0.20, 0.95, 0.55)` (verde, eje central / eficiencia máxima `1.0`)
- `OVERLOAD_COLOR: Color = Color(1.0, 0.25, 0.18)` (rojo de sobrecarga global, solo haz + anillo)

**Operaciones puras clave (testeables)**:
- `coupled_beam_angle(tilt: float) -> float`: `clampf(tilt · BEAM_TILT_COUPLING, −MAX_BEAM_TILT_RAD, MAX_BEAM_TILT_RAD)`.
- `radial_efficiency(effort: float) -> float`: `RADIAL_EDGE_FLOOR + (1 − RADIAL_EDGE_FLOOR)·(1 − effort)^RADIAL_FALLOFF_EXPONENT`.
- `suction_color(efficiency: float) -> Color`: gradiente continuo de 3 puntos claveado en `radial_efficiency ∈ [0.25, 1.0]` — `naranja` en `0.25`, `amarillo` en `0.625` (punto medio), `verde` en `1.0`; interpolación lineal por tramos (`clampf` fuera de rango).
- `get_radial_effort(world_point) -> float`: esfuerzo lateral normalizado `[0, 1]` (`0` eje, `1` borde).
- `is_point_in_beam(world_point, body_radius = 0.0) -> bool`: `lateral <= ancho/2 + radio_cuerpo`.
- `get_suction_effectiveness_at(world_point, min_floor = 0.20, body_radius = 0.0) -> float`: `vertical · radial`.
- `get_beam_trapezoid_vertices() -> PackedVector2Array`: calcula los `4` vértices del trapecio visual (orden `[top_left, top_right, bottom_right, bottom_left]`) a partir de la geometría vigente. Base superior centrada en `hatch_world_origin` con semiancho `top_width/2` orientada perpendicular a `beam_direction` (vector `right = (beam_direction.y, −beam_direction.x)`); base inferior centrada en `hatch_world_origin.lerp(beam_axis_ground_intersect, phase_progress)` con borde horizontal y semiancho `lerpf(top_width/2, effective_width/2, phase_progress)`. Retorna `PackedVector2Array()` vacío si `beam_length <= 0` o algún ancho `<= 0`.

**Transiciones de estado**:
```text
OFF ──(input_valid && !blocked)──> DEPLOYING (< 0.1 s, ej. 0.06 s) ──(progress >= 1.0)──> ACTIVE
ACTIVE / DEPLOYING ──(input_released && !auto_fire)──> RETRACTING (< 0.08 s, ej. 0.05 s) ──(progress <= 0.0)──> OFF
CUALQUIERA ──(blocked: pause / mothership / antimatter==0 / integrity==0)──> OFF (inmediato, require_fresh_press = true)
```

---

## 4. Extensión de `IncursionSession` (`src/core/simulation/incursion_session.gd`)

Se integra limpiamente con la iteración `001` sin romper su contrato previo:
- `flight_state: UfoFlightState`
- `beam_state: TractorBeamState`
- `airspace_bounds: SafeAirspaceBounds`
- `is_paused: bool = false`
- `step_frame(dt: float, mouse_world_pos: Vector2, keyboard_dir: Vector2, beam_held: bool) -> Array[StringName]` (retorna los IDs de entidades liberadas si el rayo se desactivó en este frame; acota `dt` con `SimulationEngine.MAX_FRAME_DELTA`).
- `set_paused(paused: bool) -> Array[StringName]` (al pausar, congela vuelo y fuerza `beam_state.force_off()`).
- Sincroniza `tractor_beam_active = beam_state.is_suction_enabled()` para mantener 100% compatibilidad con la iteración `001`.

---

## 5. `CameraHorizontalFollow` (`RefCounted`)

Política pura de seguimiento horizontal de cámara con **deadzone del tercio central** (regla formal **FR-014**). Reside en `res://src/core/simulation/camera_horizontal_follow.gd` y centraliza toda la matemática de seguimiento para que `IncursionZone1` solo aplique el resultado a `_zone_camera.position.x`.

| Campo | Tipo | Valor Inicial | Invariante |
|-------|------|---------------|------------|
| `viewport_half_width` | `float` | `960.0` | `> 0.0` (medio ancho visible en unidades de mundo, ya ajustado por `zoom`) |
| `smoothness` | `float` | `11.0` | `> 0.0` (tasa del suavizado exponencial `1 − exp(−smoothness·dt)`; espejo de `CAMERA_FOLLOW_SMOOTHNESS = 11.0` en `IncursionZone1`) |
| `world_min_x` | `float` | `0.0` | `<= world_max_x` |
| `world_max_x` | `float` | `3840.0` | `>= world_min_x` |
| `world_bounded` | `bool` | `true` | Cuando es `false`, `get_clamped_camera_x` devuelve `x` sin acotar (cámara horizontal ilimitada de **FR-015**) |

**Constantes de tuning**:
- `DEADZONE_CENTER_FRACTION: float = 0.15` (zona muerta central reducida; media zona muerta = `viewport_half_width · 0.15` = `±144 px` en 1920 px).
- `MAX_STEP_DELTA: float = 0.1` (techo por frame para el suavizado, igual al clamp original de cámara).

**Resultado por paso (`StepResult`, clase interna)**:
| Campo | Tipo | Descripción |
|-------|------|-------------|
| `camera_x` | `float` | Nueva posición `x` de la cámara tras aplicar deadzone + suavizado + clamp de mundo |
| `scroll_active` | `bool` | `true` cuando la nave abandonó el tercio central (gate de generación procedural de terreno) |

**Operaciones clave**:
- `get_deadzone_half_width() -> float`: retorna `viewport_half_width · DEADZONE_CENTER_FRACTION` (`144 px` en Escala 1).
- `is_within_deadzone(target_x: float, camera_x: float) -> bool`: `abs(target_x − camera_x) <= deadzone_half` (umbrales inclusivos); entradas `NaN`/`INF` se tratan como *dentro* de la zona muerta (sin scroll).
- `get_scroll_target_x(target_x: float, camera_x: float) -> float`: objetivo «rubber-band» — si la nave excede el borde derecho retorna `target_x − deadzone_half`; si excede el izquierdo retorna `target_x + deadzone_half`; en caso contrario retorna `camera_x` (sin desplazamiento).
- `get_clamped_camera_x(x: float) -> float`: acota a `[world_min_x + viewport_half_width, world_max_x − viewport_half_width]` (con `max >= min` garantizado) solo si `world_bounded`; en caso contrario devuelve `x` (saneado ante `NaN`/`INF`).
- `step(target_x: float, current_x: float, delta: float) -> StepResult`: compone `is_within_deadzone` → `get_scroll_target_x` → `get_clamped_camera_x` → `lerpf(current_x, clamped_target, 1 − exp(−smoothness·clamp(delta, 0, 0.1)))`, y expone `scroll_active = !is_within_deadzone(...)`.

**Nota de acoplamiento (Principio I)**: la clase NO conoce `Camera2D` ni `Node`; `IncursionZone1` es la única que escribe `_zone_camera.position.x = result.camera_x` y usa `result.scroll_active` como disparador del generador procedural de terreno (contrato futuro).

---

## 6. `HorizontalTiler` (`RefCounted`)

Clase pura que calcula el **tiling horizontal infinito** de las capas visuales (regla formal **FR-015**). Reside en `res://src/core/simulation/horizontal_tiler.gd` y no conoce `Node` ni `Camera2D`: devuelve las posiciones de mundo en `x` donde deben dibujarse las copias de una capa para cubrir el rectángulo visible sin huecos.

| Campo | Tipo | Valor Inicial | Invariante |
|-------|------|---------------|------------|
| `tile_width` | `float` | `3840.0` | `> 0.0` (periodo de repetición horizontal de la capa) |

**Operaciones clave**:
- `wrap_offset(scroll: float) -> float`: retorna `scroll` envuelto a `[0.0, tile_width)` (`fposmod`); entradas `NaN`/`INF` devuelven `0.0`.
- `tile_positions(factor: float, camera_x: float, base_x: float, half_view: float) -> Array[float]`: retorna las posiciones `x` de mundo de las copias necesarias para cubrir `[camera_x − half_view, camera_x + half_view]`, aplicando el offset de paralaje `factor · (camera_x − base_x)` (envuelto) y espaciando las copias cada `tile_width`. `factor = 0.0` produce capas ancladas al mundo (cielo y suelo); `factor ∈ (0, 1)` produce paralaje (horizonte `0.45`, plano medio `0.22`).
