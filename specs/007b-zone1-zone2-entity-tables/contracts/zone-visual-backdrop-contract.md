# Contract: Separación Visual Data-Driven de Fondos por Zona (`ZoneDefinition` ↔ `IncursionZone1`)

**Feature**: `007b-zone1-zone2-entity-tables`  
**Commit de referencia**: `b0912fa` (`fix(zones): move visual backdrop textures, tints, and optional backdrop_scene to ZoneDefinition`)  
**Estado**: Implementado y verificado

---

## 1. Propósito y decisión arquitectónica

El juego mantiene **una única escena jugable de incursión** ([`IncursionZone1.tscn`](../../../src/ui/incursion/IncursionZone1.tscn) / [`incursion_zone_1.gd`](../../../src/ui/incursion/incursion_zone_1.gd)) compartida entre **Jardín (Zona 1)**, **Granja (Zona 2)** y futuras zonas.

Para evitar duplicar toda la escena jugable (OVNI, rayo tractor, cámara, HUD, sombras, entidades y pausa) y eliminar los condicionales hardcoded (`if _is_zone_2_active()`) en UI, la configuración visual de fondos se mueve a [`ZoneDefinition`](../../../src/data/zone_definition.gd) (`.tres`):

- **Data-driven por defecto**: cada zona define sus 4 texturas de paralaje/suelo y sus tintes (`modulate`) en su archivo `.tres`.
- **Sub-escena opcional (`backdrop_scene`)**: si una zona requiere elementos visuales propios (props exclusivos, animaciones, iluminación o partículas de fondo), puede asignar un `PackedScene` en `backdrop_scene` sin tocar la escena jugable.
- **Pureza del núcleo (Constitución §I)**: `backdrop_scene`, las `Texture2D` y los `Color` de presentación viven únicamente en `ZoneDefinition` (`src/data/`, capa de presentación) y **no** se trasladan a `ZoneConfig` (`src/core/simulation/zone_config.gd`), manteniendo `src/core/` 100% libre de dependencias visuales.

---

## 2. Contrato de `ZoneDefinition` (`@export_group("Visual Backdrop")`)

Definido en [`src/data/zone_definition.gd`](../../../src/data/zone_definition.gd):

| Campo | Tipo | Default | Uso |
|---|---|---|---|
| `backdrop_scene` | `PackedScene` | `null` | Sub-escena visual opcional. Si no es `null`, reemplaza visualmente las 5 capas base. |
| `far_texture` | `Texture2D` | `null` | Textura de `FarHorizonParallax/FarMountainsSprite`. |
| `mid_texture` | `Texture2D` | `null` | Textura de `MidgroundParallax/MidgroundHills`. |
| `ground_texture` | `Texture2D` | `null` | Textura de `Ground25DLayer/GroundDepthBand`. |
| `horizon_texture` | `Texture2D` | `null` | Textura de `HorizonTransitionParallax/HorizonTransitionStrip` (si es `null`, la capa se oculta). |
| `sky_modulate` | `Color` | `Color.WHITE` | Tinte `modulate` aplicado a `OrbitalSkyLayer`. |
| `far_modulate` | `Color` | `Color.WHITE` | Tinte `modulate` aplicado a `FarHorizonParallax`. |
| `mid_modulate` | `Color` | `Color.WHITE` | Tinte `modulate` aplicado a `MidgroundParallax`. |
| `ground_modulate` | `Color` | `Color.WHITE` | Tinte `modulate` aplicado a `Ground25DLayer`. |
| `horizon_modulate` | `Color` | `Color.WHITE` | Tinte `modulate` aplicado a `HorizonTransitionParallax`. |

---

## 3. Resolución en `IncursionZone1` (`incursion_zone_1.gd`)

