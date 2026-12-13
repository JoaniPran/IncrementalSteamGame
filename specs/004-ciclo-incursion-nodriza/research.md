# Research & Technical Decisions: Ciclo Incursión y Nodriza MVP (`004-ciclo-incursion-nodriza`)

**Branch**: `004-ciclo-incursion-nodriza` | **Date**: 2026-12-10 | **Spec**: [spec.md](spec.md)

## 1. Antimateria como `BigNumber` (interpretación literal de `FR-017`)

- **Decision**: La reserva de Antimateria se modela en **`BigNumber`** inmutable, no en `float64`. Invariante: `BigNumber.zero() <= remaining <= max_seconds`, con delta acotado por cuadro (`SimulationEngine.MAX_FRAME_DELTA = 0.25 s`) y suelo exacto `0`. El drenado por tick convierte el `delta` (`float`, de `FIXED_TICK_SECONDS`) con `BigNumber.from_non_negative(delta)` y resta con `sub_clamped`; el ratio `percent()` se deriva a `float` (`mantissa() * 10^exponent()`) para la barra del HUD.
- **Rationale**: `FR-017` enumera explícitamente la Antimateria entre las magnitudes que DEBEN usar "Magnitud Escalable"; modelarla en `BigNumber` elimina la reinterpretación spec↔plan y unifica la aritmética bajo un solo tipo inmutable, sin propagación de `NaN`/`INF`. El rango `0..20 s` es acotado, por lo que el coste de `BigNumber` por tick es despreciable.
- **Alternatives considered**:
  - Antimateria en `float64`: rechazado en esta iteración; si bien ofrecía precisión sobrada y reutilizaba `float antimatter_seconds`, contradecía la redacción literal de `FR-017` y de `Key Entities`.

## 2. `AntimatterReserve` como única fuente de verdad (consolidación)

- **Decision**: Introducir `AntimatterReserve` (`RefCounted`) en `src/core/simulation/` con `max_seconds`, `remaining_seconds`, `drain_state` (`ACTIVE`/`PAUSED`), `is_depleted()`, `percent()` y `apply_drain(delta)`. `IncursionSession` lo compone como `antimatter`, y `GameSession` deja de mantener los duplicados `_antimatter_seconds`/`_antimatter_max_seconds`: se limita a inyectar el `delta` vía `SimulationEngine.advance_frame`.
- **Rationale**: Hoy la Antimateria vive duplicada (`GameSession._antimatter_seconds` e `IncursionSession.antimatter_seconds`), lo que es fuente de divergencia. El spec (`Key Entities`) define la "Reserva de Antimateria" como entidad propia. Consolidarla en una clase pura la hace 100% testeable (drenado, pausa, suelo, crítico) sin `SceneTree`.
- **Alternatives considered**:
  - Mantener el `float` directamente en `IncursionSession`: rechazado por no aislar los invariantes de drenado/pausa en una unidad con cobertura propia.

## 3. Determinismo temporal: delta acotado y congelamiento exacto en pausa

- **Decision**: `AntimatterReserve.apply_drain(delta)` ignora `delta <= 0.0`/`NaN`/`INF`, resta con `remaining = BigNumber.min_val(remaining.sub_clamped(BigNumber.from_non_negative(delta)), max_seconds)` y **no** descuenta cuando `drain_state == PAUSED`. La pausa congela el valor exacto sin acumular tiempo (no hay "delta pendiente" que se aplique al reanudar). El techo por cuadro lo garantiza el caller (`GameSession` → `SimulationEngine.advance_frame`, que ya clampa a `MAX_FRAME_DELTA`), reutilizando el acumulador de tick fijo de `SPEC-001`.
- **Rationale**: Satisface `FR-003`/`FR-004`/`SC-002`: equivalencia `30 FPS` vs `144 FPS`, `0` valores negativos, `0` pérdidas de tiempo al pausar/reanudar, y suelo exacto `0`. La congelación es "exacta" porque al pausar no se descuenta ningún tick y al reanudar se reanuda desde el mismo valor.
- **Alternatives considered**:
  - Reanudar compensando el delta acumulado durante la pausa: rechazado; viola el requisito de "congelar el porcentaje exacto".

## 4. Cierre de ronda: `FinishReason` y secuencia de retirada reutilizable

