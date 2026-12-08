# Quickstart & Validation Guide: Ciclo de Vida de Partida, Magnitudes Escalables y Persistencia Segura

**Feature**: `001-session-save-persistence` | **Date**: `2026-12-07`
**Spec**: [spec.md](./spec.md) | **Data Model**: [data-model.md](./data-model.md)
**Contracts**: [game-session-facade.md](./contracts/game-session-facade.md) · [persistence-schema.md](./contracts/persistence-schema.md)

Esta guía describe cómo ejecutar las validaciones automatizadas en modo headless y los escenarios funcionales de extremo a extremo para verificar el cumplimiento de las Historias de Usuario `1.1.1`, `1.1.2` y `1.1.3`.

---

## 1. Prerrequisitos del Entorno

- **Godot Engine**: `4.4.1-stable` (binario oficial estándar, disponible en `PATH` como `godot`).
- **GDScript Toolkit (`gdtoolkit` 4.x)**: `gdlint` y `gdformat` instalados en el entorno de desarrollo / CI.
- **Addon GUT**: Integrado bajo `res://addons/gut/` (habilitado en el PR inicial de bootstrap).
- **Cliente Steam**: **No requerido** (el juego y la suite GUT degradan automáticamente a `MockPlatformBackend` conforme al Principio VI).

---

## 2. Verificación Automatizada (CI / Headless)

Ejecutar desde la raíz del repositorio en este orden:

### 2.1 Formato y Linter Estático de GDScript
```bash
gdformat --check src/ tests/
gdlint src/ tests/
```
- **Resultado esperado**: Código de salida `0`, cero archivos con desvío de formato y cero advertencias de estilo o acoplamiento.

### 2.2 Compilación Estricta Headless (Warnings de Tipado = Error)
```bash
godot --headless --quit
```
- **Resultado esperado**: Arranque y cierre limpio con código `0`, sin errores de `untyped_declaration`, `inferred_declaration`, `unsafe_property_access`, `unsafe_method_access`, `unsafe_cast`, `unsafe_call_argument`, `return_value_discarded` ni `unused_signal`.

### 2.3 Suite Completa de Pruebas Unitarias GUT y Gate de Cobertura 100% en `src/core/`
```bash
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit
godot --headless -s tests/tools/verify_core_coverage.gd
```
- **Resultado esperado**: `100%` de tests aprobados (`0` fallos, `0` huérfanos, `0` errores de script) y código de salida `0` en `verify_core_coverage.gd` confirmando `100%` de cobertura de clases y métodos públicos en `src/core/`, cubriendo:
  - Normalización, inmutabilidad, no-negatividad, saltos de exponente extremos (`> 17` órdenes) y formateo `< 10^6` vs `>= 10^6` (`1.25e6`) en `BigNumber`.
  - Costos exponenciales y retención selectiva de ramas (`BIOLOGICAL`/`ENGINEERING` → `0`, `GENETIC` → conservada) en `UpgradeCalculator` y `GameState`.
  - Independencia entre gasto de `Chatarra` hasta `0` y `Piso mínimo irreversible de Chatarra > 0` (`FR-003`).
  - Round-trip determinista de JSON canónico + `SHA-256`, detección de alteración de 1 byte, rotación `.tmp` → `.bak` → `save.json`, purga de `.bak` en reinicios, preservación de `save.corrupt`, recuperación automática desde `save.bak`, bloqueo seguro ante `schema_version` futura, migración desde fixtures en `tests/fixtures/`, retroceso de reloj UTC (`elapsed < 0` → `0`) y tolerancia a `settings.cfg` ausente/corrupto.

---

## 3. Escenarios de Validación Funcional End-to-End

Arrancar el juego en modo gráfico desde la raíz del repositorio:

```bash
godot --path .
```

### Escenario A — Primera Ejecución Limpia y Nueva Partida (`US 1.1.1`)
1. Asegurar que `user://saves/` y `user://settings.cfg` no existan en el directorio de datos de usuario de Godot.
2. Abrir el juego y verificar en el Menú Principal:
   - Preferencias por defecto activas (`Maestro = 100%`, `Música = 100%`, `Efectos/SFX = 100%`, `Modo Gore Satírico = Activado`).
   - Botón `"Continuar"` visible pero deshabilitado y `"Nueva Partida"` habilitado.
