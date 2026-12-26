# Contract: Catálogo Estático de Objetos Inorgánicos por Zona/Escala

**Owner**: `src/data/inorganic_zone_catalog.gd` (Resource inmutable `.tres`) + `src/core/simulation/scale_progression_config.gd`

## Estructura de Catálogo por Zona

Cada zona define un recurso inmutable con:
- `zone_id: StringName`
- `scale_tier: int` (`1..4`)
- `min_inorganic_ratio: float` (`0.15`)
- `max_inorganic_ratio: float` (`0.25`)
- `max_simultaneous_inorganics: int` (`>= 1`)
- `respawn_interval_seconds: float` (`> 0.0`)
- `entries: Array[EntitySpeciesDefinition]` (todos con `kind == INORGANIC`, `is_static_ground == true`, `effective_mass` entre `1.8x` y `2.5x` del orgánico equivalente de su zona, `scrap_base > 0`)

## Catálogo Canónico (Zonas 1 a 4)

| Zona | Escala | Objetos Definidos | Alcance en 007a |
|---|---|---|---|
| `zone_1_micro_garden` | 1 | Tuercas oxidadas, latas aplastadas, tornillos, guijarros pequeños | Jugable + catálogo completo |
| `zone_2_farm` | 2 | Baldes metálicos, bicicletas viejas, herramientas de campo (pala), rocas medianas | Catálogo de dominio listo por configuración |
| `zone_3_suburbs` | 3 | Autos sedán, camionetas, señales de tránsito, bloques de hormigón | Catálogo de dominio listo por configuración |
| `zone_4_metropolis` | 4 | Tanques militares, camiones blindados, estructuras de acero | Catálogo de dominio listo por configuración |
