# Contract: Esquema de Persistencia Canónica (`save.json`) y Preferencias (`settings.cfg`)

**Feature**: `001-session-save-persistence` | **Date**: `2026-12-07`
**Applies to**: `res://src/core/persistence/`, `user://saves/`, `user://settings.cfg`

Este contrato define la representación exacta en disco para garantizar compatibilidad con **Steam Auto-Cloud**, determinismo de `SHA-256` entre sesiones/plataformas y migraciones puras verificables por *fixtures* en GUT (**Principio V**).

---

## 1. Aislamiento de Directorios en `user://`

| Ruta | Sincronizado por Steam Auto-Cloud | Contenido Permitido |
| ---- | --------------------------------- | ------------------- |
| `user://saves/save.json` | **Sí** | Guardado principal activo del jugador (JSON canónico UTF-8). Prohibido incluir rutas locales del SO, resolución de pantalla o IDs de hardware. |
| `user://saves/save.bak` | **Sí** (mismo ciclo) | Último guardado válido previo del ciclo activo. Purgado explícitamente en `Nueva Partida` y `Cosecha Total (Prestigio)`. |
| `user://saves/save.tmp` | Transitorio (eliminado al renombrar o al arrancar) | Destino de escritura temporal previa al reemplazo atómico. |
| `user://saves/save.corrupt` | Diagnóstico acotado (máximo 1 archivo) | Copia forense preservada cuando `save.json` falla validación de estructura o `checksum_sha256` (`FR-016`). |
| `user://settings.cfg` | **No** (excluido de Steam Cloud) | Preferencias locales del dispositivo (`Maestro`, `Música`, `Efectos/SFX`, `Modo Gore Satírico`). |

---

## 2. Formato JSON Canónico de `user://saves/save.json` (`schema_version = 2`, `CURRENT_SCHEMA_VERSION = 2`)

> **Historial de esquema**: `v1` (legacy) puede carecer de `last_saved_utc`, `irreversible_scrap_floor` y/o `upgrade_levels`. `SaveMigrator.migrate_v1_to_v2()` completa esos campos con sus valores por defecto (`0`, `BigNumber.ZERO()`, `{}`). Invariante de migración: `1 <= schema_version < CURRENT_SCHEMA_VERSION`. Fixture de referencia: `tests/fixtures/save_v1_legacy_missing_fields.json`.

### 2.1 Estructura del Sobre (`SaveEnvelope`)

```json
{
  "checksum_sha256": "<64-char-lowercase-hex-sha256-of-canonical-payload-utf8>",
  "payload": {
    "active_zone": "zone_1_micro_garden",
    "biomass": {"e": 0, "m": "0"},
    "irreversible_scrap_floor": {"e": 1, "m": "5"},
    "last_saved_utc": 1796683200,
    "mutant_chromosomes": {"e": 0, "m": "0"},
    "scale_level": 1,
    "scrap": {"e": 0, "m": "0"},
    "upgrade_levels": {
      "bio_seed_01": 0,
      "eng_seed_01": 1,
      "gen_seed_01": 0
    }
  },
  "schema_version": 2
}
```

### 2.2 Reglas de Canonicidad Determinista

1. **Codificación**: UTF-8 sin BOM.
2. **Orden de claves**: Todas las claves de objetos JSON (tanto en el sobre exterior como dentro de `payload`, `BigNumber` y `upgrade_levels`) DEBEN serializarse en **orden lexicográfico ASCII ascendente**.
3. **Cálculo de `checksum_sha256`**:
   - Se serializa únicamente el objeto `payload` en formato JSON canónico compacto (sin espacios ni saltos de línea superfluos: `{"active_zone":"zone_1_micro_garden","biomass":{"e":0,"m":"0"},...}`).
   - Se calcula el digest `SHA-256` sobre sus bytes UTF-8 exactos y se codifica en hexadecimal minúscula (`64` caracteres).
   - Al cargar, `SaveEnvelope` vuelve a serializar el `payload` recibido con la misma función canónica compacta y compara su `SHA-256` en tiempo constante/exacto contra `checksum_sha256` **antes** de construir `GameState`. Cualquier modificación de un solo byte invalida el sello.