3. Pulsar `"Nueva Partida"` y verificar en menos de `2 segundos` (`SC-001`):
   - Transición a `Zona 1 (Micro / Jardín)` con encuadre `1x` (`1920x1080`, `keep`).
   - OVNI posicionado en el sector superior central del cielo con `Integridad = 100%`, rayo tractor apagado, `Antimateria = 20.0 s` y entidades iniciales en suelo (hormigas y guijarros/tuercas).
   - Creación en disco de `user://saves/save.json` válido con todos los saldos base en `0` y `scale_level = 1`.

### Escenario B — Cierre en Plena Incursión y Reanudación Segura (`US 1.1.3` + Clarificación Q3)
1. Con la incursión inicial activa en `Zona 1` (sin liquidar), cerrar la ventana de la aplicación.
2. Volver a abrir el juego:
   - `"Continuar"` aparece habilitado como acción principal con el resumen `Escala 1 · Zona 1: Micro / Jardín · Cromosomas: 0`.
3. Pulsar `"Continuar"`:
   - El jugador ingresa directamente a la **Nave Nodriza** con los saldos consolidados en `0` y el estado en vuelo no liquidado descartado limpiamente.

### Escenario C — Liquidación, Gasto con Piso de Chatarra y Autoguardado (`US 1.1.2`)
1. Disparar una finalización/liquidación de incursión acreditando `Biomasa = 1500`, `Chatarra = 80` y `Piso mínimo irreversible de Chatarra = 50`.
   - Verificar transición a Nave Nodriza, aparición del indicador `"Guardado"` durante `1.5 segundos` y rotación de `save.bak`.
2. Adquirir la mejora semilla de Ingeniería que consuma `80` de `Chatarra`:
   - Verificar `Chatarra = 0`, `Piso mínimo = 50`, mejora en `nivel 1` e indicador `"Guardado"` (`1.5 s`).
3. Cerrar y volver a abrir el juego → pulsar `"Continuar"`:
   - Verificar en Nave Nodriza que `Chatarra` sigue siendo exactamente `0` y `Piso mínimo = 50` (cero inflación de recursos al recargar, `SC-002`).

### Escenario D — Prestigio vs. Sobrescritura de Nueva Partida (`FR-006`, `FR-010`, `SC-007`)
1. Con mejoras adquiridas en las 3 ramas semilla y preferencias modificadas (`Música = 40%`, `Modo Gore Satírico = Desactivado`), confirmar `"Cosecha Total (Prestigio)"`:
   - Verificar que `Rama Biológica` y `Rama de Ingeniería` vuelven a `0`, el `Árbol Genético` conserva su nivel, se acreditan los `Cromosomas Mutantes` y desaparece `save.bak` del ciclo anterior.
2. Volver al Menú Principal, pulsar `"Nueva Partida"` → pulsar `"Cancelar"` en el modal (verificar que nada cambia) → volver a pulsar `"Nueva Partida"` → pulsar `"Confirmar"`:
   - Verificar que todos los saldos, piso, Cromosomas y las 3 ramas vuelven a `0`, `save.bak` queda purgado, y `Música = 40%` + `Modo Gore Satírico = Desactivado` se mantienen intactos en `user://settings.cfg`.

### Escenario E — Recuperación ante Corrupción y Bloqueo de Versión Futura (`FR-016`, `FR-017`)
1. Con `save.json` y `save.bak` válidos en `user://saves/`, alterar un único carácter dentro del `payload` de `save.json` y abrir el juego:
   - Verificar creación de `user://saves/save.corrupt`, restauración automática desde `save.bak`, aviso informativo no bloqueante en pantalla y `"Continuar"` habilitado (`SC-004`).
2. Sustituir `save.json` por el fixture íntegro de `schema_version = 99` y abrir el juego:
   - Verificar que `save.json` y `save.bak` permanecen intactos (sin moverse a `save.corrupt`), `"Continuar"` queda deshabilitado y se muestra aviso solicitando actualizar el juego.
