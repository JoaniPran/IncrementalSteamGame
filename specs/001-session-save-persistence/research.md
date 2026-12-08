# Research & Architectural Decisions: Ciclo de Vida de Partida, Magnitudes Escalables y Persistencia Segura

**Feature**: `001-session-save-persistence` | **Date**: `2026-12-07`
**Spec**: [spec.md](./spec.md) | **Constitution**: `v1.0.0`

Este documento consolida la investigación técnica de la Fase 0, resolviendo todas las decisiones de diseño, patrones de Godot `4.4.1-stable` y estrategias de pruebas necesarias para implementar las Historias de Usuario `1.1.1`, `1.1.2` y `1.1.3` con cumplimiento estricto de la Constitución del proyecto.

---

## 1. Frontera entre Dominio Puro (`RefCounted`) y Fachada Única (`GameSession`)

- **Decision**: Implementar la totalidad de las reglas matemáticas, económicas, de estado de sesión y de persistencia/migración bajo `res://src/core/` heredando exclusivamente de `RefCounted` (incluyendo `SaveStore` y `SettingsStore`, que emplean `FileAccess`, `DirAccess`, `HashingContext` y `ConfigFile` sin depender de `Node` ni `SceneTree`), exponiendo un único punto de contacto hacia la interfaz a través del Autoload `GameSession` (`res://src/services/game_session.gd`), acompañado únicamente por `PlatformService` para el aislamiento de Steamworks.
- **Rationale**: Cumple de manera exacta el Principio I de la Constitución (cero nodos/escenas en el núcleo y puente Autoload único con comandos y señales tipadas). Permite instanciar y probar `BigNumber`, `GameState`, `IncursionSession`, `UpgradeCalculator`, `SaveStore` y `SettingsStore` al 100% en modo `godot --headless` bajo GUT sin montar escenas `.tscn` ni depender de Autoloads globales.
- **Alternatives considered**:
  - *Autoloads múltiples (`SaveService`, `SettingsService`, `EventBus`)*: Rechazado porque introduce estado global fragmentado, acopla escenas UI a múltiples singletons y contradice explícitamente la regla constitucional de puente único mediante `GameSession`.
  - *Lógica de persistencia dentro de nodos de escena UI*: Rechazado por impedir TDD headless puro y mezclar presentación con reglas de integridad/recuperación.

---

## 2. Representación Inmutable y Formateo Visual de `BigNumber`

- **Decision**: Construir `BigNumber` (`res://src/core/math/big_number.gd`, `extends RefCounted`) como objeto de valor inmutable respaldado por `mantissa: float` (IEEE 754 `float64`) y `exponent: int` (`int64`).
  - **Normalización canónica**: El valor cero se representa únicamente como `(mantissa = 0.0, exponent = 0)`. Todo valor positivo no nulo mantiene el invariante `1.0 <= mantissa < 10.0` (en el dominio económico de `bio-harvest`, los constructores y operaciones de recursos rechazan o sanean entradas `NaN`, `INF` o negativas según contrato explícito).
  - **Operaciones sin truncamiento prematuro**: En `add` y `sub`, cuando `abs(exp_a - exp_b) > 17` (más allá de los ~15–17 dígitos significativos de `float64`), la operación retorna de forma determinista una nueva instancia equivalente al operando de mayor orden sin producir `0` espurio ni `NaN`; para diferencias `<= 17`, escala la mantisa menor por `pow(10.0, delta_exp)` y renormaliza.
  - **Formateo visual (`format_display() -> String`)**: Conforme a `FR-001` (clarificado en `/speckit-clarify`), todo valor `< 10^6` (`exponent < 6`) se formatea en representación numérica estándar legible (entero exacto si la parte fraccionaria redondeada a 2 decimales es cero, o hasta 2 decimales sin ceros finales superfluos para valores pequeños), y todo valor `>= 10^6` (`exponent >= 6`) se formatea en notación científica compacta con 2 decimales fijos en la mantisa (`"%.2fe%d" % [mantissa_redondeada, exponente_ajustado]`, cuidando el caso borde donde redondear `9.999` a 2 decimales promueve la mantisa a `1.00` e incrementa `exponent + 1`).
