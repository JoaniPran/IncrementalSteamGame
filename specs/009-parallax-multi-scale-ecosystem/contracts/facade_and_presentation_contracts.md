# Contratos de Fachada (`GameSession`), Datos y Presentación

**Feature**: `009-parallax-multi-scale-ecosystem`
**Restricción**: `GameSession` es el único puente Autoload con señales tipadas; `incursion_zone_1.gd`
y la Nave Nodriza son consumidores reactivos sin lógica matemática de dominio.

---

## 1. Señales y API Tipada de `GameSession` (`src/services/game_session.gd`)

### Señales de paralaje
```gdscript
signal parallax_hierarchy_changed(active_scale: int, layers: Array[ParallaxHierarchy.DepthLayerSnapshot])
```

- `parallax_hierarchy_changed(active_scale, layers)`: emitida al cambiar la jerarquía activa
  (evolución de escala, arranque en Escala ≥ 2, reinicio por Prestigio/Cosecha Total).
- *(Las señales `residual_batch_spawned`, `residual_recycled`, `residual_purged` y `get_active_residual_batch_controller()` fueron **ELIMINADAS**).*

### Contrato de solo lectura
```gdscript
func get_active_parallax_layers() -> Array[ParallaxHierarchy.DepthLayerSnapshot]
func get_effective_suction_capacity_mult() -> float   # ya existente; ahora efectiva en física
```

**Garantías**:
- Ningún método de paralaje modifica `GameState.upgrade_levels`, `user://settings.cfg` ni
  el esquema de guardado.
- Al arrancar en Escala ≥ 2, `GameSession` configura `ParallaxHierarchy` desde la Escala persistida sin reproducir transición.
- En Nueva Partida / Prestigio, se restauran la jerarquía de Escala 1 y las entidades de Escala 1.

---

## 2. Contrato de Datos Estáticos (`src/data/parallax/`)

- `ParallaxProfile` (`parallax_profile.gd` + `.tres` inmutables `garden_micro.tres`,
  `farm_small.tres`, y perfiles base para Zona 3/4 solo de configuración — sin arte final).
- `ZoneDefinition.parallax_profile_id` ya referencia el perfil; `ZoneConfig` conserva el id y el
  perfil se resuelve en el despliegue de la incursión.
- Cada archivo nuevo `.gd`/`.tres` se commitea junto a su `.uid` en el mismo commit (Constitución
  VII).

---

## 3. Contrato de Presentación (`src/ui/incursion/incursion_zone_1.gd`)

- **Paralaje**:
  - El `%OrbitalSkyLayer` (cielo y sol `SunPivot`/`OrbitalMoon`/`OrbitalMoonInk`) vive dentro de
    un `CanvasLayer` de fondo (`SkyBackgroundCanvas`, `layer = -1`, `z_index = -30`), fuera de
    `HorizontalTiler`, para quedar siempre por detrás de `%FarHorizonParallax`,
    `%MidgroundParallax`, `%ForegroundParallax`, `%Ground25DLayer`, `%HorizonTransitionParallax` y
    `HudLayer` (`layer = 9`).
  - El sol (`%SunPivot`) aplica un factor de paralaje horizontal ultra-lento de `0.015` y vertical
    de `0.0` (`Vector2(0.015, 0.0)` respecto al desplazamiento horizontal de la cámara desde
    `PARALLAX_CENTER_X`, manteniendo `ParallaxHierarchy.sun_factor() == 0.0` en el dominio), de
    modo que se desplace de forma casi imperceptible en la parte superior derecha del cielo sin
    salir de cuadro ni superponerse con el HUD.
  - Los slots decorativos se mapean a `%FarHorizonParallax` (`far`), `%MidgroundParallax` (`mid`)
    y una nueva `%ForegroundParallax` (`near`), registrados vía `_register_tiled_layer(layer,
    factor)` con el factor efectivo de `ParallaxHierarchy` y actualizados por
    `_update_tiled_layers()` (`HorizontalTiler.tile_positions_for_framing`).
  - `parallax_hierarchy_changed` reasigna factores y `z_index`
    (`sky < far < mid < near < ground < sombra < anillo < rayo < OVNI`) sin cortes ni costuras.
- **Entidades al cambiar de escala**: se conservan las entidades activas en pantalla y solo se reclasifican las amenazas/presas que correspondan a la nueva escala.
- **Congelamiento exacto**: en Pausa y Retirada orbital, el desplazamiento paralaje se congela en su
  posición actual (sin avance por `delta`); en Nave Nodriza se limpia y regenera al desplegar
  (FR-016).

---

## 4. Contrato de Persistencia (`src/core/persistence/`)

- Sin cambios en `SaveStore`/`SettingsStore`/`SaveMigrator`: `scale_level` e
  `irreversible_scrap_floor` siguen siendo el único estado persistido relevante para derivar
  retención/reducción/depuración y jerarquía de profundidad (FR-011).