1. `_get_active_zone_definition() -> ZoneDefinition`: resuelve el recurso `.tres` activo a partir de `GameSession.get_game_state().active_zone` (con fallback seguro a `ZONE_1_DEFINITION`).
2. `_apply_zone_background_textures()` (ejecutado en `_ready()` antes de `_setup_tiled_layers()` para que los tiles clonados hereden la textura correcta):
   - Libera `_custom_backdrop_instance` previa si existiera.
   - **Si `zone_def.backdrop_scene != null`**: oculta `_orbital_sky_layer`, `_far_horizon_parallax`, `_midground_parallax`, `_ground_layer` y `_horizon_transition_parallax`; instancia `zone_def.backdrop_scene`, la añade como hija en índice `0` (detrás del escenario y entidades) y la guarda en `_custom_backdrop_instance`.
   - **Si `zone_def.backdrop_scene == null`**: deja visibles las capas base (y `_horizon_transition_parallax.visible = zone_def.horizon_texture != null`) y asigna `far_texture`, `mid_texture`, `ground_texture` y `horizon_texture` a sus respectivos `Sprite2D`.
3. `_apply_zone_visual_profile()`:
   - Aplica `sky_modulate`, `far_modulate`, `mid_modulate`, `ground_modulate` y `horizon_modulate` desde `zone_def`.
   - Conserva el encuadre inicial (`_zone_camera.zoom = Vector2(0.85, 0.85)` si `zone_def.framing_scale > 1.0`, o `Vector2.ONE` en caso contrario) sin alterar física, `bounds`, controles ni cámaras.

---

## 4. Configuración vigente por zona

| Capa (`z_index`) | Jardín ([`zone_1_micro_garden.tres`](../../../src/data/zones/zone_1_micro_garden.tres)) | Granja ([`zone_2_farm.tres`](../../../src/data/zones/zone_2_farm.tres)) |
|---|---|---|
| `OrbitalSkyLayer` (`SkyBackgroundCanvas` `layer = -1`, `z_index = -30`, sol con factor `Vector2(0.015, 0.0)`) | `Color(1, 1, 1, 1)` | `Color(1, 0.88, 0.72, 1)` |
| `FarHorizonParallax` (`-20`) | `garden_far_mountains_tile.png` · `WHITE` | `far_mountains_tile.png` · `(0.96, 0.84, 0.68, 1)` |
| `MidgroundParallax` (`-10`) | `garden_midground_hills_tile.png` · `WHITE` | `midground_hills_tile.png` · `(1.02, 0.94, 0.76, 1)` |
| `Ground25DLayer` (`0`) | `garden_ground_v2_tile.jpg` · `WHITE` | `garden_ground_tile.jpg` · `(1.04, 0.94, 0.74, 1)` |
| `HorizonTransitionParallax` (`10`) | `garden_horizon_transition_tile.png` · `WHITE` | `horizon_transition_tile.png` · `WHITE` |
| `backdrop_scene` | `null` (usa `.tres`) | `null` (usa `.tres`) |

---

## 5. Cómo agregar una zona o personalizar un fondo

- **Solo cambiar arte/colores**: duplicar o crear un `ZoneDefinition` `.tres` en `src/data/zones/` y asignar sus `far_texture`, `mid_texture`, `ground_texture`, `horizon_texture` y `*_modulate` desde el Inspector de Godot.
- **Fondo con nodos/animaciones propias**: crear una sub-escena ligera (ej. `FarmBackdrop.tscn`) solo con el fondo visual y asignarla en `backdrop_scene` del `.tres` de la zona.

---

## 6. Verificación automatizada

- [`tests/unit/simulation/test_zone_definition.gd`](../../../tests/unit/simulation/test_zone_definition.gd):
  - `test_zone_tres_visual_backdrops_are_configured_data_driven` verifica que tanto `zone_1_micro_garden.tres` como `zone_2_farm.tres` cargan correctamente con `backdrop_scene == null`, sus 4 texturas no nulas y sus tintes esperados.
- `gdformat` y `gdlint` limpios sobre `src/data/zone_definition.gd`, `src/ui/incursion/incursion_zone_1.gd` y `tests/unit/simulation/test_zone_definition.gd`.
