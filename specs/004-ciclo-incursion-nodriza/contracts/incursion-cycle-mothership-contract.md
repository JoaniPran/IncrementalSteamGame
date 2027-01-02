# Contract: Ciclo de Incursión y Nave Nodriza (`004-ciclo-incursion-nodriza`)

**Branch**: `004-ciclo-incursion-nodriza` | **Date**: 2026-12-10 | **Spec**: [../spec.md](../spec.md)

Contratos formales entre el dominio puro (`src/core/`) y las capas de presentación (`src/services/`, `src/ui/`).

## 1. `GameSession` Facade Contract (`src/services/game_session.gd`)

### 1.1 New Typed Signals

```gdscript
signal incursion_antimatter_changed(remaining_seconds: float, max_seconds: float, percent: float)
signal incursion_fuel_critical_changed(is_critical: bool)
signal incursion_retreat_started(reason: int)
signal incursion_invulnerability_changed(is_invulnerable: bool)
```

Semántica:
- `incursion_antimatter_changed`: emitida cuando el valor drenado cambia de tick (o en `incursion_started`/`incursion_pause_changed`). `percent` ∈ `[0.0, 1.0]`.
- `incursion_fuel_critical_changed`: emitida al cruzar `AntimatterReserve.FUEL_CRITICAL_THRESHOLD_PERCENT`; la UI reproduce/detiene la alarma.
- `incursion_retreat_started(reason)`: emitida al dispararse `finish()`; `reason == FinishReason.AGOTAMIENTO_ANTIMATERIA` (0).
- `incursion_invulnerability_changed`: emitida al entrar/salir de `is_invulnerable`.

### 1.2 Typed Commands & Getters (extensión/consolidación)

- `start_incursion() -> bool` / `start_new_game(...) -> bool`
  - Tras crear `IncursionSession`, resuelve `IncursionAbductionParams` con `MothershipUpgradeEffects.resolve_params(base, suction_level, metabolism_level)` (niveles de `_game_state.upgrade_levels`) y lo aplica vía `set_incursion_abduction_params`.
- `purchase_upgrade(upgrade_id: StringName) -> bool`
  - Sin cambios funcionales; persiste atómicamente (`write_cycle_update`) y emite `upgrade_purchased`/`state_changed`. El catálogo incluye `suction_force` y `metabolism`.
- `get_upgrade_definitions() -> Array[UpgradeDefinition]`
  - Debe incluir los dos nuevos `.tres` (rutas añadidas a `UPGRADE_RESOURCE_PATHS`).
- `get_active_incursion() -> IncursionSession`
  - Expone `antimatter.remaining_seconds`, `antimatter.percent_100()`, `is_retreating`, `is_invulnerable`, `retreat_progress`, `finish_reason`.

### 1.3 Automatic round-closure flow (US 4.1.2 / FR-005..FR-008)

```text
GameSession._process(delta)
  → ticks = SimulationEngine.advance_frame(delta)          # delta acotado (MAX_FRAME_DELTA)
  → if ticks > 0 and _active_incursion != null:
      _active_incursion.apply_antimatter_tick(ticks * FIXED_TICK_SECONDS)
      emit incursion_antimatter_changed(...)
      if _active_incursion.is_finished:
          step retreat (delta inyectado) → retreat_progress
          when retreat_progress >= 1.0:
              liquidate: GameState.apply_incursion_liquidation(session, now_utc)
              persist:  _persist_cycle_update(state)        # guardado atómico
              emit:     incursion_ended(false) → state_changed → screen_requested(MOTHERSHIP)
```

Invariantes del flujo:
- Solo hay **un** camino de liquidación automática (refactor de `complete_incursion` para reutilizarlo, sin duplicar).
- `incursion_ended(was_aborted = false)` para agotamiento; el aborto por Integridad 0 queda fuera de alcance.

## 2. `IncursionSession` & `AntimatterReserve` Pure Contract (`src/core/simulation/`)

- `AntimatterReserve.apply_drain(delta: float) -> bool`
  - `false` (sin cambio) si `delta <= 0.0`, `NaN`, `INF` o `drain_state == PAUSED`.
  - Si no, `remaining = BigNumber.min_val(remaining.sub_clamped(BigNumber.from_non_negative(delta)), max_seconds)` y retorna `true` si alcanzó `BigNumber.zero()` (agotado).
