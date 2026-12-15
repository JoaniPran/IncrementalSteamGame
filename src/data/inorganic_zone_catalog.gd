class_name InorganicZoneCatalog
extends Resource

@export var zone_id: StringName = &"zone_1_micro_garden"
@export_range(1, 4, 1) var scale_tier: int = 1
@export_range(0.0, 1.0, 0.01) var min_inorganic_ratio: float = 0.15
@export_range(0.0, 1.0, 0.01) var max_inorganic_ratio: float = 0.25
@export_range(1, 100, 1) var max_simultaneous_inorganics: int = 4
@export_range(0.1, 120.0, 0.1) var respawn_interval_seconds: float = 5.0
@export var entries: Array[EntitySpeciesDefinition] = []
