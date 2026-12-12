# Research & Technical Decisions: Loop de Abducción Orgánica y HUD Base (`003-loop-abduction`)

**Branch**: `003-loop-abduction` | **Date**: 2026-12-09 | **Spec**: [spec.md](spec.md)

## 1. Piso Mínimo de Succión en `TractorBeamState`

- **Decision**: Extender `TractorBeamState.get_suction_effectiveness_at(world_point: Vector2, min_floor: float = 0.20) -> float` para devolver `clampf(1.0 - (along / effective_vertical_reach), clampf(min_floor, 0.0, 1.0), 1.0)` siempre que `is_point_in_beam(world_point)` sea `true` (eliminando el retorno `0.0` cuando `along > effective_vertical_reach`).
- **Rationale**: Garantiza la clarificación de `FR-002`: sin importar la altitud del OVNI dentro de `SafeAirspaceBounds`, cualquier presa dentro de la columna OBB del haz recibe al menos el `20%` (`0.20`) de `PotenciaSuccion`, permitiendo abducir desde gran altura a menor velocidad y manteniendo `0.0` fuera del volumen efectivo.
- **Alternatives considered**:
  - Escalar `effective_vertical_reach` dinámicamente con la altura del OVNI: rechazado porque acoplaría el rango óptimo al techo de `SafeAirspaceBounds` y dificultaría futuras mejoras de alcance (`PotenciaSuccion` / alcance en Nave Nodriza).

## 2. Determinismo Temporal (`30 FPS` vs `144 FPS` y *Frame Spikes*)

- **Decision**: Acotar `dt` en `IncursionSession.step_frame` con `SimulationEngine.MAX_FRAME_DELTA` (`0.25 s`) y ejecutar la integración de física de entidades en `AbductionLoopController` mediante sub-pasos fijos máximos (`MAX_SUBSTEP_DT = 1.0 / 120.0`, aprox. `0.00833 s`), combinados con detección de captura por distancia segmento-punto entre la posición anterior y actual del sub-paso hacia `hatch_world_origin`, y clamping estricto `position.y <= ground_y` en aterrizaje.
- **Rationale**: Con sub-pasos de `<= 8.33 ms`, tanto un frame de `30 FPS` (`33.3 ms` → 4 sub-pasos) como uno de `144 FPS` (`6.94 ms` → 1 sub-paso) o un *spike* de `0.25 s` integran trayectorias equivalentes. La detección segmento-punto impide que una presa rápida salte la zona de captura de la compuerta, y el clamp en `ground_y` garantiza `0` penetraciones del terreno.
- **Alternatives considered**:
  - Usar un único paso Euler por frame con `dt` completo: rechazado porque a `30 FPS` o tras un *alt-tab* (`0.25 s`), la velocidad de succión o gravedad podría atravesar `ground_y` o saltar la compuerta.
  - Usar `RigidBody2D` / `CharacterBody2D` de Godot: rechazado porque viola el Principio I de la Constitución (`src/core/` 100% puro sin `Node` ni motor de físicas acoplado al `SceneTree`).

## 3. Control de Polifonía Vocal (*Drop-New*) y SFX de Licuadora

- **Decision**: Implementar `AbductionPolyphonyTracker` en `src/core/simulation/` con `MAX_PANIC_VOICES = 3` cupos fijos (`Array[StringName]`) y política *drop-new*: si los 3 cupos están ocupados al superar `10 px` de despegue (`ground_y - position.y >= 10.0`), la nueva entidad asciende en silencio sin interrumpir las voces activas. Para el sonido de trituradora/licuadora, aplicar un tope conservador `MAX_BLENDER_LAYERS = 3` con ventana mínima de solapamiento/cooldown (`BLENDER_COOLDOWN_SEC = 0.06`) y variación de pitch (`0.92x–1.12x`), mapeado en `IncursionZone1` a un pool de `AudioStreamPlayer` en el bus `SFX`.
- **Rationale**: Desacopla la regla de polifonía de `AudioServer` para poder probar ráfagas de `8+` entidades en `< 0.25 s` de forma 100% determinista y headless en GUT, mientras la capa de presentación solo reproduce/detiene el `AudioStreamPlayer` asignado al `slot_index` correspondiente.
- **Alternatives considered**:
  - Gestionar la polifonía únicamente con `AudioStreamPlayer.max_polyphony` en la escena: rechazado porque no sería verificable en tests unitarios headless del dominio puro ni permitiría detener inmediatamente la voz asociada a una entidad específica al pausar, liberar o capturar.