4. **Representación de `BigNumber` en `payload`**:
   - Objeto `{"e": <int64>, "m": "<canonical-decimal-mantissa>"}` donde `"m"` se almacena como cadena decimal exacta sin ceros finales innecesarios (`"0"` para cero, o hasta 15 dígitos significativos normalizados en `[1, 10)` como `"1.25"`), eliminando diferencias de redondeo de parseo JSON de coma flotante entre implementaciones C/GDScript.

---

## 3. Protocolo Transaccional de Escritura y Carga

### 3.1 Escritura Ordinaria de Ciclo (`write_cycle_update`)
1. Asegurar existencia del directorio `base_dir` (`user://saves/`).
2. Serializar sobre canónico y escribir bytes completos en `save.tmp`.
3. Ejecutar `flush()` y `close()` verificando `FileAccess.get_error() == OK` y lectura de verificación del tamaño escrito. Si ocurre error de E/S, abortar sin tocar `save.json` ni `save.bak` y retornar fallo controlado (`FR-012`).
4. Si existe `save.json` y supera validación rápida de integridad, copiar/rotar `save.json` → `save.bak`.
5. Renombrar `save.tmp` → `save.json` reemplazando el destino activo.

### 3.2 Escritura de Reinicio Intencional (`write_reset` — Nueva Partida / Prestigio)
1. Pasos `1`–`3` idénticos sobre `save.tmp`.
2. Si existe `save.bak`, eliminarlo (`DirAccess.remove_absolute`) para cumplir `FR-010`.
3. Renombrar `save.tmp` → `save.json`.

### 3.3 Secuencia de Validación y Recuperación al Arranque (`initialize_on_boot`)
1. Si existe `save.tmp` huérfano, eliminarlo (`FR-014`).
2. Si no existe `save.json`:
   - Si existe `save.bak` íntegro (corte justo entre rotación y renombre final): restaurar `save.bak` → `save.json` y retornar `RECOVERED_FROM_BACKUP`.
   - Si `save.bak` existe pero está corrupto: preservar copia en `save.corrupt` y retornar `CORRUPT_UNRECOVERABLE`.
   - Si no existe `save.bak`: retornar `NO_SAVE`.
3. Si existe `save.json`:
   - Validar sintaxis JSON, tipos de sobre y coincidencia exacta de `checksum_sha256`.
   - Si falla integridad o estructura: copiar `save.json` → `save.corrupt` (`FR-016`), intentar validar `save.bak`; si `save.bak` es íntegro (y `schema_version <= CURRENT_SCHEMA_VERSION`), restaurar `save.bak` → `save.json`, migrar si aplica y retornar `RECOVERED_FROM_BACKUP`; de lo contrario retornar `CORRUPT_UNRECOVERABLE`.
   - Si `save.json` es íntegro y `schema_version > CURRENT_SCHEMA_VERSION`: **no** copiar a `save.corrupt` ni tocar `save.bak`; retornar `NEWER_VERSION_BLOCKED` (`FR-017`).
   - Si `save.json` es íntegro y `1 <= schema_version < CURRENT_SCHEMA_VERSION`: ejecutar cadena pura `SaveMigrator.migrate_to_current(payload, schema_version)` + `GameState.sanitize_invariants()` y retornar `LOADED_PRIMARY`.
   - Si `save.json` es íntegro y `schema_version == CURRENT_SCHEMA_VERSION`: deserializar `GameState` + `sanitize_invariants()` y retornar `LOADED_PRIMARY`.

---

## 4. Contrato de `user://settings.cfg` (`ConfigFile`)

```ini
[audio]
master_volume=100
music_volume=100
sfx_volume=100

[gameplay]
satirical_gore_enabled=true
```

- **Tolerancia a fallos (`FR-013`)**:
  - Archivo inexistente → retorna defaults en memoria (`100, 100, 100, true`) sin error.
  - Archivo corrupto (error de parseo `ConfigFile.load() != OK`) → ignora contenido dañado y retorna defaults en memoria de forma silenciosa sin bloquear el inicio ni afectar `user://saves/`.
  - Clave individual faltante o de tipo inválido → usa default de esa clave; entero fuera de `[0, 100]` → `clampi(valor, 0, 100)`.
