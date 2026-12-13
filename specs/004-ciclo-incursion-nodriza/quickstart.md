# Quickstart & Validation: Ciclo Incursión y Nodriza MVP (`004-ciclo-incursion-nodriza`)

**Branch**: `004-ciclo-incursion-nodriza` | **Date**: 2026-12-10 | **Spec**: [spec.md](spec.md)

Guía de verificación end-to-end. Los detalles de entidades/fórmulas están en [data-model.md](./data-model.md) y los contratos en [contracts/incursion-cycle-mothership-contract.md](./contracts/incursion-cycle-mothership-contract.md).

## 1. Prerrequisitos

- Godot `4.4.1-stable` en `PATH` como `godot`.
- *(Opcional)* `gdtoolkit` (`gdlint`, `gdformat`).

## 2. Verificación automatizada (headless)

Desde la raíz del repositorio:

```bash
# 1. Suite GUT completa
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit,res://tests/integration -ginclude_subdirs -gexit

# 2. Cobertura 100% y pureza en src/core/
godot --headless -s tests/tools/verify_core_coverage.gd

# 3. Linter y formato
gdlint src/ tests/
gdformat --check src/ tests/
```

## 3. Escenarios de validación (mapeados a los Criterios de Éxito)

### 3.1 Temporizador de Antimateria (`SC-001`, `SC-002`)

1. **Inicio al 100%**: iniciar incursión → la barra arranca al `100%` (`percent_100() == 100.0`) sobre `max_seconds = 20` (`BigNumber`).
2. **Descenso lineal y suelo 0**: `AntimatterReserve.apply_drain` con `delta` arbitrario → `remaining` nunca `< 0`; con `delta > remaining` → `remaining.is_zero()` (suelo exacto).
3. **Pausa exacta**: `set_paused(true)` → `apply_drain(0.5)` no cambia `remaining`; `set_paused(false)` → reanuda desde el mismo valor (sin salto).
4. **30 vs 144 FPS y spike**: dos simulaciones con deltas `[1/30]×N` y `[1/144]×N` (y un spike `0.25 s`) producen el mismo descuento acumulado dentro de tolerancia; `0` negativos.

### 3.2 Fin de ronda automático (`SC-003`, `SC-004`)

1. Llevar Antimateria a `0` con entidades suspendidas en el haz → `finish(AGOTAMIENTO_ANTIMATERIA)`: rayo apagado (`beam_state.is_suction_enabled() == false`), vocales detenidas, `is_invulnerable == true`, `is_retreating == true`.
2. Las presas en tránsito (`ABDUCTING`) transicionan a `FREE_FALL` y **no** se contabilizan; las ya `PROCESSED` conservan su recompensa.
3. Al completarse `retreat_progress >= 1.0` → `GameState.apply_incursion_liquidation` suma exactamente `pending_biomass`/`pending_scrap` al banco global, conserva `scale_level`, y `SaveStore.write_cycle_update` completa un guardado atómico (verificar `save.json` y ausencia de `save.tmp`).

### 3.3 Mejoras comprables (`SC-005`)

1. **Compra válida**: saldo `>=` coste → descuenta exacto (`BigNumber`), `nivel` +1, coste siguiente actualizado según `coste(nivel) = 10 × 1.5^(nivel−1)`, guardado atómico. Caso borde: saldo **exactamente igual** al coste → compra válida y saldo `0` exacto.
2. **Compra inválida**: saldo insuficiente o nivel máximo → `purchase_upgrade` retorna `false` sin alterar saldo ni estado; botón deshabilitado con coste formateado (K/M/B/T).
3. **Convención de niveles**: Nivel 1 (display) → coste `10`; Nivel 2 → `15`; Nivel 3 → `22.5`. `get_upgrade_level(id) + 1` es el nivel de display.

### 3.4 Fuerza de Succión (`SC-005`, `FR-010`, `FR-011`)

1. Nivel 1: `suction_velocity_factor == 1.0`, `weight_capacity_factor == 1.0`; `boulder_beast_heavy` (`weight_ratio = 1.25`) sobrecarga (`1.25 > 1.0`).
2. Nivel 2: `suction_velocity_factor == 1.25`, `weight_capacity_factor == 1.25`; `boulder_beast_heavy` ahora levanta (`1.25 <= 1.25`).
3. La velocidad de elevación escala según `suction_power = 320 × (1 + 0.25 × interno)` de forma independiente de la tasa de fotogramas.

### 3.5 Metabolismo (`SC-006`, `FR-013`, `FR-014`, `FR-015`)

1. Factor = nivel (display): Nivel 1 → `×1.0`, Nivel 2 → `×2.0`, Nivel 3 → `×3.0`.
2. Recompensa exacta sin truncar: `base_biomass × size_multiplier × factor` en `BigNumber`; ningún valor positivo se convierte en `0` (caso "valores muy pequeños").
3. Combinación determinista con multiplicadores neutros (racha `1.0`, Cromosomas `1.0`) y formato legible (K/M/B/T).
4. **No afecta Chatarra**: las entidades `is_organic == false` no generan Biomasa (Metabolismo no aplica); el rendimiento de Chatarra permanece inalterado.

### 3.6 Reset de ciclo (`SC-007`, `FR-016`)

1. `apply_prestige_reset(...)` resetea `suction_force`/`metabolism` a `0` interno (= display Nivel 1) y conserva únicamente `mutant_chromosomes` y niveles GENETIC (neutros en esta iteración).

## 4. Validación manual en el editor

1. `godot --path .` → Nueva Partida → la incursión arranca con la barra al `100%`.
2. Abducir presas con el rayo; comprobar que la barra desciende y que al agotarse se dispara la retirada, el OVNI asciende y se carga la Nave Nodriza con el botín consolidado.
3. En la Nave Nodriza, comprar Fuerza de Succión/Metabolismo con Biomasa; verificar Nivel, coste siguiente y botón deshabilitado cuando el saldo es insuficiente.
4. Iniciar otra incursión y verificar que la nueva capacidad de peso/velocidad (Fuerza de Succión) y el multiplicador de Biomasa (Metabolismo) aplican desde el inicio.
