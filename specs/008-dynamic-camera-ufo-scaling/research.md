# Research: Cámara Dinámica 2.5D y Reescalado Proporcional (008)

**Feature**: `008-dynamic-camera-ufo-scaling`  
**Date**: 2026-12-16  
**Status**: Complete (all `NEEDS CLARIFICATION` resolved)

---

## 1. Duración Autoritativa y Reanclaje Suave en Transiciones Encadenadas

- **Decision**: Actualizar `ScaleEvolutionTransition.DURATION_SECONDS` por defecto de `0.6 s` a `1.0 s`, configurable en el rango cerrado `[0.8, 1.2] s`, con curva de suavizado cúbica (`smoothstep`: $t^2(3 - 2t)$) y soporte de **reanclaje suave desde el estado interpolado actual** cuando se cruza un nuevo umbral en mitad de una transición activa.
- **Rationale**:
  - La implementación previa (`007a`) usaba `0.6 s` y extendía `to_scale` manteniendo `elapsed_seconds`, lo que producía aceleraciones bruscas o saltos de velocidad si el jugador cruzaba dos umbrales seguidos.
  - Al reanclar, la transición captura los factores interpolados actuales (`start_framing_scale`, `start_ufo_visual_scale`, `start_beam_width_mult`, `start_suction_capacity_mult`, `start_drone_scale_mult`) como nuevo origen continuo (`from_*`), fija la nueva escala destino (`to_scale`), reinicia `elapsed_seconds = 0.0` y `progress = 0.0`, y ejecuta un ciclo completo de `duration_seconds` (`1.0 s` por defecto). Esto garantiza continuidad $C^0$ exacta en todos los factores visuales y físicos sin saltos ni teletransportaciones.
  - Además, emite un evento/señal explícita de reanclaje (`is_reanchor = true`) para que la vista reinicie limpiamente el destello energético del casco y el efecto sonoro ascendente sin superponer dos voces.
- **Alternatives considered**:
  - *Extender `to_scale` sin reiniciar `elapsed_seconds`*: descartado porque deja menos tiempo restante para un salto mayor y provoca saltos en la derivada de la interpolación.
  - *Encolar transiciones secuenciales*: descartado porque retrasa la respuesta visual cuando una captura masiva cruza múltiples umbrales.

---

## 2. Política de Encuadre 2.5D Anclada al Horizonte Inferior (`CameraFramingPolicy`)

- **Decision**: Introducir `CameraFramingPolicy` (`RefCounted` en `src/core/simulation/camera_framing_policy.gd`) que compone o extiende la lógica de `CameraHorizontalFollow` para calcular en dominio puro `zoom = 1.0 / framing_scale`, `camera_x` (seguimiento horizontal con deadzone central de 1/3 y clamping a `[world_min_x, world_max_x]`) y `camera_y` **anclado al plano del terreno/horizonte inferior**.
- **Rationale**:
  - En `incursion_zone_1.gd` existía una inconsistencia previa: `_sync_from_session()` aplicaba `zoom = Vector2(scale_val, scale_val)` mientras `_on_scale_evolution_progressed()` aplicaba `1.0 / framing_scale`, y `CameraHorizontalFollow` no calculaba la componente vertical `Y`.
  - Con `Camera2D` en modo centrado (`ANCHOR_MODE_DRAG_CENTER`), en `Escala 1` (`framing_scale = 1.0`) el centro de cámara está en `base_camera_y = viewport_size.y * 0.5` (`540.0`) y el suelo en `ground_y` (`820.0`), es decir, a `ground_offset_px = ground_y - base_camera_y` (`280.0` px de pantalla por debajo del centro).
  - Al hacer zoom-out con `zoom = 1.0 / framing_scale`, cada píxel de pantalla equivale a `framing_scale` unidades del mundo. Para mantener `ground_y` exactamente en la misma fracción inferior de la pantalla (`~75.9%` vertical), la coordenada mundial `camera_y` debe ser:
    $$\text{camera\_y} = \text{ground\_y} - (\text{ground\_y} - \text{base\_camera\_y}) \times \text{framing\_scale}$$
  - Luego se aplica clamping estricto contra `[world_min_y + visible_half_h, world_max_y - visible_half_h]` y `[world_min_x + visible_half_w, world_max_x - visible_half_w]` para impedir que el encuadre rebase los bordes válidos del escenario 2.5D.
- **Alternatives considered**:
  - *Mantener `camera_y` fija en `540.0`*: descartado porque al alejar la cámara el suelo subiría hacia el centro de la pantalla y mostraría vacío innecesario por debajo del plano del terreno.

---

## 3. Límites Aéreos Seguros Proporcionales (`SafeAirspaceBounds`)

- **Decision**: Actualizar `SafeAirspaceBounds.from_viewport(...)` para recibir `framing_scale` y `ufo_visual_scale` (con valor por defecto `1.0` para compatibilidad), corrigiendo el cálculo de área visible a `visible_size = safe_viewport * safe_scale` y escalando proporcionalmente los márgenes horizontales, el techo aéreo (`min_y`) y la altura mínima de despeje sobre el suelo (`min_altitude_above_ground * ufo_visual_scale`).
- **Rationale**:
  - En la versión previa, `SafeAirspaceBounds.from_viewport` dividía `safe_viewport / safe_scale` en lugar de multiplicar, lo cual encogía el espacio aéreo al hacer zoom-out (`framing_scale > 1.0`), y dejaba fija la altura mínima sobre el suelo (`160.0`), permitiendo que un OVNI escalado `2.5x` rozara visualmente el terreno.
  - Al escalar `visible_size = safe_viewport * framing_scale` (centrado en la cámara anclada al horizonte) y elevar `min_altitude_above_ground` proporcionalmente a `ufo_visual_scale`, el OVNI aprovecha todo el cielo expandido y conserva un despeje físico limpio sobre `ground_y`.