- **Rationale**: Satisface el Principio III de la Constitución (inmutabilidad, normalización estricta, soporte hasta `~1e(9×10^18)`) y evita discrepancias visuales entre Menú Principal y Nave Nodriza.
- **Alternatives considered**:
  - *Sufijos cortos (`K`, `M`, `B`, `T`, `Qa`, `Qi`)*: Descartado en `/speckit-clarify` a favor de transición limpia a notación científica en `10^6` para evitar ambigüedad lingüística (billón corto vs. largo) y tablas finitas de sufijos.
  - *Mutación in-place de instancias `BigNumber`*: Prohibido por el Principio III porque provoca efectos colaterales silenciosos al compartir referencias de saldos entre `GameState` y snapshots de UI.

---

## 3. Catálogo Declarativo Inmutable (`UpgradeDefinition`) y Retención en Prestigio

- **Decision**: Definir la clase `UpgradeDefinition` (`res://src/data/upgrade_definition.gd`, `extends Resource`) con propiedades exportadas de solo lectura en tiempo de ejecución: `id: StringName`, `display_name: String`, `branch: int` (`enum Branch { BIOLOGICAL = 0, ENGINEERING = 1, GENETIC = 2 }`), `base_cost_mantissa: float`, `base_cost_exponent: int`, `cost_growth_factor: float` y `max_level: int` (`0` = sin límite). La fórmula pura `cost(n) = base_cost * (cost_growth_factor ^ n)` se evalúa en `UpgradeCalculator` (`res://src/core/economy/upgrade_calculator.gd`, `RefCounted`), mientras que los niveles comprados viven únicamente en `GameState.upgrade_levels: Dictionary[StringName, int]`. Se incluyen 3 recursos `.tres` semilla inmutables (`bio_seed_01.tres`, `eng_seed_01.tres`, `gen_seed_01.tres`) para verificar de extremo a extremo `FR-007(c)` y `FR-010`.
- **Rationale**: Desacopla la infraestructura de persistencia y transacciones del balance definitivo de las mejoras `5.1.1`–`5.4.1` (fuera de alcance por `SB-002`), respeta la inmutabilidad de `.tres` del Principio I y permite que `apply_prestige_reset()` distinga determinísticamente qué claves reiniciar a `0` (`BIOLOGICAL` y `ENGINEERING`) y cuáles preservar (`GENETIC`).
- **Alternatives considered**:
  - *Almacenar `current_level` dentro del propio `.tres`*: Prohibido por el Principio I (mutación de recursos estáticos en runtime).
  - *Hardcodear las 5 mejoras `5.1.1`–`5.4.1` con curvas provisionales inventadas*: Rechazado para no contradecir `SB-002` en `spec.md` ni introducir deuda de rebalanceo.

---

## 4. JSON Canónico, `SHA-256` y Escritura Atómica Compatible con Steam Auto-Cloud

- **Decision**:
  1. **Serialización canónica (`CanonicalJson`)**: Serializador recursivo puro en GDScript que ordena alfabéticamente todas las claves de diccionarios en cada nivel, rechaza `NaN`/`INF`, formatea enteros sin parte decimal y serializa cada `BigNumber` como objeto canónico `{"e": exponent, "m": snapped_or_exact_float_string_or_number}` determinista (usando representación textual/numérica canónica consistente en ida y vuelta para evitar variaciones de último bit entre plataformas).
  2. **Integridad (`Checksum`)**: Cálculo de `SHA-256` en hexadecimal minúscula mediante `HashingContext` (`HashingContext.HASH_SHA256`) sobre los bytes UTF-8 exactos de la cadena JSON canónica del `payload`.
  3. **Transacción en disco (`SaveStore`)**: Directorio `user://saves/` con archivo principal `save.json`, temporal `save.tmp`, respaldo de ciclo `save.bak` y copia forense acotada `save.corrupt` (un único slot forense que preserva la corrupción más reciente sin crecimiento ilimitado de cuota en Steam Auto-Cloud):
     - *Actualización ordinaria de ciclo*: escribir y cerrar `save.tmp` → verificar lectura/flush → si existe `save.json` íntegro previo, copiar/renombrar a `save.bak` → renombrar `save.tmp` a `save.json` (`DirAccess.rename_absolute`).
     - *Reinicio intencional (`Nueva Partida` / `Cosecha Total`)*: escribir y cerrar `save.tmp` → eliminar `save.bak` previo si existe (`FR-010`) → renombrar `save.tmp` a `save.json`.
