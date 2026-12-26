# Contratos de Fachada (`GameSession`), Persistencia y Presentación

**Feature**: `008-dynamic-camera-ufo-scaling`  
**Restricción**: `GameSession` es el único puente Autoload con señales tipadas; `incursion_zone_1.gd` y `Mothership` son consumidores reactivos puros sin lógica matemática de dominio.

---

## 1. Señales y API Tipada de `GameSession` (`src/services/game_session.gd`)

### Señales de Evolución de Escala
```gdscript
signal scale_evolution_started(from_scale: int, to_scale: int)
signal scale_evolution_reanchored(from_scale: int, to_scale: int)
signal scale_evolution_progressed(
	progress: float,
	visual_scale: float,
	beam_width_mult: float,
	framing_scale: float
)
signal scale_evolution_completed(new_scale: int)
```

- `scale_evolution_started(from_scale, to_scale)`: emitida al iniciar una nueva transición desde estado inactivo.
- `scale_evolution_reanchored(from_scale, to_scale)`: emitida cuando se cruza un umbral adicional mientras una transición ya estaba en curso; la vista DEBE reiniciar limpiamente el destello energético del casco y el efecto sonoro ascendente sin superponer dos voces.
- `scale_evolution_progressed(...)`: emitida en cada frame activo (no pausado) con los factores interpolados continuos desde `ScaleEvolutionTransition.get_current_factors()`.
- `scale_evolution_completed(new_scale)`: emitida al completar el ciclo de transición (`progress == 1.0`).

### Contrato Multiplicativo de Solo Lectura
```gdscript
func get_current_scale_level() -> int
func get_active_scale_factors() -> ScaleEvolutionTransition.ScaleFactors
func get_active_drone_scale_mult() -> float
func get_effective_beam_width() -> float
func get_effective_suction_capacity_mult() -> float
```

**Garantías**:
- Ningún método de evolución de escala modifica `GameState.upgrade_levels` ni `user://settings.cfg`.
- `get_active_drone_scale_mult()` expone el factor vigente (`1.0 .. 3.5`) para futuros Drones Mineros Autónomos.
- Al iniciar incursión en Zona 1 teniendo `scale_level >= 2`, `GameSession` configura `IncursionSession` directamente en la escala persistida sin emitir `scale_evolution_started` ni reproducir transición.
- En Nueva Partida o Cosecha Total (Prestigio), `GameSession` restaura `scale_level = 1`, `irreversible_scrap_floor = 0` y `framing_scale = 1.0` antes del siguiente despliegue.

---

## 2. Contrato de Persistencia (`src/core/persistence/`)

- `SaveStore` persiste `scale_level` (`1..4`) e `irreversible_scrap_floor` (`BigNumber`) dentro del sobre JSON canónico (`schema_version` + `checksum_sha256`) en `user://saves/` mediante escritura atómica (`.tmp` → `.bak` → rename).
- `SettingsStore` (`user://settings.cfg`) permanece aislado y no se altera por eventos de escala o guardado de partida.
- Monotonicidad garantizada en `GameState`:
  - `scale_level` nunca decrece por daño enemigo, gasto de Chatarra en Nave Nodriza ni Aborto de emergencia.
  - `irreversible_scrap_floor` nunca decrece dentro del ciclo activo.

---

## 3. Contrato de Presentación (`src/ui/incursion/incursion_zone_1.gd` y Nave Nodriza)

### `incursion_zone_1.gd`
- **Cámara (`%ZoneCamera`)**: aplica `position` y `zoom` calculados por `CameraFramingPolicy` tanto en arranque directo (`Escala 2+`) como cuadro a cuadro durante la transición y seguimiento horizontal.
- **Paralaje (`HorizontalTiler`)**: recalcula `half_view = (viewport_size.x * 0.5) * framing_scale` para cubrir todo el ancho visible sin huecos en `Escala 1..4`, manteniendo `z_index` limpio entre cielo, horizonte lejano, plano medio, terreno, sombra, anillo del rayo, rayo tractor y OVNI.
- **Entidades sobre el terreno**: conservan su tamaño intrínseco en coordenadas del mundo (no se multiplican por `framing_scale`).
- **Proyección del puntero**: usa `CameraFramingPolicy.screen_to_world(...)` en cada cuadro para mantener sincronizado el cursor con el OVNI durante la expansión.
- **Destello y SFX de evolución**:
  - En `scale_evolution_started`: dispara destello breve por `modulate` en `_ufo_hull_sprite` (controlado por `delta` para congelarse en Pausa) y reproduce un sweep ascendente procedural (`AudioStreamWAV`) en un `AudioStreamPlayer` dedicado en `GameSession.BUS_SFX` (sin reutilizar `_tractor_beam_sfx`).
  - En `scale_evolution_reanchored`: detiene/reinicia limpiamente el `AudioStreamPlayer` dedicado (sin superponer voces) y reinicia el destello por `modulate` desde su pico inicial.
  - En Pausa (`incursion_pause_changed(true)`): congela exactamente el avance por `delta` del destello y la reproducción del `AudioStreamPlayer` dedicado (`stream_paused = true`), reanudándolos desde el instante exacto al despausar.

### Nave Nodriza (`mothership.gd`)
- `Mothership.tscn` es una escena `Control` UI pura (sin `Camera2D` ni sprite del OVNI): al entrar, `mothership.gd` consulta `GameSession.get_current_scale_level()` y `GameSession.get_active_scale_factors()` para reflejar el estado activo en la UI sin reproducir animación de transición, mientras el encuadre 2.5D directo se aplica al desplegarse en `IncursionZone1`.