- **Alternatives considered**:
  - *Escalar solo los límites horizontales*: descartado porque el casco ampliado tocaría el suelo en `Escala 3`–`4` y quedaría atrapado en el tercio inferior del cielo.

---

## 4. Movimiento del OVNI y Proyección Dinámica del Puntero (`UfoFlightState`)

- **Decision**: Escalar la velocidad máxima, aceleración y desaceleración del OVNI proporcionalmente a `framing_scale` (en lugar de `1.0 / framing_scale`), acotar `dt` con `SimulationEngine.MAX_FRAME_DELTA`, y recalcular `mouse_world_pos` en cada cuadro usando la transformación inversa de `ZoneCamera` vigente (`camera_pos + (screen_pos - viewport_size * 0.5) * framing_scale`).
- **Rationale**:
  - Cuando el encuadre se aleja (`framing_scale > 1.0`), una velocidad constante en pantalla requiere recorrer más unidades del mundo por segundo (`velocidad_mundo = velocidad_base * framing_scale`). Multiplicar por `1.0 / framing_scale` producía el efecto inverso (nave extremadamente lenta al crecer).
  - La integración exponencial de inclinación (`1.0 - exp(-TILT_SMOOTHNESS * safe_dt)`) y el clamping de `dt` aseguran desviación `< 2%` entre `30 FPS` y `144 FPS` y ausencia de tirones ante picos de `delta`.
- **Alternatives considered**:
  - *Velocidad fija en coordenadas del mundo*: descartado porque el OVNI se sentiría lento y pesado al alcanzar `Escala 3` y `Escala 4`.

---

## 5. Geometría Exacta del Rayo Tractor y Composición Multiplicativa (`TractorBeamState`)

- **Decision**:
  1. Escalar `hatch_local_offset` con `ufo_visual_scale` (`DEFAULT_HATCH_LOCAL_OFFSET * ufo_visual_scale`).
  2. Calcular `effective_width = base_width * beam_width_mult * upgrade_width_mult` desde un método puro dedicado sin mutar los niveles persistidos en `GameState.upgrade_levels`.
  3. Ajustar `effective_vertical_reach` proporcionalmente (`max(DEFAULT_EFFECTIVE_VERTICAL_REACH * framing_scale, max_altitude_span)`) para que `ground_contact_point` y `beam_length` siempre alcancen `ground_y` sin brechas ni penetración en todo el rango de altitud de `Escala 1` a `Escala 4`.
- **Rationale**:
  - En `Escala 4`, el techo aéreo (`min_y`) sube considerablemente respecto a `ground_y`. Si `effective_vertical_reach` quedase fijo en `720.0`, el rayo se cortaría en el aire antes de tocar el suelo.
- **Alternatives considered**:
  - *Multiplicar `tractor_beam.scale.x` solo en la vista*: descartado porque desincronizaría el área visual del rayo respecto a la detección física en `TractorBeamState.is_point_in_beam()`.

---

## 6. Contrato Multiplicativo de Drones, Capas Paralaje 2.5D y Regla de No Mezcla

- **Decision**:
  - Extender `ScaleProgressionConfig` con `drone_scale_mult` (`1.0, 1.5, 2.25, 3.5` por defecto, estrictamente positivo y monotónico) y exponerlo en `GameSession` como contrato de solo lectura junto a `beam_width_mult` y `suction_capacity_mult`.
  - Actualizar `HorizontalTiler` para aceptar `half_view` dinámico (`viewport_half_width * framing_scale`) y ajustar en `incursion_zone_1.gd` los factores paralaje relativos y el `z_index` de capas de fondo, entidades del terreno (con tamaño intrínseco invariante en mundo), sombra, anillo del rayo, rayo tractor y OVNI.
  - Mantener la regla de no mezcla de catálogos de `IncursionSession`: al evolucionar en mitad de ronda, solo se reclasifican amenazas previas como presas pasivas abducibles y se habilita la zona superior para el siguiente despliegue desde la Nave Nodriza.
- **Rationale**: Preserva la separación limpia de biomas (`007b`), la economía de mejoras (`007a`) y el contraste visual monumental donde las presas previas lucen diminutas sin alterar sus hitboxes en mundo.

---

## 7. Persistencia Atómica y Tope Limpio de Escala (`1..4`)

- **Decision**: Mantener `schema_version` y el sobre canónico JSON + `checksum_sha256` en `SaveStore` (`user://saves/`), asegurando que `GameState.scale_level` esté acotado al rango autoritativo `[1, 4]` en progresión de escala (`ScaleProgressionConfig.MIN_SCALE .. MAX_SCALE`), que `irreversible_scrap_floor` sea monotónico en `BigNumber`, y que `create_new_game()` / `apply_prestige_reset()` restauren `scale_level = 1`, `irreversible_scrap_floor = 0` y `framing_scale = 1.0` de forma instantánea.
- **Rationale**: Evita migraciones innecesarias de esquema si `scale_level` e `irreversible_scrap_floor` ya forman parte del payload actual de `GameState`, garantizando compatibilidad total con guardados existentes y separación estricta respecto a `user://settings.cfg`.
