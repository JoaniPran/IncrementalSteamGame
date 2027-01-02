# Contract: Fachada de Vuelo del OVNI y Rayo Tractor (`GameSession` ↔ `IncursionZone1`)

**Feature**: `002-ufo-flight-tractor-beam` | **Date**: 2026-12-08 | **Spec**: [spec.md](./../spec.md)

## 1. Comandos Tipados en `GameSession` (`res://src/services/game_session.gd`)

La escena de incursión (`IncursionZone1`) **nunca** muta directamente `IncursionSession`; toda intención de entrada se envía mediante comandos tipados en `GameSession`:

```gdscript
func step_incursion_controls(
	delta: float,
	mouse_world_pos: Vector2,
	keyboard_dir: Vector2,
	beam_held: bool
) -> void

func set_incursion_paused(paused: bool) -> void

# Contratos parametrizados para historias futuras (sin UI/lógica propia en 002):
func set_ufo_tilt_angle(angle_rad: float) -> void        # US 2.1.2
func set_incursion_framing_scale(scale: float) -> void   # US 3.2.4
func set_tractor_beam_auto_fire(enabled: bool) -> void   # US 5.3.1
func set_tractor_beam_params(effective_width: float, vertical_reach: float, top_width: float = 88.0) -> void # US 5.1.2 / 6.1.1 / 6.1.2 (+ Fix #3)
```

### Reglas de bloqueo en `GameSession`
- Si `_active_incursion == null`, `_active_incursion.is_finished`, `_active_incursion.is_paused` o la pantalla activa no es `Screen.INCURSION_ZONE_1` (ej. `Screen.MOTHERSHIP`), `step_incursion_controls` ignora las entradas de vuelo y mantiene el rayo apagado.
- Cuando `antimatter_seconds` llega a `0.0` o `ufo_integrity_percent` llega a `0.0` (fin/aborto de incursión), `GameSession` fuerza el apagado inmediato del rayo tractor y libera cualquier entidad retenida antes de emitir `incursion_ended`.

---

## 2. Signals Tipadas en `GameSession`

```gdscript
signal tractor_beam_phase_changed(phase: int, suction_enabled: bool)
signal tractor_beam_entities_released(entity_ids: Array[StringName])
signal incursion_pause_changed(is_paused: bool)
```

---

## 3. Contrato de Lectura y Presentación en `IncursionZone1` (`res://src/ui/incursion/incursion_zone_1.gd`)

