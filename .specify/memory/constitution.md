<!--
Sync Impact Report:
- Version change: 1.0.0 → 1.1.0 (2026-12-07, enmienda §VII: implementación directa sobre la rama activa del spec con commits atómicos; sub-ramas feature/us-XX pasan a ser opcionales)
- Artefactos revisados: specs/001-session-save-persistence/tasks.md (regla de ramas documentada)
- Previous: N/A → 1.0.0 (Ratificación inicial)
- Modified principles: Creación de los Principios I–VII
- Added sections: Estándares Técnicos y Arquitectura, Flujo de Trabajo y Gates de Calidad, Gobernanza y Política de Enmiendas
- Target location in repository: .specify/memory/constitution.md
- Follow-up TODOs: Ninguno (proyecto ratificado como IncrementalSteamGame sobre Godot 4.4.1-stable).
-->

# Constitución del Proyecto: `IncrementalSteamGame`

**Versión**: `1.1.0` | **Fecha de Ratificación**: `2026-12-05` | **Última Enmienda**: `2026-12-07`
**Stack Objetivo**: Godot `4.4.1-stable` · GDScript 4.x · GUT (Godot Unit Test) · GodotSteam (GDExtension) · Target Desktop (Steam)
**Equipo**: Desarrollo en pareja (2 integrantes)

> [!IMPORTANT]
> Esta Constitución define las leyes arquitectónicas, de calidad y de colaboración no negociables de `IncrementalSteamGame`. Toda especificación (`spec.md`), plan técnico (`plan.md`), descomposición de tareas (`tasks.md`) y Pull Request DEBE superar un **Constitution Check** contra los principios aquí establecidos antes de ser implementado o integrado en `main`.

---

## Principios Fundamentales

### I. Separación Estricta: Lógica Pura vs. Escenas (Nodes)

Toda la lógica de dominio —simulación matemática, fórmulas económicas, progresión, prestigio, avance de ticks, cálculo de progreso offline, serialización y migraciones— DEBE residir en clases puras de GDScript desacopladas por completo del `SceneTree`.

**Reglas no negociables:**
- **Cero dependencias de escena en el núcleo (`res://src/core/`)**: Las clases de dominio DEBEN heredar exclusivamente de `RefCounted`. Queda prohibido usar `Node`, `SceneTree`, `Engine.get_main_loop()`, `get_tree()`, temporizadores de nodo (`Timer`) o referencias a Autoloads dentro del dominio puro.
- **Puente único mediante Fachada Autoload delgada (`GameSession`)**: La interacción entre el `SceneTree` y la simulación DEBE pasar por una única fachada Autoload (`GameSession`) que:
  1. Instancia y mantiene el núcleo puro (`SimulationEngine` + `GameState`).
  2. Inyecta el `delta` del frame al acumulador de ticks y el tiempo UTC al cálculo offline.
  3. Expone comandos tipados hacia la UI (ej. `buy_generator(id: StringName) -> bool`, `perform_prestige() -> void`).
  4. Emite **Signals tipadas** cuando el estado cambia para que las vistas se actualicen de forma reactiva.
- **Custom Resources (`.tres`) estrictamente inmutables**: Los `Resource` personalizados (`.tres`) se reservan **exclusivamente** para datos estáticos de balance y definición de contenido (generadores, mejoras, hitos, logros). Queda prohibido mutar recursos `.tres` en tiempo de ejecución o almacenar en ellos estado volátil de la partida.
- **Testabilidad sin interfaz gráfica**: Todo el núcleo de simulación DEBE poder instanciarse y ejecutarse en modo headless (`godot --headless`) mediante GUT sin cargar ninguna escena `.tscn`.

**Criterio de verificación:** Ningún archivo bajo `res://src/core/` puede declarar `extends Node` ni invocar APIs de `SceneTree` o Autoloads; la suite de GUT del núcleo corre 100% headless sin instanciar escenas.

---

### II. Estándares Estrictos de GDScript 4.4+

El código base DEBE aprovechar el sistema de tipos estáticos de Godot 4.4.1-stable con tolerancia cero al tipado dinámico accidental y al acoplamiento frágil por rutas de nodos.

**Reglas no negociables:**
- **Tipado estático total**: Toda variable, constante, parámetro, valor de retorno y colección DEBE declararse con tipo explícito, incluyendo `Array[T]` y `Dictionary[K, V]` introducidos en Godot 4.4+. El uso de `Variant` queda restringido únicamente a fronteras explícitas de deserialización (JSON) con validación inmediata a tipos fuertes.
- **Warnings de tipado elevados a Error en `project.godot`**: El proyecto DEBE configurar como `ERROR` de compilación los avisos estrictos de GDScript:
  - `untyped_declaration`
  - `inferred_declaration` (o inferencia estricta solo donde el tipo estático sea inequívoco; prohibido inferir `Variant`)
  - `unsafe_property_access`
  - `unsafe_method_access`
  - `unsafe_cast`
  - `unsafe_call_argument`
  - `return_value_discarded`
  - `unused_signal`
