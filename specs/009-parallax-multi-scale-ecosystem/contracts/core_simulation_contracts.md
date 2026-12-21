# Contratos de Dominio Puro (`src/core/simulation/`)

**Feature**: `009-parallax-multi-scale-ecosystem`
**Restricción**: Todas las clases heredan únicamente de `RefCounted`, con tipado estático estricto
(GDScript 4.4+) y cero dependencias de `Node`, `SceneTree`, `Time` o Autoloads.

---

## 1. `TerrainEntityState` *(SIN EXTENSIÓN DE RESIDUALES — ELIMINADO)*

> [!NOTE]
> Se eliminaron `origin_scale_tier`, `is_residual`, `residual_visual_ratio`, `effective_visual_size()`, `effective_visual_scale()`, `CycleState.PURGED`, `ResidualBatchController` y `ResidualFrameEvents`. Al subir de escala se conservan las entidades activas existentes y solo se reclasifican amenazas/presas según la nueva escala.

---

## 2. `ResidualBatchController` y `ResidualFrameEvents` *(ELIMINADOS)*

---

## 3. `ParallaxHierarchy` (nuevo)

```gdscript
class DepthLayerSnapshot extends RefCounted:
	var origin_scale: int = 1
	var slot_index: int = 0
	var factor: float = 0.0
	var retired: bool = false

func active_layers(active_scale: int, profile: ParallaxProfile) -> Array[DepthLayerSnapshot]
func sun_factor(profile: ParallaxProfile) -> float
func ground_factor(profile: ParallaxProfile) -> float
```

**Garantías**:
- `active_layers(...)` conserva capas con `origin ∈ {S−1, S}`, retira `origin ≤ S−2` (FR-014),
  promueve +1 slot por escala (`slot_index = base_slot + (S − origin)`), marca `retired` al superar
  el último slot decorativo, y añade un fondo nuevo `origin = S` en `slot 0`.
- `factor` finito, `> 0.0`, `< 1.0`, monótono (`far < mid < near`) y monótono por escala.
- `sun_factor(...) == 0.0` y `ground_factor(...) == 1.0` siempre (sol fijo, suelo 1:1).

---

## 4. Succión y color del haz

```gdscript
# MothershipUpgradeEffects (extensión)
static func resolve_params(
	base: IncursionAbductionParams,
	suction_level: int,
	metabolism_level: int,
	scale_capacity_mult: float = 1.0
) -> IncursionAbductionParams

# TractorBeamState (extensión)
var has_only_residual_prey: bool = false
var heaviest_abducting_weight_ratio: float = 0.0
```

**Garantías**:
- `effective_max_weight_capacity = BASE_MAX_WEIGHT_CAPACITY × weight_capacity_factor(suction_level)
  × scale_capacity_mult` y `effective_suction_power = BASE_SUCTION_POWER × suction_velocity_factor
  (suction_level) × scale_capacity_mult`; saneado `> 0.0` y finito.
- `SuctionPenalty` sin cambios: `ratio = weight_ratio / max_weight_capacity`;
  `penalty = clampf(0.90 × ratio, 0.0, 0.90)`; `lift = clampf(1.0 − 0.90 × ratio, 0.10, 1.0)`
  (curva canónica 006b). Con `ratio ≤ 0.10`: `penalty ≤ 9%`, `lift ≥ 91%`, sin sobrecarga.
- Color (FR-006): solo residuales → `SUCTION_COLOR_GREEN`; mixto → color del objetivo de mayor
  `weight_ratio` (la principal N+1); sin abducidas → estado off.

---

## 5. Persistencia (sin cambios)

- `GameState` no añade campos; `schema_version` y `checksum_sha256` intactos; sin migración
  (FR-011). El estado residual y de paralaje es volátil de incursión activa y nunca se ejecuta en
  progreso offline (FR-018).