- `AntimatterReserve.set_paused(paused: bool) -> void` — congela/reauna el drenado sin pérdida de tiempo.
- `IncursionSession.finish(reason: FinishReason) -> void` — apaga rayo, detiene vocales, fija `is_invulnerable = true`, inicia retirada.
- `IncursionSession.step_retreat(delta: float) -> void` — avanza `retreat_progress` (`clamp 0..1`).
- `IncursionSession.step_frame(...)` — conserva el contrato `Array[StringName]` (released ids) de `SPEC-002`; tras `is_finished`, el rayo queda `force_off` y las entidades `ABDUCTING` transicionan a `FREE_FALL` (liberación por gravedad, `FR-006`).

## 3. UI Sub-Scene Contracts (`src/ui/`)

### 3.1 `IncursionHud.tscn` (`incursion_hud.gd`)

- **`%UniqueName` Nodes nuevos** (`@onready` tipado):
  - `%AntimatterBar: ProgressBar` — `max_value = 100.0`, `value = antimatter.percent_100()`; arranca al `100%`, desciende lineal, suelo `0`; alterna entre rojo intenso (`DANGER_RED`) y violeta intenso (`CRITICAL_VIOLET`) mientras `is_critical()`, restaurando cian (`CYAN_PRIMARY`) al recuperar `>= 25%` o finalizar.
  - `%FuelCriticalLabel: Label` — texto `"Antimateria Crítica"`, visible cuando `is_critical()` (`< 25%` y `> 0%`).
  - `%CriticalAlarmSfx: AudioStreamPlayer` — asignado al bus `&"SFX"`, con `@export var critical_alarm_stream: AudioStream` (o placeholder procedural `AudioStreamWAV` en memoria si es `null`), pitando con cadencia `AntimatterReserve.critical_alarm_interval_sec()`.
- **Signal Wiring**: añade `incursion_antimatter_changed`, `incursion_fuel_critical_changed`, `incursion_retreat_started`, `incursion_ended`, `incursion_invulnerability_changed`.

### 3.2 `IncursionZone1.tscn` (`incursion_zone_1.gd`)

- **Retirada**: al recibir `incursion_retreat_started`, ignora entrada de vuelo (el dominio ya pone `velocity = Vector2.ZERO`), interpola el OVNI (`%UfoNode`) fuera de pantalla usando `retreat_progress`, detiene `%TractorBeamSfx` y todas las voces, y oculta rayo/anillo.
- **Invulnerabilidad**: al recibir `incursion_invulnerability_changed(true)`, activa un indicador visual (ej. tintado/parpadeo) y deja de reaccionar a cualquier daño (contrato futuro).
- **Cese de alarmas**: al recibir `incursion_fuel_critical_changed(false)` (por fin de ronda), detiene la alarma de combustible.

### 3.3 `Mothership.tscn` (`mothership.gd`)

- **Filtrado de catálogo**: itera `GameSession.get_upgrade_definitions()` y muestra **solo** los ids de `ACTIVE_UPGRADE_IDS` (inicialmente `[&"suction_force"]`, luego `[&"suction_force", &"metabolism"]`), ocultando las semillas placeholder (`bio_seed_01`/`eng_seed_01`/`gen_seed_01`) que permanecen como contratos futuros; si el catálogo filtrado queda vacío, muestra `%NoActiveUpgradesLabel`.
- **Tarjetas de mejora**: para cada `UpgradeDefinition` activo:
  - Muestra **Nivel = `get_upgrade_level(id) + 1`** (display 1-based; corrige el actual "Nv. 0").
  - Muestra **coste formateado** con `BigNumber.format_display()` (K/M/B/T) del siguiente nivel.
  - **Deshabilita** el botón cuando `UpgradeCalculator.is_max_level(def, level)` o `!UpgradeCalculator.can_afford(state, def)` (`FR-012`), sin alterar saldo ni estado.
- **Compra**: `GameSession.purchase_upgrade(id)` (ya persiste atómicamente y emite `state_changed`).

## 4. Neutral Parameterized Contracts (out of scope, Escala 1)

- **Racha Pura orgánica** (`US 3.1.4`): multiplicador neutro `1.0` (inactivo).
- **Cromosomas Mutantes** (`Prestigio`): bonificadores neutros `1.0`.
- **Daño enemigo** (`US 4.3.1`): sin proyectiles/daño; `is_invulnerable` queda como contrato consumible por el sistema futuro.
- **Batería Orgánica**: `max_seconds` parametrizado (base `20 s`), sin mejora comprable en esta iteración.
