# Quickstart Validation Guide: Feature 007a — Progresión de Chatarra (M.I.) y Evolución de Escala

**Feature**: `007a-scrap-scale-progression`  
**Prerequisites**: Godot `4.4.1-stable`, GUT instalado en `addons/gut/`, `gdlint` y `gdformat`.

## 1. Suite Completa de Tests Headless (GUT)

Ejecutar la suite unitaria y de integración sin interfaz gráfica:

```bash
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit,res://tests/integration -ginclude_subdirs -gexit
```

**Resultado esperado**: 100% de tests en verde (incluyendo los nuevos tests de `InorganicSpawnController`, `ScaleProgressionConfig`, `ScaleEvolutionTransition`, `AbductionLoopController`, `AbductionPolyphonyTracker`, `IncursionSession`, `GameState` y `test_scrap_scale_progression_cycle.gd`).

## 2. Verificación de Cobertura 100% en `src/core/`

```bash
godot --headless -s res://tests/tools/verify_core_coverage.gd
```

**Resultado esperado**: Código de salida `0`; cada archivo `.gd` bajo `src/core/` cuenta con su archivo espejo en `tests/unit/`.

## 3. Linter y Formato Canónico

```bash
gdlint src/ tests/
gdformat --check src/ tests/
```

**Resultado esperado**: 0 errores y 0 advertencias.

## 4. Escenarios de Validación End-to-End (Checklist Funcional)

1. **Generación balanceada (US 3.2.1)**: Iniciar incursión en Zona 1 → verificar proporción inorgánica `15%–25%`, tope simultáneo respetado, objetos estáticos con masa `1.8x–2.5x`, reposición sin overlap tras captura y congelamiento de temporizador en Pausa.
2. **Elevación pesada y sobrecarga mixta (US 3.2.2)**: Enfocar rayo sobre objeto con `relación_peso == 1.0` (despega con balanceo lento y tensión magnética `<= 3` voces tras `10 px`) y `1.0001` (permanece anclado vibrando con chispas magnéticas mientras entidades livianas siguen subiendo). Soltar a mitad de ascenso → cae con impacto seco y `0 M.I.`.
3. **Procesamiento en compuerta y Racha Pura (US 3.2.3)**: Capturar objeto metálico con Racha Pura activa → acredita `base × bonificadores`, muestra popup formateado, actualiza HUD, reinicia Racha Pura a `1.0x` sin regenerar Antimateria, emite chispas naranja/amarillo (con Modo Gore ON y OFF) y sacudida escalada por masa.
4. **Evolución de Escala y piso irreversible (US 3.2.4)**: Acumular `>= 400 M.I.` efectivos (y probar salto múltiple `1 → 3` con `>= 4.000 M.I.`) → transición automática de `0.6 s` congelable en Pausa, zoom-out 2.5D, reclasificación inmediata de amenazas inferiores, guardado atómico inmediato. Gastar Chatarra en Nave Nodriza por debajo de `400 M.I.` o ejecutar Aborto de emergencia → la Escala y el piso mínimo irreversible permanecen intactos.
