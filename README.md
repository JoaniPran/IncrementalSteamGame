# IncrementalSteamGame

Juego incremental **BIO-HARVEST** con entorno **2.5D estilo *Castle Crashers* (*belt-scroller*)** (desplazamiento en profundidad `(ground_x, ground_z)` sobre el terreno, ordenamiento dinámico *Y-sorting*, sombra proyectada del OVNI como mira exacta del rayo tractor vertical y sprites dibujados a mano `PNG`/`Sprite2D` por escala) desarrollado en **Godot Engine 4.4** (GDScript con tipado estático estricto y arquitectura desacoplada con dominio puro en `src/core/`).

## Requisitos

- **Godot Engine `4.4.1-stable`** (disponible en `PATH` como `godot`).
- *(Opcional, para desarrollo)* **gdtoolkit** (`gdlint` y `gdformat`) para verificación de estilo y formato GDScript.

## Cómo ejecutar el proyecto

### Desde la terminal

```bash
# 1. (Primera vez o al cambiar de rama con nuevos class_name) Regenerar caché de clases y recursos
godot --headless --import --path .

# 2. Ejecutar el juego directamente
godot --path .

# Abrir el proyecto en el editor de Godot
godot -e --path .
```

> **Nota:** Si al cambiar de rama aparecen errores de parseo indicando que no se encuentra una clase global (`Could not find type "..." in the current scope`), ejecutá `godot --headless --import --path .` (o abrí el editor una vez) para actualizar `.godot/global_script_class_cache.cfg`.

### Desde el editor de Godot

1. Abrir **Godot 4.4.1**.
2. Seleccionar **Importar** y elegir el archivo `project.godot` en la raíz del repositorio.
3. Presionar **F5** (o el botón **Play**) para iniciar la escena principal (`res://scenes/main/Main.tscn`).

## Tests y validación (Headless)

Desde la raíz del repositorio:

```bash
# 1. Ejecutar la suite completa de tests unitarios (GUT)
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit

# 2. Verificar 100% de cobertura y pureza en src/core/
godot --headless -s tests/tools/verify_core_coverage.gd

# 3. Linter y formato GDScript
gdlint src/ tests/
gdformat --check src/ tests/
```

## Estructura del proyecto

- `scenes/` — Escena principal (`scenes/main/Main.tscn`).
- `src/core/` — Lógica de dominio pura (`RefCounted`, sin dependencias de `Node` ni `SceneTree`).
- `src/data/` — Recursos estáticos inmutables (`.tres` y definiciones `Resource`).
- `src/services/` — Autoloads y fachada de sesión/plataforma (`GameSession`, `PlatformService`).
- `src/ui/` — Escenas y controladores de interfaz (`MainMenu`, `Mothership`, `IncursionZone1`, `IncursionHud`).
- `tests/` — Suite unitaria GUT y herramientas de verificación de cobertura.
- `specs/` — Especificaciones, planes, contratos y listas de tareas por feature.
