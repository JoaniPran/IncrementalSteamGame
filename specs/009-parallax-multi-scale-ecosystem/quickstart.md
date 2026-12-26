# Quickstart: Validación End-to-End (009)

**Feature**: `009-parallax-multi-scale-ecosystem`

Guía de validación de los escenarios de aceptación del `spec.md` vía tests GUT headless y comandos
de proyecto. No contiene implementación; los detalles de modelos y contratos están en
[`data-model.md`](data-model.md) y [`contracts/`](contracts/).

---

## 1. Prerrequisitos

- Godot `4.4.1-stable` en `PATH` (`godot --version`).
- Addon GUT en `addons/gut/` y `gdtoolkit` (`gdlint`, `gdformat`) disponibles.
- Rama activa: `sprint-2/009-parallax-multi-scale-ecosystem`.

---

## 2. Suite unitaria (dominio puro, 100% cobertura)

```bash
# Toda la suite GUT headless
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit

# Solo los tests nuevos de 009
godot --headless -s addons/gut/gut_cmdln.gd \
  -gtest=res://tests/unit/simulation/test_residual_batch_controller.gd \
  -gtest=res://tests/unit/simulation/test_parallax_hierarchy.gd \
  -gtest=res://tests/unit/simulation/test_terrain_entity_state.gd \
  -gtest=res://tests/unit/simulation/test_suction_penalty.gd \
  -gexit
```

### Verificación de cobertura del núcleo
```bash
godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://tests/unit/setup/test_verify_core_coverage.gd -gexit
```

### Lint y formato (gates de CI)
```bash
gdlint src/ tests/
gdformat --check src/ tests/
```

---

## 3. Escenarios de aceptación (mapeados a tests)

| Escenario (spec) | Test GUT |
|---|---|
| US1-S1: residuales de N presentes reducidas ≤ 1/4 con área de captura proporcional | `test_terrain_entity_state.gd` → `effective_visual_size` reduce `visual_size` y mantiene `base_biomass`/`weight_ratio` intactos |
| US1-S2: agrupado por lotes acotados, FPS-independiente | `test_residual_batch_controller.gd` → `step` con `delta` 30/144 FPS equivalente, lote ≤ 8, tope heredado, reciclaje a ~2 pantallas |
| US1-S3: ratio de peso ≤ 0.10 (penalización ≤ 9%, ascenso ≥ 91%) | `test_suction_penalty.gd` + `test_mothership_upgrade_effects.gd` → `scale_capacity_mult` efectivo en `max_weight_capacity` |
| US1-S4: polifonía ≤ 3 voces y matriz de suspensión | `test_abduction_polyphony_tracker.gd` + `test_incursion_session.gd` (Pausa/Retirada/Nodriza) |
| US1-S5 / FR-009: depuración a N+2 y regla generalizada S−1 | `test_residual_batch_controller.gd` → `purge_older_than(S)` conserva `S−1`, depura `≤ S−2` |
| US2-S1/S3: desplazamiento proporcional y anclaje 1:1 | `test_parallax_hierarchy.gd` → factores monótonos, `sun=0`, `ground=1` |
| US2-S2: promoción de planos un slot al subir de escala | `test_parallax_hierarchy.gd` → `active_layers(S)` promueve +1 slot y genera fondo nuevo |
| US2-S4: suelo/sombra/anillo/entidades anclados 1:1 | `test_parallax_hierarchy.gd` → `ground_factor == 1.0` siempre; capturables no sufren paralaje |
| Edge: NaN/INF/negativos, sin truncar a cero | `test_parallax_hierarchy.gd` + `test_residual_batch_controller.gd` (saneamiento de magnitudes escalables) |

---

## 4. Validación integrada (opcional, smoke)

```bash
# Ciclos de integración existentes + residuales
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/integration -gexit
```

- `test_scrap_scale_progression_cycle.gd`: evolucionar `1→2→3` y verificar que las residuales de
  Escala 1 persisten en Escala 2 (reducidas) y se depuran en Escala 3.
- `test_prestige_reset_cycle.gd`: Cosecha Total restaura proporciones/hitboxes/tablas de peso
  originales y la jerarquía de Escala 1.

---

## 5. Resultados esperados

- Suite unitaria verde con cobertura `100%` de `src/core/`.
- `gdlint` y `gdformat --check` sin errores ni advertencias.
- Cero ejecuciones de estas mecánicas en progreso offline; cero `NaN`/`INF`/`-INF`/negativos en
  valor residual, relación de peso, factor de profundidad o proporciones.
