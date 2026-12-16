class_name QuestDefinition
extends Resource

@export var id: String = ""
@export var title: String = ""
@export var summary: String = ""
@export var steps: PackedStringArray = PackedStringArray()
@export var reward_xp: int = 0
@export var reward_items: Dictionary = {}
