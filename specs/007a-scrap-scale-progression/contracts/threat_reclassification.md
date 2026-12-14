# Contract: Reclasificación Inmediata de Amenazas al Evolucionar de Escala

**Owner**: `src/core/simulation/incursion_session.gd` + `src/core/simulation/abduction_loop_controller.gd`  
**Scope**: Contrato observable de integración (sin implementar IA ni combate enemigo en 007a).

## Regla de Reclasificación
Cuando el OVNI cruza un umbral hacia una escala superior `new_scale` (incluyendo saltos múltiples `from_scale -> to_scale`):
1. El sistema recorre todas las entidades activas en la incursión marcadas como amenaza de escala inferior (`is_threat == true` y `config.scale_tier < new_scale`).
2. Cada entidad coincidente se reclasifica de inmediato en el mismo ciclo de simulación:
   - `is_threat = false`
   - Habilitada como presa abducible bajo las reglas estándar del rayo tractor.
3. Sus `entity_id` se reportan en el evento de evolución (`reclassified_threat_ids: Array[StringName]`) para que la capa de presentación actualice su estado visual cuando existan escenas con amenazas.

## Verificación en 007a
Los tests unitarios de `IncursionSession` / `AbductionLoopController` inyectan entidades mock con `is_threat = true` y `scale_tier = 1` (y `scale_tier = 2` para saltos múltiples `1 -> 3`) y verifican que al cruzar el umbral quedan inmediatamente reclasificadas como abducibles (`is_threat == false`).
