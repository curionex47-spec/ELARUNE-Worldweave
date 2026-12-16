class_name NpcScheduleDefinition
extends Resource

## A named resident's day. Each entry: {"from": minutes, "to": minutes,
## "place": "poi id", "pose": "idle|work|talk", "line": "..."}.
## Minutes are minutes-after-06:00 of the in-game day.

@export var id: String = ""
@export var display_name: String = ""
@export var role: String = ""
@export var palette_index: int = 0
@export var entries: Array = []