- **Decision**: `IncursionSession` añade `enum FinishReason { AGOTAMIENTO_ANTIMATERIA = 0 }` (extensible), `finish_reason`, `is_retreating`, `is_invulnerable` y `retreat_progress` (0→1). `finish(reason)` apaga el rayo (`force_off`), detiene vocales, fija `is_invulnerable = true` e inicia la retirada. La retirada avanza por `step_retreat(delta)` con `RETREAT_DURATION_SECONDS` parametrizado; al completarse (`retreat_progress >= 1.0`), `GameSession` liquida y transita a la Nave Nodriza. El motivo `AGOTAMIENTO_ANTIMATERIA` queda como único disparador, y la máquina de retirada es reutilizable para el futuro disparador de Integridad 0.
- **Rationale**: `FR-005` exige apagado de rayo, cese de alarmas, bloqueo de entradas y retirada; `FR-006` liberación por gravedad; `FR-007` invulnerabilidad. El estado vive en `src/core/` (determinista y testeable), y la presentación solo renderiza el ascenso usando `retreat_progress`. La enumeración de motivo hace la secuencia reutilizable (`FR-005` nota explícita).
- **Alternatives considered**:
  - Retirada como tween/presentación pura: rechazado; pondría el fin de ronda fuera del dominio puro y no sería testeable headless.

## 5. Fuerza de Succión: factor lineal aditivo sobre velocidad y capacidad de peso

- **Decision**: El nivel de Fuerza de Succión (`interno` 0-based) produce un factor `f(nivel) = 1 + 0.25 × interno` que escala **dos** magnitudes en `IncursionAbductionParams`:
  - `suction_power = BASE_SUCTION_POWER × f` (`BASE_SUCTION_POWER = 320.0`).
  - `max_weight_capacity = BASE_MAX_WEIGHT_CAPACITY × f` (`BASE_MAX_WEIGHT_CAPACITY = 1.0`).
  Con esto, `boulder_beast_heavy` (`weight_ratio = 1.25`) sobrecarga en Nivel 1 (`1.25 > 1.0`) y levanta en Nivel 2 (`1.25 <= 1.25`), cumpliendo `FR-010` y `FR-011`.
- **Rationale**: `FR-010` fija la velocidad; `FR-011` (cualitativa) exige "reducir la penalización por peso". Escalar `max_weight_capacity` con el mismo factor es simétrico, determinista y reutiliza el mecanismo de sobrecarga ya existente (`weight_ratio > max_weight_capacity` en `AbductionLoopController`).
- **Alternatives considered**:
  - Curva independiente de capacidad (`+0.5`/nivel): rechazado por añadir un parámetro sin ganancia de balance en Escala 1.
  - Solo velocidad sin tocar peso: rechazado; dejaría `FR-011` sin implementar.

## 6. Metabolismo: `factor = nivel` (entero) sin truncamiento

- **Decision**: `factor Metabolismo = nivel` (display, 1-based) = `interno + 1`. Se resuelve como `metabolism_multiplier = float(metabolism_level + 1)` en `IncursionAbductionParams` y se aplica en la cadena existente `base_biomass.mul_scalar(size_multiplier).mul_scalar(metabolism_multiplier)`. La multiplicación por un entero en `BigNumber` es exacta, por lo que **ningún valor positivo se trunca a `0`** y el redondeo "hacia arriba (techo)" de la clarificación se cumple por construcción (no existe redondeo en la ruta). `FR-015` se garantiza porque el controlador solo procesa entidades `is_organic == true` (la Chatarra es inmune al haz y no genera Biomasa).
- **Rationale**: El factor entero elimina cualquier pérdida de precisión/truncamiento; no se necesita `ceil()` porque no hay división ni conversión entera en la ruta de recompensa. `BigNumber` conserva representación exacta (`mantissa × 10^exponent`).
- **Alternatives considered**:
  - `metabolism_multiplier` en `BigNumber`: rechazado; `mul_scalar(float(level))` es exacto para enteros y evita churn innecesario.

## 7. Curva de coste y convención de niveles (0-based interno + display +1)

- **Decision**: Mantener el almacenamiento 0-based de `GameState.upgrade_levels` (herencia) y `UpgradeCalculator.calculate_cost(def, current_level) = base × growth^current_level`. El "Nivel 1" del spec es **display** (`= interno + 1`). Con `base_cost = 10` y `growth = 1.5`: comprar desde display Nivel 1 cuesta `10 × 1.5^0 = 10`; desde Nivel 2, `15`; desde Nivel 3, `22.5`, etc. (equivalente a `coste(nivel) = base × 1.5^(nivel−1)`).
- **Rationale**: Evita bump de `schema_version` y reescritura de `UpgradeCalculator`/`GameState`/tests; el `apply_prestige_reset` ya resetea BIOLOGICAL/ENGINEERING a `0` (= display Nivel 1), cumpliendo `FR-016`. Solo se corrige el render del HUD de Nodriza (hoy muestra "Nv. 0").
- **Alternatives considered**:
  - Migrar a 1-based en todo el dominio: rechazado; implicaría `schema_version 3`, migración v2→v3 y reescritura de cálculo/tests sin beneficio funcional.