- **Comunicación desacoplada**: La comunicación entre sistemas y escenas UI DEBE realizarse exclusivamente mediante **Signals tipadas** o **Custom Resources estáticos (`.tres`)**.
- **Prohibición de rutas relativas frágiles**: Queda estrictamente prohibido usar `get_node("../...")`, `$../../...` o búsquedas por nombres mágicos fuera del propio árbol interno de una escena. Dentro de una sub-escena aislada solo se admiten dependencias por `@export` o nodos propios con nombre único (`%NodeName`) asignados a variables `@onready` tipadas.
- **Linter y formateo automático**: Todo archivo `.gd` DEBE cumplir sin errores ni advertencias las reglas de `gdlint` y el formato canónico de `gdformat --check`.

**Criterio de verificación:** Compilación headless sin errores de tipado y paso limpio de `gdlint` + `gdformat --check` en CI.

---

### III. Precisión Matemática, Números Grandes y TDD Obligatorio

La economía de un juego incremental depende de estabilidad numérica absoluta a lo largo de múltiples órdenes de magnitud y de fórmulas verificadas matemáticamente antes de tocar la UI.

**Reglas no negociables:**
- **Representación `BigNumber` inmutable**: Todas las cantidades económicas, costos, tasas de producción y multiplicadores escalables DEBEN utilizar una clase propia inmutable `BigNumber` (`RefCounted`) compuesta por `mantissa: float` (IEEE 754 float64) y `exponent: int` (int64), soportando magnitudes hasta `~1e(9×10^18)`.
  - **Invariante de normalización**: Cero se representa estrictamente como `(mantissa = 0.0, exponent = 0)`. Todo valor no nulo se normaliza a `1.0 <= abs(mantissa) < 10.0`.
  - **Inmutabilidad**: Toda operación aritmética (`add`, `sub`, `mul`, `div`, `pow`, etc.) retorna una nueva instancia de `BigNumber` sin mutar los operandos.
- **Protección contra estados inválidos**: Queda prohibida la propagación silenciosa de `NaN`, `INF`, `-INF` o valores negativos en recursos/monedas. Las operaciones que reciban entradas no finitas o produzcan desbordamiento/subdesbordamiento de dominio DEBEN rechazarse o sanearse de forma explícita y determinista conforme al contrato unitario.
- **TDD obligatorio (Red → Green → Refactor)**: Toda fórmula de costo, producción, multiplicador, prestigio, `BigNumber`, tick de simulación, progreso offline, serialización y migración DEBE implementarse siguiendo TDD estricto **antes** de integrarse a `GameSession` o a cualquier escena.
- **Cobertura del 100% en dominio puro**: La capa de dominio puro (`res://src/core/`) requiere **100% de cobertura de tests unitarios en GUT**, incluyendo casos borde (`0`, valores mínimos, saltos de exponente masivos, compras múltiples `buy_max`, división por cero, `NaN`/`INF`, y no-negatividad).
- **Alcance en capa de presentación**: Las escenas UI no están sujetas a la exigencia de 100% de cobertura unitaria; los *smoke tests* de UI son opcionales y nunca sustituyen la cobertura del dominio puro.

**Criterio de verificación:** Los commits de dominio reflejan pruebas GUT previas o atómicas junto a la implementación, y la suite GUT completa pasa al 100% en headless CI.

---

### IV. Determinismo Temporal y Progreso Offline

El avance del juego DEBE ser matemáticamente consistente con independencia de la tasa de fotogramas (FPS), del hardware del jugador y de cierres prolongados de la aplicación.

