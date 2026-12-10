class_name GameIds
extends RefCounted

## Stable identifiers. These strings are written into save files, so they must
## never change silently once a schema ships.

# Items
const ITEM_WOOD := "wood"
const ITEM_STONE := "stone"
const ITEM_HERB := "herb"
const ITEM_FIBRE := "reed_fibre"
const ITEM_RESIN := "sap_resin"
const ITEM_SUNROOT_SEED := "sunroot_seed"
const ITEM_SUNROOT := "sunroot"
const ITEM_TORCH := "traveler_torch"
const ITEM_PLANKS := "bridge_planks"

# Quests
const QUEST_BELL := "q_bell_beneath_the_river"
const QUEST_INTRO := "q_first_light"

# World flags
const FLAG_INTRO_SEEN := "intro_seen"
const FLAG_COMPASS_FOUND := "compass_found"
const FLAG_BRIDGE_REPAIRED := "bridge_repaired"
const FLAG_SHRINE_SOLVED := "shrine_solved"
const FLAG_GUARDIAN_CALMED := "guardian_calmed"
const FLAG_MET_MIRA := "met_mira"
const FLAG_FIRST_HARVEST := "first_harvest"
const FLAG_LODGE_SWEPT := "lodge_swept"

# Regions / scene identity
const REGION_HEARTHVALE := "hearthvale"

# Save schema
const SAVE_SCHEMA_VERSION := 1
const SAVE_SLOT_COUNT := 3

# Presentation options — cosmetic only, identical rules in both.
const PRESENTATION_MALE := "male"
const PRESENTATION_FEMALE := "female"

# Resonances
const RESONANCE_ECHO := "echo"