## 8. Snapshot de efectos al iniciar la incursión

- **Decision**: `GameSession.start_incursion()`/`start_new_game()` resuelve, una sola vez, `IncursionAbductionParams` desde los niveles vigentes de `suction_force`/`metabolism` mediante `MothershipUpgradeEffects.resolve_params(...)` y lo aplica con `set_incursion_abduction_params(...)`.
- **Rationale**: Las compras solo ocurren en la Nave Nodriza (entre incursiones); el nivel es fijo durante una incursión. Evita re-lectura por frame y mantiene el dominio determinista.
- **Alternatives considered**:
  - Re-leer niveles por frame: rechazado; innecesario y acoplaría el controlador a `GameState`.

## 9. Definiciones `.tres` dedicadas (`suction_force`, `metabolism`)

- **Decision**: Añadir `src/data/upgrades/suction_force.tres` y `src/data/upgrades/metabolism.tres`, ambos `UpgradeDefinition` con `branch = BIOLOGICAL`, `base_cost_mantissa = 1.0`, `base_cost_exponent = 1` (→ `10`), `cost_growth_factor = 1.5` y `max_level = 10`. Las semillas placeholder (`bio_seed_01`, `eng_seed_01`, `gen_seed_01`) permanecen intactas como contratos futuros.
- **Rationale**: Modela cada mejora como contenido estático inmutable (Principio I/II) y las hace visibles automáticamente en la Nodriza (que ya itera `get_upgrade_definitions()`).
- **Alternatives considered**:
  - Reconvertir `bio_seed_01`: rechazado; rompería el catálogo semilla y su semántica de contrato.

## 10. Persistencia sin cambio de esquema y guardado atómico reutilizado

- **Decision**: `schema_version` permanece `2`. Las nuevas claves `suction_force`/`metabolism` en `upgrade_levels` ya están cubiertas por el esquema v2 (`Dictionary` de niveles). El guardado atómico en liquidación (`complete_incursion`/nueva auto-liquidación) y en compra (`purchase_upgrade`) reutiliza `SaveStore.write_cycle_update` (`FR-008`, `FR-009`, `SC-004`).
- **Rationale**: Cero riesgo de corrupción y cero migración; cumple `FR-008`/`FR-009` con la maquinaria ya validada en `SPEC-001`.
- **Alternatives considered**:
  - Persistir estado de incursión activa: rechazado; el estado de incursión es volátil (`IncursionSession` nunca se persiste) conforme a `SPEC-001/002/003`.

## 11. Contratos de señales entre `src/core/` y nodos visuales

- **Decision**: Añadir en `GameSession` signals tipadas: `incursion_antimatter_changed(remaining_seconds, max_seconds, percent)`, `incursion_fuel_critical_changed(is_critical)`, `incursion_retreat_started(reason)`, `incursion_invulnerability_changed(is_invulnerable)`; y un umbral parametrizado `FUEL_CRITICAL_THRESHOLD_PERCENT = 25.0` en `AntimatterReserve` para la alarma de combustible crítico (que se apaga al finalizar/pausar). La UI (HUD Antimateria, Rayo Tractor, OVNI, UI Nodriza) se suscribe de forma reactiva.
- **Rationale**: Principio II (comunicación por signals tipadas); desacopla el drenado puro de la presentación y permite testear el contrato headless.
- **Alternatives considered**:
  - Polling de la UI en `_process`: rechazado; la barra ya se actualiza por frame, pero los eventos discretos (fin de ronda, crítico, retirada) deben ser push para evitar condiciones de carrera visuales.

## 12. Consolidación del fin de ronda automático en `GameSession`

- **Decision**: `GameSession` detecta `_active_incursion.is_finished` tras `apply_antimatter_tick` y, al completarse `retreat_progress`, ejecuta la liquidación (`GameState.apply_incursion_liquidation`) + `_persist_cycle_update` + `incursion_ended.emit(false)` + `state_changed` + `screen_requested(MOTHERSHIP)`. El método `complete_incursion(...)` existente se reutiliza/refactoriza para esta ruta, evitando un segundo camino de liquidación.
- **Rationale**: `US 4.1.2`/`FR-008` exigen fin automático sin intervención del jugador; hoy `complete_incursion` no se invoca desde ninguna escena.
- **Alternatives considered**:
  - Botón manual "Volver a la Nodriza": rechazado; el fin debe ser automático al agotarse la Antimateria.