- **Rationale**: Cumple íntegramente el Principio V de la Constitución y `FR-009`..`FR-016`. Garantiza que un apagón en cualquier instrucción deje intacto o bien `save.json` o bien `save.bak`, sin depender de APIs de red de Steam Cloud.
- **Alternatives considered**:
  - *`JSON.stringify()` nativo directo sobre `Dictionary` sin ordenamiento recursivo*: Rechazado porque el orden de inserción de claves puede variar tras migraciones, alterando el hash `SHA-256` para un mismo estado lógico.
  - *`ResourceSaver` binario/texto de Godot (`.tres`/`.res`) para guardados*: Rechazado por riesgo de ejecución arbitraria al cargar recursos externos y por incumplir el formato JSON canónico exigido por el Principio V.

---

## 5. Migraciones Secuenciales y Protección ante Versiones Futuras (`Steam Cloud`)

- **Decision**: `SaveEnvelope` valida primero sintaxis JSON, presencia de `schema_version: int`, `checksum_sha256: String` y `payload: Dictionary`, y coincidencia exacta del hash `SHA-256` antes de evaluar la versión:
  - Si `schema_version > CURRENT_SCHEMA_VERSION`: retorna estado `UNSUPPORTED_NEWER_VERSION` (`FR-017`). `SaveStore` **no** mueve el archivo a `save.corrupt`, **no** rota ni sobrescribe `save.bak`, y `GameSession` deshabilita `"Continuar"` emitiendo aviso de actualización requerida (exigiendo modal de confirmación `FR-006` si el usuario decide igualmente pulsar `"Nueva Partida"`).
  - Si `1 <= schema_version < CURRENT_SCHEMA_VERSION`: `SaveMigrator` encadena funciones puras `migrate_v{N}_to_v{N+1}(payload: Dictionary) -> Dictionary`, rellena claves nuevas con sus valores por defecto y ejecuta `GameState.sanitize_invariants()` (garantizando `scale_level >= 1`, niveles `>= 0`, recursos `>= 0`, y manteniendo `scrap` independiente de `irreversible_scrap_floor` para respetar `FR-003`).
- **Rationale**: Protege partidas sincronizadas entre múltiples PCs / Steam Deck con distinta versión instalada y cumple 100% con el Principio V y las aclaraciones de `/speckit-clarify`.
- **Alternatives considered**:
  - *Tratar `schema_version > CURRENT_SCHEMA_VERSION` como corrupción*: Rechazado porque sobrescribiría con `.bak` o destruiría progreso legítimo proveniente de una versión más nueva sincronizada por Steam Cloud.

---

## 6. Preferencias Locales (`user://settings.cfg`) y Buses de Audio

- **Decision**: Persistir `Preferencias Globales del Dispositivo` en `user://settings.cfg` mediante `ConfigFile` encapsulado en `SettingsStore` (`res://src/core/persistence/settings_store.gd`, `RefCounted`), separado físicamente de `user://saves/` (por lo que queda fuera de Steam Auto-Cloud). Define sección `[audio]` (`master_volume = 100`, `music_volume = 100`, `sfx_volume = 100`) y `[gameplay]` (`satirical_gore_enabled = true`). Si el archivo no existe, falla al parsear o contiene valores fuera de `[0, 100]`, `SettingsStore.load_settings()` restaura silenciosamente valores por defecto / acota con `clampi(val, 0, 100)` (`FR-013`). `GameSession` traduce cada porcentaje `[0..100]` a decibelios (`linear_to_db(percent / 100.0)`, silenciando el bus con `AudioServer.set_bus_mute(idx, percent == 0)`) sobre `res://default_bus_layout.tres` (`Master`, `Music`, `SFX`).
- **Rationale**: Cumple el Principio V (exclusión de configuración local de Steam Cloud) y la aclaración Q4 de `/speckit-clarify`.
- **Alternatives considered**:
  - *Guardar preferencias dentro de `save.json`*: Prohibido por el Principio V y rompería `FR-006` / `SC-007` al sobrescribir o sincronizar ajustes entre equipos con distinto hardware de audio.