**Reglas no negociables:**
- **Acumulador de tick fijo en juego activo**: La simulación online DEBE operar mediante un acumulador de paso fijo (`FIXED_TICK_SECONDS`, ej. `0.05s`–`0.1s` / 10–20 Hz) alimentado por el `delta: float` explícito inyectado en cada frame. El `delta` entrante DEBE acotarse con un techo por frame (`MAX_FRAME_DELTA`) para evitar espirales de muerte tras pausas del sistema o *alt-tab*.
- **Inyección de reloj UTC**: El dominio puro jamás invoca directamente el reloj del sistema operativo. El tiempo actual DEBE entrar como un entero UTC en segundos (`now_utc: int`) provisto por una interfaz inyectable (`ClockProvider`), permitiendo pruebas 100% deterministas de paso del tiempo.
- **Progreso offline por chunks discretos**: Al reanudar una partida, el tiempo transcurrido (`elapsed = now_utc - last_saved_utc`) DEBE procesarse mediante simulación discreta en chunks (reutilizando exactamente las mismas fórmulas puras del motor de simulación) para preservar coherencia económica sin bloquear el hilo principal al arrancar.
- **Límite offline y protección contra retroceso de reloj**:
  - Todo cálculo offline DEBE aplicar un tope máximo configurable (`MAX_OFFLINE_SECONDS`).
  - Si `now_utc < last_saved_utc` (reloj retrocedido o desfase horario), el delta offline se acota obligatoriamente a `0` (`clampi(elapsed, 0, MAX_OFFLINE_SECONDS)`). Nunca se restan recursos ni se aplican deltas negativos.

**Criterio de verificación:** Tests unitarios GUT verifican equivalencia de progreso a 30 FPS vs. 144 FPS, comportamiento en el límite `MAX_OFFLINE_SECONDS`, retroceso de reloj (`elapsed < 0`) y consistencia entre simulación online y chunks offline.

---

### V. Persistencia Local, Integridad y Compatibilidad con Steam Cloud

El sistema de guardado DEBE proteger el progreso del jugador frente a cierres inesperados, corrupción de disco, cambios de esquema entre versiones y sincronización multi-dispositivo en Steam Cloud.

**Reglas no negociables:**
- **Separación de datos sincronizados vs. locales**:
  - Partidas guardadas en `user://saves/` (directorio objetivo de **Steam Auto-Cloud**). Prohibido almacenar en estos archivos rutas locales, configuraciones de resolución/pantalla o identificadores dependientes del equipo.
  - Preferencias locales del dispositivo (audio, ventana, FPS, idioma) en `user://settings.cfg`, explícitamente excluidas de Steam Cloud.
- **Formato JSON canónico determinista y versionado**: Cada archivo de guardado DEBE serializarse en UTF-8 JSON canónico (claves ordenadas alfabéticamente y representación determinista de `BigNumber`) dentro de un sobre estándar:
  ```json
  {
    "schema_version": 1,
    "checksum_sha256": "<hex-sha256-del-payload-canonico>",
    "payload": { }
  }
  ```
- **Escritura atómica y backup rotativo**:
  1. Escribir el archivo completo a `<save>.tmp` y garantizar su cierre limpio en disco.
  2. Si existe un guardado activo previo válido, rotarlo a `<save>.bak`.
  3. Renombrar atómicamente `<save>.tmp` al archivo activo.
- **Validación de integridad y recuperación controlada**: Al cargar, DEBE validarse la estructura JSON y el `checksum_sha256` antes de deserializar el estado. Si el archivo principal está corrupto o alterado:
  1. Preservar una copia forense (`<save>.corrupt`) sin sobrescribirla silenciosamente.
  2. Intentar cargar y validar automáticamente `<save>.bak`.
  3. Emitir una señal/estado explícito hacia la UI informando si se recuperó desde backup o si la carga falló.
- **Migraciones puras y encadenadas**: Todo incremento de `schema_version` DEBE acompañarse de una función de migración pura determinista (`vN → vN+1`), encadenable secuencialmente hasta la versión actual y cubierta al 100% por tests GUT usando *fixtures* reales de versiones anteriores.
- **Sincronización Steam Auto-Cloud**: La sincronización en la nube se delega a **Steam Auto-Cloud** sobre `user://saves/`, manteniendo el subsistema de persistencia libre de acoplamiento directo a llamadas de red.

**Criterio de verificación:** Tests GUT cubren round-trip determinista (mismo estado → bytes y SHA-256 idénticos), detección de manipulación de un solo byte, recuperación vía `.bak` y cadena completa de migraciones.

---

### VI. Desacoplamiento del SDK de Plataforma (`PlatformService`)

El juego DEBE poder desarrollarse, probarse y ejecutarse en CI/CD o entornos sin cliente de Steam con cero fricción y cero fallos por dependencias nativas.

