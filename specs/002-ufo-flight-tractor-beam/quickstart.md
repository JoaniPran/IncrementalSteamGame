# Quickstart & Validation Guide: Desplazamiento del OVNI y Rayo Tractor

**Feature**: `002-ufo-flight-tractor-beam` | **Date**: 2026-12-08 | **Spec**: [spec.md](./spec.md)

## 1. Requisitos previos

- Godot `4.4.1-stable` disponible en `PATH` (`godot --version`).
- `gdtoolkit` instalado (`gdlint`, `gdformat`).
- Rama activa: `002-ufo-flight-tractor-beam`.

## 2. Verificación Headless (CI / GUT + Cobertura 100% + Linter)

```bash
# 1. Suite completa de pruebas unitarias GUT (incluye vuelo del OVNI, rayo tractor y contratos de GameSession)
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit

# 2. Verificación obligatoria de cobertura 100% en src/core/
godot --headless -s tests/tools/verify_core_coverage.gd

# 3. Linter y formateo estricto de GDScript
gdlint src/ tests/
gdformat --check src/ tests/
```

**Criterio de aprobación**: `0` fallos en GUT, `100%` de archivos en `src/core/` cubiertos en `tests/unit/`, `0` errores/warnings de tipado estricto al compilar en headless, y `gdlint` + `gdformat --check` limpios.

## 3. Escenarios de Validación Manual en Escena (`IncursionZone1.tscn`)

1. **Vuelo por cursor y zona muerta**: Iniciar `"Nueva Partida"`, mover el cursor por el cielo 2D y verificar seguimiento suave dentro de la franja aérea; dejar el cursor quieto y comprobar que el OVNI se detiene sin *jitter*; llevar el cursor fuera de la ventana o sobre el suelo y confirmar acotamiento limpio sin tocar el terreno.
2. **Transición Mouse ↔ Teclado (`WASD` / Flechas)**: Presionar `WASD` o flechas; soltar y verificar desaceleración suave manteniendo la posición actual; mover el mouse `< 4 px` (sin efecto) y luego `> 5 px` (retoma seguimiento del cursor).
3. **Rayo tractor y contacto con el suelo**: Mantener clic izquierdo o barra espaciadora; verificar despliegue en `< 0.1 s`, haz anclado a la compuerta inferior, anillo de contacto en `y = 820` acorde al ancho efectivo y bucle SFX activo. Soltar ambas entradas y verificar retracción en `< 0.08 s` y silencio inmediato del SFX.
4. **Pausa y fin de ronda**: Activar Pausa mientras se vuela o se proyecta el rayo; verificar congelamiento instantáneo del OVNI y apagado del rayo; reanudar manteniendo clic/espacio y confirmar que exige una nueva pulsación para reactivarse.
