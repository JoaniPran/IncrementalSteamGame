# Data Model: Ciclo de Vida de Partida, Magnitudes Escalables y Persistencia Segura

**Feature**: `001-session-save-persistence` | **Date**: `2026-12-07`
**Spec**: [spec.md](./spec.md) | **Research**: [research.md](./research.md)

Todas las clases del dominio puro (`res://src/core/`) heredan exclusivamente de `RefCounted` con tipado estático total de GDScript `4.4+` (`untyped_declaration = ERROR`). Las definiciones estáticas de contenido (`res://src/data/`) heredan de `Resource` y son estrictamente inmutables en tiempo de ejecución.

---

## 1. Entidades del Dominio Puro (`res://src/core/`)

### 1.1 `BigNumber` (`res://src/core/math/big_number.gd`)
Objeto de valor **inmutable** (`extends RefCounted`) para todas las magnitudes económicas escalables (`FR-001`, `FR-002`).

| Campo | Tipo GDScript 4.4+ | Regla / Invariante |
| ----- | ------------------ | ------------------ |
| `_mantissa` | `float` | Cero canónico: `0.0`. Valor positivo no nulo: `1.0 <= _mantissa < 10.0`. Jamás `NaN`, `INF` ni `-INF`. |
| `_exponent` | `int` | Cero canónico: `0`. En `int64` soporta hasta `~9×10^18` órdenes de magnitud. |

**Reglas de validación y operaciones puras:**
- **Inmutabilidad**: Ningún método muta `_mantissa` ni `_exponent`; toda operación retorna una nueva instancia `BigNumber`.
- **No-negatividad económica (contrato de constructores)**:
  - `BigNumber.try_parse(m, e) -> BigNumber` (estricto, usado en deserialización): **rechaza** valores negativos, `NaN` o `INF`, devolviendo `null` (error explícito para el llamador).
  - `BigNumber.from_non_negative(v) -> BigNumber` (tolerante, usado en cálculos): **acota** valores negativos a `BigNumber.ZERO()` y **rechaza** `NaN`/`INF` devolviendo `null`.
  - En `sub(other)`: si `other.gt(self)`, `sub_clamped(other)` retorna `BigNumber.ZERO()`.
- **Adición sin truncamiento espurio**: Si `self.is_zero()` retorna `other`; si `other.is_zero()` retorna `self`; si `abs(_exponent - other.exponent()) > 17` retorna el operando con mayor `_exponent`.
- **Formateo visual (`format_display() -> String`)**:
  - Si `_exponent < 0`: evalúa `value = _mantissa * pow(10.0, _exponent)`; muestra `"0"` si redondea a `0.00`, o hasta 2 decimales sin ceros finales innecesarios (ej. `"0.5"`, `"0.25"`).
  - Si `0 <= _exponent < 3` (`< 1.000`): formato numérico estándar (entero exacto cuando la fracción redondeada a 2 decimales es `0`, ej. `"0"`, `"80"`, `"999"`; o hasta 2 decimales si posee fracción significativa).
  - Si `3 <= _exponent < 15` (`1.000` a `< 1e15`): sufijos legibles `K` (`1e3`), `M` (`1e6`), `B` (`1e9`), `T` (`1e12`) con hasta 2 decimales sin ceros finales innecesarios (ej. `"1.5K"`, `"2.5M"`, `"3.5B"`, `"4.5T"`), promoviendo al sufijo superior o científica si el redondeo a 2 decimales alcanza `1000`.
  - Si `_exponent >= 15`: notación científica compacta con 2 decimales fijos (`"%.2fe%d"`), renormalizando si el redondeo a 2 decimales alcanza `10.00` (ej. `9.999e15` → `"1.00e16"`).

---

### 1.2 `GameState` (`res://src/core/simulation/game_state.gd`)
Estado consolidado y serializable de progresión del jugador (`extends RefCounted`).

| Campo | Tipo GDScript 4.4+ | Valor Inicial (`Nueva Partida`) | Regla / Invariante de Dominio |
| ----- | ------------------ | ------------------------------- | ----------------------------- |
| `biomass` | `BigNumber` | `BigNumber.ZERO()` | `>= 0`, finito (`FR-002`, `FR-004`). |
| `scrap` | `BigNumber` | `BigNumber.ZERO()` | `>= 0`, finito. **Independiente del piso frente al gasto**: puede bajar legítimamente a `0` al comprar mejoras aunque `irreversible_scrap_floor > 0` (`FR-003`). |
| `mutant_chromosomes` | `BigNumber` | `BigNumber.ZERO()` | `>= 0`, finito. Persiste y se acumula en `Cosecha Total (Prestigio)`; solo vuelve a `0` en `Nueva Partida` (`FR-004`, `FR-010`). |
| `scale_level` | `int` | `1` | Entero `>= 1` (`Escala 1: Micro / Jardín`). Monotónico creciente dentro del ciclo activo; vuelve a `1` en `Nueva Partida` o `Prestigio` (`FR-004`, `FR-017`). |
| `irreversible_scrap_floor` | `BigNumber` | `BigNumber.ZERO()` | `>= 0`, monotónicamente no decreciente dentro del ciclo (`nuevo >= anterior`); solo vuelve a `0` en `Nueva Partida` o `Cosecha Total (Prestigio)` (`FR-003`). |
| `active_zone` | `StringName` | `&"zone_1_micro_garden"` | Debe pertenecer al conjunto de zonas válidas para `scale_level` (en Escala 1: `&"zone_1_micro_garden"`). |
| `upgrade_levels` | `Dictionary[StringName, int]` | `{}` (todas en `0`) | Todo nivel almacenado cumple `level >= 0`. Claves ausentes equivalen a `nivel 0` (`FR-004`, `FR-017`). |
| `last_saved_utc` | `int` | `now_utc` (`>= 0`) | Segundos Unix UTC inyectados por `ClockProvider`. Si `now_utc < last_saved_utc` al cargar, `elapsed` se acota a `0` (`FR-018`). |

