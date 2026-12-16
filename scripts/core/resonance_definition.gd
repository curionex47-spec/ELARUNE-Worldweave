class_name ResonanceDefinition
extends Resource

## One of the seven Resonances. Only Echo is playable in Step 1; the rest are
## authored and explicitly locked so no fake functionality is presented.

@export var id: String = ""
@export var display_name: String = ""
@export var color: Color = Color.WHITE
@export var blurb: String = ""
@export var unlocked_in_step1: bool = false