En cada `_process(delta: float)`:
1. Convierte la posición del cursor en pantalla a coordenadas del mundo mediante la cámara activa (`get_global_mouse_position()` sobre el nodo raíz 2D de la escena).
2. Lee la entrada direccional de teclado (`WASD` / Flechas vía acciones mapeadas `move_left`, `move_right`, `move_up`, `move_down` o `ui_*` fallback configurable) y la entrada sostenida del rayo (`clic izquierdo` o `barra espaciadora`).
3. Invoca `GameSession.step_incursion_controls(delta, mouse_world_pos, keyboard_dir, beam_held)`.
4. Sincroniza la presentación puramente desde `IncursionSession` respetando el orden Z 2.5D de `9` capas y la estética *Castle Crashers* (`Sprite2D` / `PNG` por escala `1..4`):
   - `_zone_camera.zoom = Vector2(framing_scale, framing_scale)`
   - Capas paralaje 2.5D (cielo orbital, horizonte lejano, plano medio, superficie de suelo 2.5D con volumen) sin eje Z colisionable.
   - `_ufo_node.position = incursion.flight_state.position`
   - `_ufo_node.rotation = incursion.flight_state.tilt_angle_rad` (inclinación visual del casco; no rota el eje vertical del rayo).
   - `%UfoGroundShadow` (sombra proyectada oscura sólida estilo tinta/*cel-shading*, capa 5): posicionada siempre en `(incursion.flight_state.position.x, ground_y)`, con escala/nitidez modulada por altitud y escala activa (`1..4`), contorno resaltado cuando `beam_state.is_suction_enabled()`, y congelada en Pausa.
   - Geometría del polígono `%TractorBeam` (capa 7, envolviendo entidades de capa 6): proyectado verticalmente desde la compuerta inferior del OVNI hasta `(incursion.flight_state.position.x, ground_y)`, con ancho `effective_width` y opacidad/escala modulada por `beam_state.phase_progress`.
   - `%BeamGroundRing` (contorno/resplandor de contacto integrado a `%UfoGroundShadow`, capa 5): posicionado en `beam_state.ground_contact_point`, visible cuando `beam_state.is_suction_enabled()`, con ancho visual exacto `beam_state.effective_width`.
   - `%TractorBeamSfx` (`AudioStreamPlayer` en bus `GameSession.BUS_SFX`): en reproducción continua cuando `beam_state.is_suction_enabled()` y detenido de inmediato cuando pasa a `RETRACTING` / `OFF`.
   - **Seguimiento horizontal de cámara con deadzone (Fix Sprint 1)**: `IncursionZone1` delega el cálculo a la clase pura `CameraHorizontalFollow` (`res://src/core/simulation/camera_horizontal_follow.gd`). Cada frame: `follow.viewport_half_width = CAMERA_VIEWPORT_HALF_WIDTH / max(zoom.x, 0.1)`; `result = follow.step(ground_x, _zone_camera.position.x, delta)`; luego `_zone_camera.position.x = result.camera_x`. El flag `result.scroll_active` es el **gate exclusivo** de la generación procedural de terreno (`true` solo cuando la nave abandonó el tercio central); dentro del tercio central la cámara permanece inmóvil en `x` y no se genera terreno. El eje vertical no se modifica.
   - **Vuelo horizontal ilimitado y tiling infinito (Fix Sprint 1, FR-015)**: `IncursionZone1` construye `SafeAirspaceBounds` con `horizontal_bounded = false` (solo acota el eje vertical) y `CameraHorizontalFollow` con `world_bounded = false` (sin clamp lateral de cámara), y elimina los `limit_left`/`limit_right` de `%ZoneCamera`. Las capas visuales (cielo orbital, horizonte lejano, plano medio y suelo 2.5D) se duplican en copias reposicionadas cada frame por la clase pura `HorizontalTiler` (`res://src/core/simulation/horizontal_tiler.gd`) para cubrir el rectángulo visible sin huecos durante un vuelo horizontal indefinido.

---

## 4. Contrato de Detección de Entidades (`IncursionSession` / `TractorBeamState`)

```gdscript
# Consulta pura (Fix #2: hitbox ampliada + acople de tilt + gradiente radial):
func is_point_in_beam(world_point: Vector2, body_radius: float = 0.0) -> bool
func get_suction_effectiveness_at(world_point: Vector2, min_floor: float = 0.20, body_radius: float = 0.0) -> float
func get_radial_effort(world_point: Vector2) -> float
func get_radial_effectiveness_at(world_point: Vector2) -> float
func register_detected_entities(entity_ids: Array[StringName]) -> void
static func coupled_beam_angle(tilt: float) -> float
static func radial_efficiency(effort: float) -> float
static func suction_color(efficiency: float) -> Color
```
- `is_point_in_beam` engancha con `lateral <= effective_width/2 + body_radius` (tocar el cuerpo, no solo el centro).
- `get_suction_effectiveness_at` retorna `vertical · radial` (`[0, 1]`), con caída radial cuadrática (piso `0.25` en el borde) multiplicando el alcance vertical efectivo.
- Al pasar el rayo a `RETRACTING` u `OFF`, `captured_entity_ids` se vacía y retorna los IDs liberados para que `GameSession` emita `tractor_beam_entities_released(entity_ids)`.

## 5. Contrato de Presentación del Rayo (Fix #2 + Fix #3: tilt, sombra vertical y trapecio)

- `%TractorBeam` (haz de luz volumétrico con base curva frontal y shader `tractor_beam_light.gdshader` en `blend_add`): base superior anclada a `top_width` (`88.0` px en Nivel 1) y arco inferior de `24` segmentos alineado 1:1 con `effective_width × effective_depth` de `%BeamGroundRing`; gradiente vertical + *edge feathering* lateral, `beam_anim_time` congelado en Pausa y atenuación progresiva lateral `cone_edge_fade_end_t` en Niveles 3–5 (`0.30 / 0.45 / 0.60`) antes de tocar la elipse del suelo.
- `%TractorBeam.z_index`: debe permanecer **por detrás del casco** (`z_index < %UfoNode.z_index`), para que el nacimiento superior quede limpio bajo el platillo.
- `%BeamGroundRing` (elipse suave de `48` segmentos con shader `beam_ground_ring_light.gdshader` en `blend_add`): luz radial proyectada + halo perimetral suave + pulso interno congelado en Pausa, en paridad 1:1 exacta con `effective_width × effective_depth` (acotada dentro de `[GROUND_Z_MIN, GROUND_Z_MAX]`).
- `%UfoGroundShadow`: permanece anclada al eje vertical en `beam_state.ground_contact_point` (`ufo.position.x, ground_y`), sin rotar con el tilt.
- `_ufo_node.rotation = flight_state.tilt_angle_rad` (tilt del casco derivado del movimiento).

### 5.1 Color del haz y anillo (Fix #4: gradiente en el haz, sin tintado de presas)

- El color del `%TractorBeam` y de `%BeamGroundRing` se deriva **exclusivamente del estado del haz** (`TractorBeamState`), nunca del estado de las presas:
  - **Sobrecarga** (`beam_state.is_overloaded == true`): `OVERLOAD_COLOR` rojo `Color(1.0, 0.25, 0.18)` con pulso.
  - **Abduciendo presa(s)** (`beam_state.has_active_prey == true`): `TractorBeamState.suction_color(beam_state.heaviest_weight_efficiency)` — gradiente continuo de 3 puntos (`naranja` `0.25` → `amarillo` `0.625` → `verde` `1.0`), reflejando el esfuerzo exigido por la presa más pesada actualmente en `ABDUCTING` (`ref. 2.2.2`).
  - **Reposo** (sin presas ni sobrecarga): color base suave celeste/verde.
- Las presas (`%GroundEntities`) **nunca** aplican `modulate`: su sprite permanece siempre en `Color.WHITE`.
