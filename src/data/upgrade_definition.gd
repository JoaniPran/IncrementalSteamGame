class_name UpgradeDefinition
extends Resource

enum Branch {
	BIOLOGICAL = 0,
	ENGINEERING = 1,
	GENETIC = 2,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var branch: Branch = Branch.BIOLOGICAL
@export_range(1.0, 9.999999, 0.0001) var base_cost_mantissa: float = 1.0
@export var base_cost_exponent: int = 0
@export var cost_growth_factor: float = 1.15
@export var max_level: int = 0