**Reglas no negociables:**
- **Binding mediante GodotSteam GDExtension**: La integración con Steamworks DEBE realizarse usando **GodotSteam vía GDExtension** sobre el binario oficial de Godot `4.4.1-stable`. Queda prohibido mantener compilaciones custom del motor.
- **Adaptador detrás de fachada (`PlatformService`)**: Toda funcionalidad dependiente de Steamworks (logros, estadísticas, Rich Presence, Steam Overlay, idioma de plataforma) DEBE encapsularse detrás del Autoload `PlatformService`, el cual delega en una interfaz tipada `PlatformBackend`.
- **Selección segura por feature tag y fallback automático**:
  - `SteamPlatformBackend` solo se instancia cuando el build incluye el feature tag de exportación `steam` **y** la extensión/cliente Steam inicializa correctamente.
  - En el editor local, builds de desarrollo, tests GUT y CI/CD headless se activa automáticamente `MockPlatformBackend` (simulando logros, estado de sesión y eventos en memoria sin efectos externos).
  - Si Steam no está disponible en tiempo de ejecución, `PlatformService` DEBE degradar de forma segura a `MockPlatformBackend` registrando un aviso controlado, sin bloquear ni cerrar el juego.
- **Aislamiento total del resto del código**: Ninguna clase en `res://src/core/` ni ninguna escena UI puede referenciar directamente símbolos de `Steam` o `GodotSteam`; toda invocación pasa por `PlatformService`.

**Criterio de verificación:** El juego arranca y la suite completa de GUT pasa en modo headless sin cliente Steam instalado ni extensión Steam activa; tests unitarios verifican el contrato de `PlatformService` con `MockPlatformBackend`.

---

### VII. Flujo de Trabajo en Pareja (Git + Godot 4.4+) y CI/CD

El flujo de trabajo DEBE minimizar conflictos en archivos propios de Godot (`.tscn`, `.tres`, `.uid`, `project.godot`) y garantizar calidad compartida mediante revisión cruzada y automatización.

**Reglas no negociables:**
- **Rama del spec y commits atómicos**:
  - Cada feature de Spec Kit se implementa directamente sobre su rama activa de especificación (ej. `001-session-save-persistence`), sin obligación de abrir sub-ramas por User Story. Las sub-ramas `feature/us-XX-descripcion-corta` (o `fix/...`, `chore/...`) son opcionales.
  - Cada tarea lógica se registra en un **commit atómico** siguiendo **Conventional Commits** con alcance de US/tarea (ej. `feat(us-02): add offline chunk simulator`, `test(us-02): add UTC rollback GUT cases`).
- **Aislamiento por sub-escenas**: Para evitar conflictos de merge en `.tscn` y `.tres`, cada integrante trabaja en sub-escenas independientes que se comunican únicamente mediante Signals tipadas de `GameSession` o Custom Resources estáticos.
- **Gestión obligatoria de archivos `.uid` (Godot 4.4+)**: Todo script, escena o recurso nuevo DEBE commitearse junto a su archivo `.uid` asociado en el mismo commit. Queda prohibido borrar o regenerar archivos `.uid` de forma masiva sin coordinación previa de la pareja.
- **Regla de «un solo dueño por PR» para archivos de alto conflicto**: Las modificaciones a `project.godot`, `Main.tscn` y `export_presets.cfg` (ej. registrar un Autoload, cablear sub-escenas en la raíz o ajustar presets) DEBEN aislarse en PRs pequeños, dedicados y de integración rápida para evitar colisiones entre ramas abiertas.
- **Protección de `main` y Four-Eyes Review**:
  - Queda prohibido hacer *push* directo a `main` o auto-aprobar PRs propios.
  - Todo merge a `main` exige obligatoriamente:
    1. **Four-Eyes Review**: al menos 1 aprobación explícita del compañero verificando diseño, tipado, tests y cumplimiento de esta Constitución.
    2. **CI en verde (GitHub Actions)**: ejecución automática de Godot `4.4.1-stable` headless + suite completa GUT + `gdlint` + `gdformat --check`.

**Criterio de verificación:** Reglas de *Branch Protection* activas en `main` requiriendo 1 aprobación de PR y todos los checks de GitHub Actions en estado `passed`.

---

## Arquitectura de Referencia y Fronteras de Directorios

La estructura del repositorio DEBE hacer físicamente evidente la frontera entre código puro, adaptadores, contenido estático y escenas:

```text
res://
├── src/
│   ├── core/                 # Dominio 100% puro (solo RefCounted, cero Nodes/Autoloads, 100% GUT)
│   │   ├── math/             # BigNumber y utilidades numéricas puras
│   │   ├── economy/          # Fórmulas de costos, producción, prestigio y balance
│   │   ├── simulation/       # GameState, SimulationEngine, ClockProvider, OfflineSimulator
│   │   └── persistence/      # SaveEnvelope, CanonicalJson, Checksum, Migraciones
│   ├── data/                 # Clases Resource de definiciones estáticas + archivos .tres inmutables
│   ├── services/             # Fachadas Autoload delgadas (GameSession, PlatformService + Backends)
│   └── ui/                   # Sub-escenas .tscn aisladas y controladores de presentación
├── scenes/
│   └── main/                 # Main.tscn (escena raíz de composición, bajo regla de PR dedicado)
├── tests/
│   ├── unit/                 # Suite GUT espejo de src/core/ y contratos de services/
│   └── fixtures/             # Guardados JSON históricos para pruebas de migración y corrupción
└── addons/
    ├── gut/                  # Godot Unit Test
    └── godotsteam/           # GodotSteam GDExtension
```

