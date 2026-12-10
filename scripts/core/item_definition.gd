class_name ItemDefinition
extends Resource

## A single authored item. Built at boot by GameData from data/items.json.

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var category: String = "material"
@export var max_stack: int = 99
@export var icon_shape: String = "disc"
@export var icon_color: Color = Color(0.86, 0.72, 0.46)
@export var value: int = 1