---

## 7. Configuración 2D (`1920x1080`, `keep`), Shell Reactivo `Main.tscn` y Trabajo en Paralelo

- **Decision**:
  - Configurar en un **PR inicial dedicado de bootstrap** (`Principio VII`): `project.godot` con renderizador `Forward+`, viewport `1920x1080`, `stretch/mode = "canvas_items"`, `stretch/aspect = "keep"`, `default_bus_layout.tres` (`Master`, `Music`, `SFX`), registro de Autoloads `PlatformService` y `GameSession`, vendoring de `res://addons/gut/` y escena raíz `res://scenes/main/Main.tscn`.
  - `Main.tscn` actúa únicamente como **shell reactivo** con un contenedor de pantallas (`%ScreenHost`) y una capa superior persistente (`%OverlayLayer` que aloja `SaveNotificationOverlay.tscn` para el indicador `"Guardado"` de `1.5s` y banners de error/recuperación). `Main.gd` escucha `GameSession.screen_requested` e instancia/libera las sub-escenas aisladas (`MainMenu.tscn`, `IncursionZone1.tscn`, `Mothership.tscn`), eliminando conflictos de merge entre los 2 desarrolladores.
- **Rationale**: Garantiza encuadre `1x` idéntico en monitores 16:9, 16:10 (Steam Deck) y 21:9, mantiene visible el indicador `"Guardado"` (`1.5s`) incluso durante transiciones entre incursión y Nave Nodriza (`FR-007(b)` + `FR-008`), y permite paralelismo total sin colisiones en `.tscn` ni `.uid`.
- **Alternatives considered**:
  - *`SceneTree.change_scene_to_file()` directo desde botones UI*: Rechazado porque destruye la escena activa durante la transición e interrumpiría el temporizador visual de `1.5s` del indicador `"Guardado"` al liquidar una incursión hacia la Nave Nodriza.
  - *`stretch/aspect = "expand"`*: Rechazado porque altera el ancho visible del suelo en `Zona 1` a encuadre `1x` según la relación de aspecto del monitor.

---

## 8. Estrategia TDD con GUT Headless y Aislamiento de Pruebas

- **Decision**: Integrar `GUT` (`res://addons/gut/` compatible con Godot `4.4.1-stable`) y ejecutar la suite mediante `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit`.
  - Inyectar `ClockProvider` (`MockClockProvider` en tests, `SystemClockProvider` en producción usando `int(Time.get_unix_time_from_system())`) para probar determinísticamente `last_saved_utc` y retrocesos de reloj (`now_utc < last_saved_utc` → `0`).
  - Parametrizar en `SaveStore` y `SettingsStore` la ruta base de trabajo (`base_dir: String = "user://saves"` y `settings_path: String = "user://settings.cfg"`), inyectando directorios aislados por test (`user://test_tmp_<id>/`) limpiados en `after_each()` para probar corrupción de 1 byte, `.tmp` huérfanos, recuperación desde `.bak`, copia forense `.corrupt`, bloqueo por `schema_version` futura y fixtures JSON en `res://tests/fixtures/` sin contaminar la partida real del desarrollador.
- **Rationale**: Satisface los Principios III, IV, V, VI y VII (100% cobertura unitaria headless en `src/core/`, TDD Red → Green → Refactor y CI en GitHub Actions sin cliente Steam).
- **Alternatives considered**:
  - *`GdUnit4` o runner ad-hoc*: Rechazado porque la Constitución ratifica explícitamente `GUT` en su Stack Objetivo y criterios de verificación de CI.