## 4. Aritmética `BigNumber`, Formato Canónico e Invariantes de Biomasa

- **Decision**: Reutilizar `BigNumber` (`src/core/math/big_number.gd`) para `base_biomass`, `pending_biomass` y el cálculo `base_biomass.mul_scalar(size_multiplier).mul_scalar(metabolism_multiplier)`, sanitizando cualquier resultado `null` (por entrada negativa, `NaN` o `INF`) a `BigNumber.zero()`. Usar `BigNumber.format_display()` tanto en el HUD como en los popups flotantes (`"+" + reward.format_display()`).
- **Rationale**: `BigNumber` ya implementa normalización inmutable `(mantissa, exponent)` y `DISPLAY_SCIENTIFIC_EXP_THRESHOLD = 6` (`< 1,000,000` estándar, `>= 10^6` científico compacto con 2 decimales), cumpliendo el Principio III y `FR-009`/`FR-010`/`FR-011`.
- **Alternatives considered**:
  - Usar `float` nativo para recompensas de Zona 1 y convertir al final: rechazado por el Principio III (prohibición de aritmética económica fuera de `BigNumber`).

## 5. Recursos Estáticos `.tres` vs. Dominio Puro (`src/data/` → `src/core/`)

- **Decision**: Definir `EntitySpeciesDefinition extends Resource` en `src/data/entity_species_definition.gd` con presets `.tres` inmutables en `src/data/entities/` (ej. estándar/hormiga, grande `>= 2.0`/vaca, pesada `weight_ratio > 1.0`, chatarra inorgánica) y un método de conversión `to_config() -> EntitySpeciesConfig` que construye la estructura pura `RefCounted` en `src/core/simulation/`.
- **Rationale**: Respeta la frontera estricta del Principio I: los tests unitarios de `src/core/` construyen `EntitySpeciesConfig` directamente en memoria sin cargar `.tres` ni depender de `ResourceLoader`, mientras que `IncursionZone1` / `GameSession` cargan los `.tres` inmutables una sola vez.
- **Alternatives considered**:
  - Pasar `EntitySpeciesDefinition` (`Resource`) directamente dentro de `src/core/simulation/`: rechazado para evitar acoplamiento de `src/core/` a `Resource` exportados de editor.

## 6. Desacoplamiento del HUD Base (`IncursionHud.tscn`)

- **Decision**: Extraer los indicadores de incursión a una sub-escena modular `src/ui/incursion/IncursionHud.tscn` (`incursion_hud.gd`) instanciada dentro de `HudLayer` de `IncursionZone1.tscn`, conectada a `GameSession` mediante Signals tipadas (`incursion_biomass_changed`, `incursion_streak_changed`, `incursion_started`) y lecturas iniciales seguras.
- **Rationale**: Cumple el Principio II y VII (aislamiento por sub-escenas, uso exclusivo de `@onready` + `%UniqueName`, cero `get_node("../...")`). Mantiene `IncursionZone1.gd` enfocado en la presentación espacial del OVNI, haz, entidades, partículas y pool de audio.
- **Alternatives considered**:
  - Añadir etiquetas directamente en el árbol de `IncursionZone1.tscn`: rechazado por el requisito explícito de modularidad de `IncursionHud.tscn` y para facilitar futuras iteraciones del HUD sin conflictos de `.tscn`.