**Reglas de sanitización (`sanitize_invariants(valid_zones_by_scale) -> GameState`):**
1. Cualquier saldo nulo o negativo se reemplaza por `BigNumber.ZERO()`.
2. Si `scale_level < 1`, se corrige a `1`.
3. Si `active_zone` está vacía o no es válida para `scale_level`, se asigna la zona canónica de dicha escala (`&"zone_1_micro_garden"` para Escala 1).
4. Toda entrada en `upgrade_levels` con `level < 0` se corrige a `0`.
5. **Prohibición de inflación**: `sanitize_invariants()` **nunca** fuerza `scrap = max(scrap, irreversible_scrap_floor)` (`FR-003`, `SC-002`).

---

### 1.3 `IncursionSession` (`res://src/core/simulation/incursion_session.gd`)
Estado efímero en memoria de una incursión activa (`extends RefCounted`). **Nunca se serializa en `save.json`**; si la aplicación se cierra antes de liquidarse, se descarta por completo (`FR-018`).

| Campo | Tipo GDScript 4.4+ | Valor Base (`Zona 1`) | Regla / Invariante |
| ----- | ------------------ | --------------------- | ------------------ |
| `zone_id` | `StringName` | `&"zone_1_micro_garden"` | Zona espacial donde transcurre la incursión (`FR-004`). |
| `framing_scale` | `float` | `1.0` | Encuadre de cámara base (`1x` en Escala 1, `FR-004`). |
| `max_antimatter_seconds` | `float` | `20.0` | Capacidad máxima de Antimateria de la incursión (`20.0` en Escala 1). `> 0.0`. |
| `antimatter_seconds` | `float` | `20.0` | `0.0 <= antimatter_seconds <= max_antimatter_seconds` (`20.0 s` iniciales en `FR-004`). Se descuenta por ticks fijos de `SimulationEngine`. |
| `ufo_integrity_percent` | `float` | `100.0` | `0.0 <= ufo_integrity_percent <= 100.0` (`100%` inicial en `FR-005`). |
| `ufo_spawn_anchor` | `Vector2` | `Vector2(960.0, 140.0)` | Sector superior central del cielo sobre base `1920x1080` (`FR-005`). |
| `tractor_beam_active` | `bool` | `false` | Apagado por defecto al iniciar incursión (`FR-005`). |
| `pending_biomass` | `BigNumber` | `BigNumber.ZERO()` | Botín temporal no consolidado hasta liquidar la incursión. |
| `pending_scrap` | `BigNumber` | `BigNumber.ZERO()` | Botín temporal no consolidado hasta liquidar la incursión. |
| `is_finished` | `bool` | `false` | Pasa a `true` únicamente al agotarse Antimateria o abortar incursión para evitar doble liquidación. |

---

### 1.4 `SaveEnvelope` y Resultados de Persistencia (`res://src/core/persistence/save_envelope.gd`)
Sobre versionado e íntegro para almacenamiento en `user://saves/save.json` (`extends RefCounted`).

| Campo | Tipo GDScript 4.4+ | Regla / Invariante |
| ----- | ------------------ | ------------------ |
| `schema_version` | `int` | Versión actual: `2` (`CURRENT_SCHEMA_VERSION = 2`). Entero `>= 1`. Versiones `1 <= v < 2` se migran; `v > 2` se bloquea. |
| `checksum_sha256` | `String` | Cadena hex minúscula de 64 caracteres correspondiente al `SHA-256` del JSON canónico UTF-8 de `payload`. |
| `payload` | `Dictionary[String, Variant]` | Representación serializada canónica de `GameState` con claves ordenadas alfabéticamente. |

**Enumeración de estado de carga al arranque (`StartupSaveStatus`):**
- `NO_SAVE`: Primera ejecución limpia (sin `save.json`, `save.bak` ni evidencia de corrupción). `"Continuar"` deshabilitado.
- `LOADED_PRIMARY`: `save.json` íntegro (o migrado exitosamente desde `1 <= schema_version < CURRENT_SCHEMA_VERSION`). `"Continuar"` habilitado con resumen.
- `RECOVERED_FROM_BACKUP`: `save.json` dañado (preservado en `save.corrupt`) y `save.bak` íntegro restaurado automáticamente. `"Continuar"` habilitado + aviso no bloqueante (`FR-016`).
- `CORRUPT_UNRECOVERABLE`: `save.json` dañado (preservado en `save.corrupt`) y `save.bak` ausente o también dañado. `"Continuar"` deshabilitado + aviso `"Archivo de guardado dañado"` (`FR-016`).
- `NEWER_VERSION_BLOCKED`: `save.json` íntegro pero con `schema_version > CURRENT_SCHEMA_VERSION`. No se altera ni marca corrupto; `"Continuar"` deshabilitado + aviso de actualización requerida (`FR-017`).

