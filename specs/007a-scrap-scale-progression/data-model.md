# Data Model: Feature 007a — Progresión de Chatarra (M.I.) y Evolución de Escala del OVNI

**Feature**: `007a-scrap-scale-progression`  
**Date**: 2026-12-14  
**Spec**: [spec.md](./spec.md)

## 1. Entidades de Dominio Puro (`src/core/simulation/`)

### 1.1 `EntitySpeciesConfig` (Extensión)
Extiende la configuración pura de entidad para soportar tanto presas orgánicas como objetos inorgánicos (Chatarra / M.I.):

| Campo | Tipo | Reglas / Invariantes |
|---|---|---|
| `kind` | `EntityKind` (`ORGANIC = 0`, `INORGANIC = 1`) | Discriminador obligatorio; determina física, audio, recompensa y efecto en Racha Pura. |
| `mass_category` | `MassCategory` (`SMALL = 0`, `MEDIUM = 1`, `HEAVY = 2`, `COLOSSAL = 3`) | Escala amplitud de sacudida de cámara, vibración del casco, chispas y sonido de tensión. |
| `scale_tier` | `int` (`1..4`) | Escala de zona a la que pertenece el objeto. |
| `scrap_base` | `BigNumber` | `>= 0` (siempre `0` para orgánicos; `> 0` para inorgánicos). |
| `effective_mass` | `BigNumber` | Para inorgánicos: `1.8x <= effective_mass / organic_equivalent_mass <= 2.5x`. |
| `is_static_ground` | `bool` | `true` para inorgánicos (sin movimiento autónomo ni deterioro temporal). |

### 1.2 `TerrainEntityState` (Extensión)
Reutiliza `CycleState` (`GROUND_PATROL`, `ABDUCTING`, `FREE_FALL`, `PROCESSED`) con reglas específicas cuando `config.kind == EntityKind.INORGANIC`:
- En `GROUND_PATROL`: velocidad horizontal `0.0` (estático), sin temporizador de expiración.
- En contacto con rayo tractor:
  - `weight_ratio = config.effective_mass / max_suction_capacity` (evaluado en `BigNumber`: `config.effective_mass.lte(max_suction_capacity)`).
  - Si `<= 1.0`: `is_overloaded = false`, pasa a `ABDUCTING` con balanceo lento de alta inercia (`visual_scale == Vector2.ONE`, sin *squash & stretch*) y velocidad vertical reducida por multiplicador de peso inorgánico.
  - Si `> 1.0`: `is_overloaded = true`, permanece anclado en `GROUND_PATROL` con `overload_shake_phase` activo y emisión de chispas magnéticas.
- Al liberarse antes de la compuerta (rayo apagado, fuera de alcance, Antimateria agotada o Aborto de emergencia): pasa a `FREE_FALL` con gravedad acelerada, corta sonido de tensión inmediatamente, emite impacto seco al tocar `ground_y` y regresa a `GROUND_PATROL` sin otorgar Chatarra.
- Al tocar la compuerta inferior: pasa a `PROCESSED`, se retira de la escena activa, corta sonido de tensión, acredita Chatarra y libera un cupo en `InorganicSpawnController`.

### 1.3 `InorganicSpawnController` (Nuevo)
Controla el balance y reposición determinista de objetos inorgánicos por zona:

| Campo | Tipo | Reglas / Invariantes |
|---|---|---|
| `zone_id` | `StringName` | Identificador de zona activa (`zone_1_micro_garden` .. `zone_4_metropolis`). |
| `min_ratio` / `max_ratio` | `float` | `0.15` y `0.25` (invariante `0.15 <= inorganics / total <= 0.25` incluso con Densidad de Población). |
| `max_simultaneous` | `int` | Límite máximo simultáneo de objetos inorgánicos activos en la zona (`>= 1`). |
| `respawn_interval_seconds` | `float` | Intervalo de reposición independiente de FPS (`> 0.0`). |
| `respawn_timer` | `float` | Acumulador acotado; se congela en Pausa/modal y se detiene al finalizar incursión. |
| `active_inorganic_count` | `int` | `0 <= active_inorganic_count <= max_simultaneous`. |

**Invariante de reposición**: Si `active_inorganic_count >= max_simultaneous`, el vencimiento del temporizador se omite sin acumular deuda de spawns. Al procesarse un objeto, se habilita la reposición tras `respawn_interval_seconds` en una posición libre (fuera del borde visible o con aparición suave) sin superposición con entidades existentes. Los catálogos `.tres` (`src/data/inorganic_catalogs/zone_1_micro_garden.tres` con `rusty_nut`, `crushed_can`, `screw_bolt`, `scrap_pebble`, y `zone_2_farm.tres` con `metal_bucket`, `old_bicycle`, `field_shovel`) son consumidos por `ZoneConfig` en `IncursionZone1`.

