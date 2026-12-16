class_name CropDefinition
extends Resource

## One crop with an honest short-session growth demonstration.

@export var id: String = ""
@export var display_name: String = ""
@export var seed_item_id: String = ""
@export var harvest_item_id: String = ""
@export var grow_minutes: float = 30.0
@export var stages: int = 3
@export var harvest_yield: int = 2
@export var moisture_decay_per_minute: float = 0.7
@export var stage_names: PackedStringArray = PackedStringArray(["seeded", "sprouting", "leafing", "ready"])