---

### 1.5 `SettingsState` (`res://src/core/persistence/settings_state.gd`)
Preferencias globales locales del dispositivo (`extends RefCounted`), persistidas en `user://settings.cfg` (`FR-011`, `FR-013`).

| Campo | Tipo GDScript 4.4+ | Valor por Defecto | Regla / Invariante |
| ----- | ------------------ | ----------------- | ------------------ |
| `master_volume_percent` | `int` | `100` | Acotado siempre con `clampi(v, 0, 100)`. |
| `music_volume_percent` | `int` | `100` | Acotado siempre con `clampi(v, 0, 100)`. |
| `sfx_volume_percent` | `int` | `100` | Acotado siempre con `clampi(v, 0, 100)`. |
| `satirical_gore_enabled` | `bool` | `true` | `Modo Gore Satírico` activado por defecto en primera apertura (`FR-013`). |

---

## 2. Recursos Estáticos Inmutables (`res://src/data/`)

### 2.1 `UpgradeDefinition` (`res://src/data/upgrade_definition.gd`)
Definición declarativa estática (`extends Resource`, archivos `.tres` de solo lectura en `res://src/data/upgrades/`).

| Propiedad `@export` | Tipo GDScript 4.4+ | Regla / Invariante |
| ------------------- | ------------------ | ------------------ |
| `id` | `StringName` | Identificador único estable (ej. `&"bio_seed_01"`, o futuros `&"5.1.1"`). No vacío. |
| `display_name` | `String` | Nombre legible para tarjeta UI en Nave Nodriza. |
| `description` | `String` | Descripción funcional visible al jugador. |
| `branch` | `Branch` (`int`) | `0 = BIOLOGICAL` (moneda: `Biomasa`, se reinicia en Prestigio), `1 = ENGINEERING` (moneda: `Chatarra`, se reinicia en Prestigio), `2 = GENETIC` (moneda: `Cromosomas Mutantes`, **se conserva** en Prestigio y solo se reinicia en `Nueva Partida`). |
| `base_cost_mantissa` | `float` | `>= 1.0` y `< 10.0` (costo base normalizado). |
| `base_cost_exponent` | `int` | `>= 0`. |
| `cost_growth_factor` | `float` | `>= 1.0`. Costo del nivel actual `n`: `base_cost * pow(cost_growth_factor, n)`. |
| `max_level` | `int` | `>= 0` (`0` = niveles ilimitados). |

**Recursos semilla incluidos en esta iteración (`res://src/data/upgrades/`):**
1. `bio_seed_01.tres` (`branch = BIOLOGICAL`)
2. `eng_seed_01.tres` (`branch = ENGINEERING`)
3. `gen_seed_01.tres` (`branch = GENETIC`)

---

## 3. Transiciones de Estado del Ciclo de Sesión y Persistencia

```mermaid
stateDiagram-v2
    [*] --> BootSequence: Arranque de aplicacion
    BootSequence --> MainMenu_NoSave: Settings aplicados + NO_SAVE
    BootSequence --> MainMenu_Ready: Settings aplicados + LOADED_PRIMARY / RECOVERED_FROM_BACKUP
    BootSequence --> MainMenu_Blocked: Settings aplicados + CORRUPT_UNRECOVERABLE / NEWER_VERSION_BLOCKED

    MainMenu_NoSave --> IncursionZone1: "Nueva Partida" (init base + write_reset)
    MainMenu_Blocked --> OverwriteModal: "Nueva Partida" (si NEWER_VERSION_BLOCKED)
    MainMenu_Blocked --> IncursionZone1: "Nueva Partida" directa (si CORRUPT_UNRECOVERABLE)

    MainMenu_Ready --> OverwriteModal: "Nueva Partida"
    OverwriteModal --> MainMenu_Ready: "Cancelar" (sin tocar disco)
    OverwriteModal --> IncursionZone1: "Confirmar" (purga .bak + write_reset, conserva settings.cfg)

    MainMenu_Ready --> Mothership: "Continuar" (restaura GameState consolidado)

    IncursionZone1 --> Mothership: Fin / Aborto de incursion (liquida botin + write_cycle + toast 1.5s)
    Mothership --> Mothership: Compra mejora (descuenta saldo + sube nivel + write_cycle + toast 1.5s)
    Mothership --> Mothership: Cosecha Total / Prestigio (reinicia Bio/Eng, conserva Gen, acredita Cromosomas, purga .bak + write_reset + toast 1.5s)
    Mothership --> IncursionZone1: Iniciar nueva incursion
```
