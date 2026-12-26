# Quickstart & Validation Guide: Cámara Dinámica 2.5D y Reescalado (008)

**Feature**: `008-dynamic-camera-ufo-scaling`  
**Branch**: `008-dynamic-camera-ufo-scaling`

---

## 1. Prerrequisitos

- Godot `4.4.1-stable` accesible en `PATH` (o binario local equivalente).
- `gdlint` y `gdformat` (paquete `gdtoolkit`) instalados para verificación estática.
- Suite GUT instalada en `addons/gut/`.

---

## 2. Comandos de Validación Automatizada (Headless)

Ejecutar desde la raíz del repositorio:

```bash
# 1. Validación de estilo y formato GDScript 4.4+
gdlint src/ tests/
gdformat --check src/ tests/

# 2. Suite unitaria pura de simulación, economía y persistencia (100% headless)
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit

# 3. Suite de integración de ciclo de progresión de escala, pausa y prestigio
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/integration -gexit

# 4. Verificación de cobertura del núcleo puro (src/core/)
godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://tests/unit/setup/test_verify_core_coverage.gd -gexit
```

**Resultado esperado**: Código de salida `0` en todos los comandos, cero errores o warnings de tipado estricto en Godot, y `100%` de tests pasando sin casos omitidos.

---

## 3. Escenarios de Validación Manual / Smoke Test en Escena

1. **Transición continua `Escala 1 → 2` (`1.0 s`) y anclaje inferior**:
   - Iniciar incursión en Zona 1 (Jardín) y recolectar Chatarra hasta alcanzar `400 M.I.` efectivos.
   - Verificar que la cámara se aleja suavemente durante `1.0 s` manteniendo el suelo en la parte inferior de la pantalla, el casco del OVNI y el rayo tractor crecen sincronizados, el rayo toca `ground_y` sin brechas ni penetración, suena el SFX ascendente y brilla el destello energético.
   - Verificar que no aparecen entidades de Zona 2 en esa misma ronda y que las amenazas de Zona 1 pasan a ser abducibles pasivamente.
2. **Reanclaje mid-transition (salto rápido de umbrales)**:
   - Inyectar o capturar Chatarra suficiente para cruzar `Escala 2` y luego `Escala 3` antes de completar `1.0 s`.
   - Verificar que la transición reancla suavemente desde el tamaño/zoom actual sin saltos visuales y reinicia limpiamente el destello y el SFX sin superponer dos voces.
3. **Navegación y Pausa durante la transición**:
   - Maniobrar con ratón y teclado durante el `1.0 s` de expansión verificando sincronización cursor-OVNI y límites aéreos válidos.
   - Activar Pausa a mitad de transición (`~0.5 s`): verificar congelamiento exacto de zoom, casco, rayo, destello y SFX, y reanudación limpia al despausar.
4. **Rejugabilidad, Persistencia, Tope `Escala 4` y Reinicio**:
   - Consolidar ronda (o sufrir Aborto de emergencia) y volver a Zona 1 en `Escala 2+`: verificar inicio directo en la escala persistida sin repetir la animación de transición y con presas de Zona 1 luciendo diminutas.
   - Alcanzar `Escala 4`: verificar tope limpio sin desbordar el escenario 2.5D.
   - Confirmar Nueva Partida o Cosecha Total: verificar restauración instantánea a `Escala 1` (`1x`).

---

## 4. Referencias de Diseño

- Modelo de datos e invariantes: [`data-model.md`](data-model.md)
- Contratos de dominio puro: [`contracts/core_simulation_contracts.md`](contracts/core_simulation_contracts.md)
- Contratos de fachada, persistencia y UI: [`contracts/facade_and_presentation_contracts.md`](contracts/facade_and_presentation_contracts.md)