```mermaid
flowchart LR
    UI["Sub-escenas UI (.tscn)"] -- "Comandos tipados" --> GS["Autoload GameSession (Fachada)"]
    GS -- "Signals tipadas" --> UI
    GS --> CORE["Núcleo Puro (RefCounted: SimulationEngine, GameState, BigNumber)"]
    DATA["Recursos Estáticos (.tres inmutables)"] -- "Solo lectura" --> CORE
    GS --> PS["Autoload PlatformService"]
    PS -- "Tag 'steam'" --> STEAM["SteamPlatformBackend (GodotSteam GDExtension)"]
    PS -- "Dev / CI / Fallback" --> MOCK["MockPlatformBackend"]
    CORE --> SAVE["Persistencia JSON Canónico + SHA-256 (user://saves/)"]
    SAVE -. "Sync externo" .-> CLOUD["Steam Auto-Cloud"]
```

---

## Checklist de Cumplimiento (Constitution Check)

Todo plan técnico (`plan.md`) y toda revisión de PR (**Four-Eyes Review**) DEBE verificar los siguientes puntos antes de aprobarse:

- [ ] **Pureza del núcleo**: ¿Todo código en `src/core/` hereda solo de `RefCounted` y carece de dependencias a `Node`, `SceneTree`, `Time` directo o Autoloads?
- [ ] **Tipado y desacoplamiento**: ¿Cero warnings/errores de tipado estricto, cero `get_node("../...")`, colecciones tipadas (`Array[T]`, `Dictionary[K, V]`) y `gdlint`/`gdformat` limpios?
- [ ] **Precisión y TDD**: ¿Todos los valores escalables usan `BigNumber` inmutable y toda fórmula/regla de dominio cuenta con tests GUT al 100% escritos bajo TDD?
- [ ] **Determinismo temporal**: ¿La simulación usa tick fijo sobre `delta` inyectado y progreso offline por chunks con reloj UTC inyectable, tope máximo y protección contra retroceso?
- [ ] **Persistencia segura**: ¿Cambios en `GameState` actualizan el esquema de guardado, la serialización canónica, el `checksum_sha256` y añaden migración + fixture GUT si cambia `schema_version`?
- [ ] **Aislamiento de plataforma**: ¿Toda llamada a Steam pasa por `PlatformService` y funciona sin errores bajo `MockPlatformBackend`?
- [ ] **Higiene Git + Godot**: ¿Rama activa del spec (o sub-rama opcional), commits atómicos por tarea/US Conventional Commits, archivos `.uid` emparejados, sin conflictos en `project.godot`/`Main.tscn`, y CI en verde?

---

## Gobernanza y Política de Enmiendas

1. **Supremacía**: Esta Constitución prevalece sobre convenciones informales o decisiones ad hoc en ramas de funcionalidad.
2. **Proceso de Enmienda**: Cualquier modificación, adición o eliminación de un principio requiere:
   - Un Pull Request dedicado exclusivamente a `.specify/memory/constitution.md`.
   - **Consenso explícito de ambos integrantes** (autoría de uno + aprobación formal del otro en el PR).
   - Actualización de la versión siguiendo **Versionado Semántico**:
     - `MAJOR`: Eliminación o redefinición incompatible de un principio fundamental.
     - `MINOR`: Adición de un nuevo principio o ampliación material de reglas obligatorias.
     - `PATCH`: Aclaraciones de redacción, ejemplos o correcciones tipográficas sin cambio de requisitos.
   - Actualización del bloque *Sync Impact Report* al inicio del documento indicando qué plantillas o artefactos de Spec Kit deben revisarse tras el cambio.
3. **Gestión de Excepciones**: Si una tarea excepcional requiere apartarse temporalmente de una regla operativa (nunca de la pureza matemática ni de la seguridad de persistencia), la desviación DEBE documentarse en la sección *Complexity Tracking / Exceptions* del `plan.md` correspondiente, con justificación técnica, alcance acotado, aprobación de ambos desarrolladores y una tarea/issue de eliminación de deuda técnica antes del siguiente hito.