### 1.4 `ScaleProgressionConfig` (Nuevo)
Configuración inmutable de umbrales y parámetros por nivel de Escala (`1..4`):

| Nivel de Escala | Umbral por Defecto (`BigNumber`) | Habilitación por Defecto | Parámetros Interpolados |
|---|---|---|---|
| Escala 1 (Micro / Jardín) | `0` | Inicial | `ufo_visual_scale = 1.0`, `beam_width_mult = 1.0`, `suction_capacity_mult = 1.0`, `framing_scale = 1.0` |
| Escala 2 (Granja) | `400` M.I. | Habilitada desde el inicio | Valores configurables crecientes (ej. `1.35`, `1.35`, `2.5`, `1.25`) |
| Escala 3 (Ruta y Suburbios) | `4.000` M.I. | Desbloqueable por Chasis (o habilitada si sin restricción) | Valores configurables crecientes |
| Escala 4 (Metrópolis) | `40.000` M.I. | Desbloqueable por Chasis (o habilitada si sin restricción) | Valores configurables crecientes |

### 1.5 `ScaleEvolutionTransition` (Nuevo)
Estado temporal puro de transición de evolución en tiempo real:

| Campo | Tipo | Reglas / Invariantes |
|---|---|---|
| `DURATION_SECONDS` | `const float = 0.6` | Duración fija independiente de FPS. |
| `is_active` | `bool` | `true` durante la interpolación de `0.6 s`. |
| `from_scale` | `int` | Escala de origen (`1..3`). |
| `to_scale` | `int` | Escala destino (`2..4`, `to_scale > from_scale`; soporta saltos múltiples). |
| `elapsed_seconds` | `float` | `0.0 <= elapsed_seconds <= 0.6`; congelado completamente en Pausa. |
| `progress` | `float` | `clampf(elapsed_seconds / 0.6, 0.0, 1.0)` con suavizado determinista. |

### 1.6 `GameState` (Extensión de comportamiento, mismo esquema v2)
Campos persistentes ya existentes en `SaveEnvelope` v2:
- `scrap: BigNumber` — Chatarra en banco.
- `scale_level: int` — Nivel de escala desbloqueado (`1..4` en 007a).
- `irreversible_scrap_floor: BigNumber` — Piso mínimo irreversible de Chatarra.

**Invariantes de monotonicidad**:
- `effective_scrap = BigNumber.max_val(banked_scrap, irreversible_scrap_floor).add(pending_incursion_scrap)`.
- Al cruzar umbral(es) habilitado(s) durante incursión:
  - `scale_level = maxi(scale_level, target_scale)`
  - `irreversible_scrap_floor = BigNumber.max_val(irreversible_scrap_floor, crossed_threshold)`
  - Persistencia atómica inmediata vía `SaveStore`.
- Al gastar Chatarra en Nave Nodriza, recibir daño o sufrir `FinishReason.ABORTO_EMERGENCIA`:
  - `scale_level` y `irreversible_scrap_floor` nunca disminuyen.
  - En `FinishReason.AGOTAMIENTO_ANTIMATERIA`: `banked_scrap += pending_scrap`.
  - En `FinishReason.ABORTO_EMERGENCIA`: `pending_scrap` se descarta (`banked_scrap` sin cambios).
- Único restablecimiento a `scale_level = 1` y `irreversible_scrap_floor = 0`: `create_new_game()`, `apply_prestige_reset()`, o comando explícito de QA.

## 2. Diagrama de Estados de Objeto Inorgánico

```mermaid
stateDiagram-v2
    [*] --> GROUND_PATROL: Spawn balanceado (15%-25%, sin overlap)
    GROUND_PATROL --> GROUND_PATROL: Rayo activo & weight_ratio > 1.0 (Sobrecarga: vibración + chispas)
    GROUND_PATROL --> ABDUCTING: Rayo activo & weight_ratio <= 1.0 (Despegue pesado)
    ABDUCTING --> FREE_FALL: Soltado / Fuera de alcance / Sin Antimateria / Aborto (Corta audio tensión)
    FREE_FALL --> GROUND_PATROL: Aterriza en ground_y (Impacto seco, 0 M.I.)
    ABDUCTING --> PROCESSED: Toca compuerta (Acredita M.I., reset Racha Pura 1.0x, evalúa Escala)
    PROCESSED --> [*]: Retirado (Libera cupo de reposición)
```
