# Contract: `GameSession` Facade — Chatarra (M.I.) y Evolución de Escala

**Owner**: `src/services/game_session.gd`  
**Consumers**: `src/ui/incursion/incursion_zone_1.gd`, `src/ui/incursion/incursion_hud.gd`, `tests/unit/services/`, `tests/integration/`

## Signals Tipadas (Nuevas / Extendidas)

```gdscript
signal scrap_collected(
	amount: BigNumber,
	pending_scrap: BigNumber,
	effective_scrap: BigNumber,
	world_position: Vector2,
	mass_category: int
)
signal scale_evolution_started(
	from_scale: int,
	to_scale: int,
	new_irreversible_floor: BigNumber
)
signal scale_evolution_progressed(
	progress: float,
	interpolated_ufo_scale: float,
	interpolated_beam_width_mult: float,
	interpolated_framing_scale: float
)
signal scale_evolution_completed(
	new_scale: int,
	reclassified_threat_ids: Array[StringName]
)
signal incursion_hud_scrap_updated(
	pending_scrap: BigNumber,
	effective_scrap: BigNumber,
	current_scale: int,
	next_threshold: BigNumber,
	progress_ratio: float
)
```

## Comandos Tipados (Nuevos / Extendidos)

| Comando | Firma | Contrato Observable |
|---|---|---|
| `abort_incursion_emergency()` | `() -> void` | Finaliza la incursión activa con `FinishReason.ABORTO_EMERGENCIA`: detiene generación nueva, suelta objetos en ascenso sin acreditar Chatarra, descarta `pending_scrap` sin tocar `scale_level` ni `irreversible_scrap_floor`. |
| `get_effective_scrap()` | `() -> BigNumber` | Retorna `game_state.scrap.add(active_incursion.pending_scrap)` (o `game_state.scrap` fuera de incursión). |
| `get_current_scale_level()` | `() -> int` | Retorna `game_state.scale_level` (`1..4`). |
| `get_irreversible_scrap_floor()` | `() -> BigNumber` | Retorna `game_state.irreversible_scrap_floor`. |

## Reglas de Persistencia Atómica
- Al dispararse `scale_evolution_started`, `GameSession` actualiza inmediatamente `game_state.scale_level` y `game_state.irreversible_scrap_floor` de forma monotónica y ejecuta guardado atómico (`SaveStore.save_atomic`) en ese mismo ciclo, sin esperar al cierre de la incursión.
