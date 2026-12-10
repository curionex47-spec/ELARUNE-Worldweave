class_name WorldProp
extends StaticBody3D

## One configurable interactable. Rather than a class per object, every gatherable,
## door, lantern and workbench is the same script configured by `kind`, which keeps
## the interaction contract in exactly one place.

signal ui_requested(panel: String, payload: Dictionary)

const KINDS := [
	"wood", "stone", "herb", "resin", "plot", "bench", "bridge", "lantern",
	"bed", "bell", "sign", "well", "home_door", "shrine_bowl", "torch_stand",
	"hearth", "relic", "table",
]

var kind: String = "wood"
var prop_id: String = ""
var verb_text: String = "Use"

var plot_index: int = 0
var poi_id: String = ""
var shrine_index: int = 0
var charges: int = 3
var respawn_minutes: float = 180.0
var respawn_at: float = -1.0

var world: Node = null
var visuals: Node3D
var _prompt_anchor: Node3D
var _lit: bool = false
var _bridge_visual: Node3D = null
var _glow_mesh: Node3D = null


func configure(new_kind: String, id: String, extra: Dictionary = {}) -> void:
	kind = new_kind
	prop_id = id
	plot_index = int(extra.get("plot_index", 0))
	poi_id = String(extra.get("poi_id", ""))
	shrine_index = int(extra.get("shrine_index", 0))
	charges = int(extra.get("charges", 3))
	respawn_minutes = float(extra.get("respawn_minutes", 180.0))
	if extra.has("prop_id"):
		prop_id = String(extra["prop_id"])
	collision_layer = 1
	collision_mask = 0


func _ready() -> void:
	_build()
	set_process(kind in ["lantern", "bridge", "plot", "well", "hearth", "relic"])


# ------------------------------------------------------------------- building ---

func _build() -> void:
	var c := WorldMaterials.palette()
	visuals = Node3D.new()
	visuals.name = "Visuals"
	add_child(visuals)
	var b := GeoBatch.new()

	match kind:
		"wood":
			b.box_at(Vector3(0, 0.55, 0), Vector3(0.34, 1.1, 0.34), 0.0, c["bark"], "wood")
			for i in 3:
				var a := TAU * float(i) / 3.0
				b.box_at(Vector3(cos(a) * 0.26, 1.28, sin(a) * 0.26), Vector3(0.9, 0.16, 0.18), a,
					c["timber_warm"], "wood")
			b.collider_box(Vector3(0, 0.55, 0), Vector3(0.5, 1.1, 0.5))
			verb_text = "Gather wood"
		"stone":
			b.box_at(Vector3(0, 0.24, 0), Vector3(0.72, 0.48, 0.62), 0.4, c["rock"], "stone")
			b.box_at(Vector3(0.18, 0.14, -0.1), Vector3(0.4, 0.3, 0.4), 0.9, c["rock_dark"], "stone")
			b.collider_box(Vector3(0, 0.24, 0), Vector3(0.8, 0.5, 0.7))
			verb_text = "Gather stone"
		"herb":
			for i in 5:
				var a2 := TAU * float(i) / 5.0
				b.box_at(Vector3(cos(a2) * 0.12, 0.18, sin(a2) * 0.12), Vector3(0.2, 0.36, 0.16), a2,
					c["leaf_b"], "foliage")
			verb_text = "Gather fern"
		"resin":
			b.box_at(Vector3(0, 0.6, 0), Vector3(0.36, 1.2, 0.36), 0.0, c["bark"], "wood")
			b.box_at(Vector3(0.16, 0.9, 0.1), Vector3(0.16, 0.16, 0.16), 0.0, c["cloth_gold"], "glow_warm")
			b.collider_box(Vector3(0, 0.6, 0), Vector3(0.45, 1.2, 0.45))
			verb_text = "Tap resin"
		"plot":
			verb_text = "Plant"
		"bench":
			b.box_at(Vector3(0, 0.85, 0), Vector3(2.2, 0.18, 1.0), 0.0, c["timber_light"], "wood")
			for sx in [-1.0, 1.0]:
				b.box_at(Vector3(sx * 0.9, 0.45, 0), Vector3(0.2, 0.9, 0.8), 0.0, c["timber_dark"], "wood")
			b.box_at(Vector3(-0.5, 1.0, -0.28), Vector3(0.5, 0.16, 0.34), 0.4, c["iron"], "stone")
			b.box_at(Vector3(0.4, 1.0, 0.1), Vector3(0.4, 0.12, 0.3), 1.1, c["timber_warm"], "wood")
			b.collider_box(Vector3(0, 0.6, 0), Vector3(2.3, 1.2, 1.1))
			verb_text = "Use workbench"
		"bridge":
			_build_broken_bridge(b)
			verb_text = "Repair bridge"
		"lantern":
			b.box_at(Vector3(0, 0.0, 0), Vector3(0.6, 0.2, 0.6), 0.0, c["iron"], "stone")
			b.box_at(Vector3(0, 0.62, 0), Vector3(0.44, 0.8, 0.44), 0.0, c["iron"], "stone")
			_glow_mesh = MeshInstance3D.new()
			var qm := BoxMesh.new()
			qm.size = Vector3(0.3, 0.42, 0.3)
			_glow_mesh.mesh = qm
			var mat := WorldMaterials.flat(Color(1.0, 0.78, 0.42))
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.72, 0.36)
			mat.emission_energy_multiplier = 0.0
			_glow_mesh.material_override = mat
			_glow_mesh.position = Vector3(0, 1.28, 0)
			visuals.add_child(_glow_mesh)
			verb_text = "Light lantern"
		"bed":
			b.box_at(Vector3(0, 0.28, 0), Vector3(2.0, 0.56, 1.4), 0.0, c["timber_light"], "wood")
			b.box_at(Vector3(0, 0.56, 0), Vector3(1.86, 0.24, 1.26), 0.0, c["cloth_cream"], "soft")
			b.box_at(Vector3(0, 0.68, -0.4), Vector3(0.9, 0.3, 0.4), 0.0, c["cloth_blue"], "soft")
			b.collider_box(Vector3(0, 0.4, 0), Vector3(2.1, 0.8, 1.5))
			verb_text = "Rest until morning"
		"bell":
			b.box_at(Vector3(0, 1.2, 0), Vector3(0.26, 2.4, 0.26), 0.0, c["timber_dark"], "wood")
			b.box_at(Vector3(0, 2.5, 0), Vector3(1.2, 0.2, 0.3), 0.0, c["timber_dark"], "wood")
			b.cylinder(Transform3D(Basis(), Vector3(0.42, 2.2, 0)), 0.26, 0.4, 8, c["brass"], "stone")
			b.collider_box(Vector3(0, 1.2, 0), Vector3(0.4, 2.4, 0.4))
			verb_text = "Ring the bell"
		"sign":
			b.box_at(Vector3(0, 1.2, 0), Vector3(0.18, 2.4, 0.18), 0.0, c["timber_dark"], "wood")
			b.box_at(Vector3(0, 2.0, 0.06), Vector3(1.4, 0.8, 0.12), 0.0, c["timber_warm"], "wood")
			b.box_at(Vector3(0, 2.0, 0.14), Vector3(1.16, 0.58, 0.04), 0.0, c["cloth_cream"], "matte")
			b.collider_box(Vector3(0, 1.2, 0), Vector3(0.3, 2.4, 0.3))
			verb_text = "Read sign"
		"well":
			b.cylinder(Transform3D(Basis(), Vector3(0, 0.45, 0)), 1.3, 0.9, 10, c["stone_wall"], "stone")
			b.cylinder(Transform3D(Basis(), Vector3(0, 0.92, 0)), 1.08, 0.1, 10, Color(0.22, 0.30, 0.34), "gloss")
			for sx2 in [-1.0, 1.0]:
				b.box_at(Vector3(sx2 * 1.0, 1.7, 0), Vector3(0.22, 1.8, 0.22), 0.0, c["timber_dark"], "wood")
			b.prism(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 2.55, 0)), 2.4, 0.85, 2.4, c["thatch"], "matte")
			b.collider_box(Vector3(0, 0.6, 0), Vector3(2.6, 1.2, 2.6))
			verb_text = "Draw water"
		"home_door":
			b.box_at(Vector3(0, 1.05, 0), Vector3(1.3, 2.2, 0.16), 0.0, c["timber_dark"], "wood")
			b.box_at(Vector3(0, 1.05, 0.08), Vector3(1.0, 1.9, 0.06), 0.0, c["timber_warm"], "wood")
			b.box_at(Vector3(0.36, 1.0, 0.12), Vector3(0.1, 0.1, 0.06), 0.0, c["brass"], "stone")
			verb_text = "Enter the lodge"
		"shrine_bowl":
			b.box_at(Vector3(0, 0.9, 0), Vector3(0.9, 1.8, 0.6), 0.0, c["shrine_stone"], "stone")
			b.box_at(Vector3(0, 1.85, 0), Vector3(1.1, 0.2, 0.8), 0.0, c["brass"], "stone")
			verb_text = "Listen"
		"torch_stand":
			b.box_at(Vector3(0, 0.5, 0), Vector3(0.18, 1.0, 0.18), 0.0, c["iron"], "stone")
			verb_text = "Place torch"
		"hearth":
			b.box_at(Vector3(0, 0.75, 0), Vector3(2.2, 1.5, 1.0), 0.0, c["stone_wall"], "stone")
			b.box_at(Vector3(0, 1.6, 0), Vector3(2.6, 0.24, 1.2), 0.0, c["stone_shade"], "stone")
			b.box_at(Vector3(0, 0.55, 0.5), Vector3(1.2, 0.9, 0.16), 0.0, Color(0.16, 0.13, 0.12), "matte")
			_glow_mesh = MeshInstance3D.new()
			var fm := BoxMesh.new()
			fm.size = Vector3(0.9, 0.5, 0.3)
			_glow_mesh.mesh = fm
			var fmat := WorldMaterials.flat(Color(1.0, 0.66, 0.30))
			fmat.emission_enabled = true
			fmat.emission = Color(1.0, 0.62, 0.28)
			fmat.emission_energy_multiplier = 0.0
			_glow_mesh.material_override = fmat
			_glow_mesh.position = Vector3(0, 0.42, 0.44)
			visuals.add_child(_glow_mesh)
			for i in 3:
				b.box_at(Vector3(-0.3 + 0.3 * float(i), 1.9 + 0.1 * float(i), 0.1),
					Vector3(0.5, 0.2, 0.5), float(i), c["iron"], "stone")
			b.collider_box(Vector3(0, 0.75, 0), Vector3(2.2, 1.5, 1.1))
			verb_text = "Light the hearth"
		"table":
			b.box_at(Vector3(0, 0.72, 0), Vector3(1.7, 0.14, 0.9), 0.0, c["timber_light"], "wood")
			for sx3 in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					b.box_at(Vector3(sx3 * 0.72, 0.36, sz * 0.34), Vector3(0.14, 0.72, 0.14), 0.0,
						c["timber_dark"], "wood")
			b.box_at(Vector3(0.4, 0.82, 0.1), Vector3(0.3, 0.1, 0.4), 0.3, c["cloth_cream"], "matte")
			b.collider_box(Vector3(0, 0.6, 0), Vector3(1.8, 1.2, 1.0))
			verb_text = "Look"
		"relic":
			b.box_at(Vector3(0, 0.06, 0), Vector3(0.32, 0.12, 0.32), 0.0, c["brass"], "stone")
			_glow_mesh = MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(0.16, 0.16, 0.06)
			_glow_mesh.mesh = cm
			var cmat := WorldMaterials.flat(Color(0.80, 0.68, 0.98))
			cmat.emission_enabled = true
			cmat.emission = Color(0.72, 0.55, 0.98)
			cmat.emission_energy_multiplier = 1.4
			_glow_mesh.material_override = cmat
			_glow_mesh.position = Vector3(0, 0.28, 0)
			visuals.add_child(_glow_mesh)
			verb_text = "Take the Resonance Compass"
		_:
			b.box_at(Vector3(0, 0.3, 0), Vector3(0.5, 0.6, 0.5), 0.0, c["plaster"], "matte")
			verb_text = "Use"

	b.commit_visual(visuals)
	b.commit_shapes(self)

	_prompt_anchor = Node3D.new()
	_prompt_anchor.name = "Prompt"
	_prompt_anchor.position = Vector3(0, 1.9, 0)
	add_child(_prompt_anchor)

	if kind in ["wood", "stone", "herb", "resin"]:
		if charges <= 0:
			visuals.visible = false


func _build_broken_bridge(b: GeoBatch) -> void:
	var c := WorldMaterials.palette()
	# Two surviving planks, splintered and tilted — the gap is the point.
	b.box_at(Vector3(0, 0.34, 1.9), Vector3(2.6, 0.16, 0.5), 0.12, c["timber_light"], "wood")
	b.box_at(Vector3(0.2, 0.30, 2.5), Vector3(2.2, 0.14, 0.4), -0.22, c["timber_warm"], "wood")
	b.box_at(Vector3(-1.2, 0.65, 0.4), Vector3(0.16, 1.2, 0.16), 0.0, c["timber_dark"], "wood")
	b.box_at(Vector3(1.2, 0.65, 0.4), Vector3(0.16, 1.2, 0.16), 0.0, c["timber_dark"], "wood")
	_bridge_visual = null


# ------------------------------------------------------------------ lifecycle ---

func _process(delta: float) -> void:
	if kind in ["wood", "stone", "herb", "resin"] and respawn_at > 0.0:
		if GameState.abs_minutes() >= respawn_at:
			respawn_at = -1.0
			charges = 3
			visuals.visible = true

	if kind == "lantern" and _glow_mesh != null:
		var mat := _glow_mesh.material_override as StandardMaterial3D
		if mat != null:
			var target := 2.1 if _lit else 0.0
			mat.emission_energy_multiplier = lerpf(mat.emission_energy_multiplier,
				target + sin(GameState.abs_minutes() * 0.4) * 0.15, clampf(delta * 2.0, 0.0, 1.0))


func verb() -> String:
	match kind:
		"plot":
			return _plot_verb()
		"bridge":
			return "Repair bridge" if not GameState.get_flag(GameIds.FLAG_BRIDGE_REPAIRED) else "Crossing"
		"lantern":
			return "Already lit" if _lit else "Light lantern"
		"hearth":
			return "Fire is lit" if _lit else "Light the hearth"
		"relic":
			return "Take the Resonance Compass"
		"home_door":
			return "Step outside" if prop_id == "inside" else "Enter the lodge"
		"bell":
			return "Ring the bell"
		_:
			return verb_text


func _plot_verb() -> String:
	var stage := GameState.plot_stage(plot_index)
	match stage:
		"empty":
			return "Plant sunroot" if GameState.count_item(GameIds.ITEM_SUNROOT_SEED) > 0 else "Needs seed"
		"ready":
			return "Harvest sunroot"
		_:
			return "Water plot"


func is_available() -> bool:
	if kind in ["wood", "stone", "herb", "resin"]:
		return charges > 0
	if kind == "relic":
		return visual_visible()
	return true


# ------------------------------------------------------------------- interact ---

func interact(player: Node) -> void:
	match kind:
		"wood":
			_gather(GameIds.ITEM_WOOD, "Gather wood", 1)
		"stone":
			_gather(GameIds.ITEM_STONE, "Gather stone", 1)
		"herb":
			_gather(GameIds.ITEM_HERB, "Gather fern", 1)
		"resin":
			_gather(GameIds.ITEM_RESIN, "Tap resin", 1)
		"plot":
			_use_plot()
		"bench":
			AudioService.play_ui("click")
			ui_requested.emit("crafting", {})
		"bridge":
			_repair_bridge()
		"lantern":
			_light_lantern()
		"bed":
			_rest()
			ui_requested.emit("rest", {})
		"bell":
			_ring_bell()
		"sign":
			_read_sign()
		"well":
			_draw_water()
		"home_door":
			ui_requested.emit("door", {"id": prop_id})
		"shrine_bowl":
			_listen()
		"torch_stand":
			_place_torch()
		"hearth":
			_light_hearth()
		"relic":
			_take_relic()
		"table":
			AudioService.play_ui("paper")
			GameState.request_toast("A field journal, a cold cup, and a map of six valleys.", "info")
		_:
			AudioService.play_ui("deny")


func _gather(item_id: String, label: String, amount: int) -> void:
	if charges <= 0:
		return
	charges -= 1
	GameState.add_item(item_id, amount)
	GameState.add_journal("Gathered %s near %s." % [GameData.item_name(item_id), _where()])
	AudioService.play_sfx("pickup")
	GameState.request_toast("+%d %s" % [amount, GameData.item_name(item_id)], "info")
	if charges <= 0:
		visuals.visible = false
		respawn_at = GameState.abs_minutes() + respawn_minutes
	_advance_gather_quest(item_id)


func _advance_gather_quest(item_id: String) -> void:
	if item_id == GameIds.ITEM_WOOD and GameState.quest_step(GameIds.QUEST_BELL) == 1:
		if GameState.count_item(GameIds.ITEM_WOOD) >= 3:
			GameState.advance_quest(GameIds.QUEST_BELL, 2)


func _where() -> String:
	if world != null and world.has_method("region_name"):
		return String(world.call("region_name"))
	return "Hearthvale"


func _use_plot() -> void:
	var stage := GameState.plot_stage(plot_index)
	if stage == "empty":
		if GameState.plant(plot_index, "sunroot"):
			AudioService.play_sfx("plant")
			GameState.request_toast("Sunroot seed pressed into the soil.", "success")
			if GameState.quest_step(GameIds.QUEST_INTRO) == 1:
				GameState.advance_quest(GameIds.QUEST_INTRO, 2)
		else:
			AudioService.play_ui("deny")
			GameState.request_toast("You need a sunroot seed.", "warning")
	elif stage == "ready":
		if GameState.harvest(plot_index):
			AudioService.play_sfx("harvest")
			GameState.request_toast("Harvested sunroot.", "success")
	else:
		if GameState.water(plot_index):
			AudioService.play_sfx("water")
			GameState.request_toast("Watered. Time will do the rest.", "info")
	if world != null and world.has_method("refresh_props"):
		world.call("refresh_props")


func _repair_bridge() -> void:
	if GameState.get_flag(GameIds.FLAG_BRIDGE_REPAIRED):
		AudioService.play_ui("click")
		return
	if not GameState.has_items({GameIds.ITEM_PLANKS: 1}):
		AudioService.play_ui("deny")
		GameState.request_toast("You need a Bridge Plank Bundle. The lodge workbench can make one.", "warning")
		return
	GameState.consume_items({GameIds.ITEM_PLANKS: 1})
	GameState.set_flag(GameIds.FLAG_BRIDGE_REPAIRED)
	AudioService.play_sfx("craft")
	if world != null and world.has_method("on_bridge_repaired"):
		world.call("on_bridge_repaired")
	GameState.request_toast("The footbridge holds. The Millrace runs clear.", "success")
	if GameState.quest_step(GameIds.QUEST_BELL) < 3:
		GameState.advance_quest(GameIds.QUEST_BELL, 3)


func _light_lantern() -> void:
	if _lit:
		return
	if not GameState.get_flag(GameIds.FLAG_COMPASS_FOUND):
		AudioService.play_ui("deny")
		GameState.request_toast("The niche is cold. Something is missing.", "warning")
		return
	if not GameState.has_items({GameIds.ITEM_TORCH: 1}):
		AudioService.play_ui("deny")
		GameState.request_toast("The wick needs a Traveler's Torch.", "warning")
		return
	GameState.remove_item(GameIds.ITEM_TORCH, 1)
	_lit = true
	AudioService.play_sfx("craft")
	GameState.request_toast("Lantern %d answers." % (shrine_index + 1), "success")
	if world != null and world.has_method("on_lantern_lit"):
		world.call("on_lantern_lit", shrine_index)


func _ring_bell() -> void:
	AudioService.play_ui("chime")
	if GameState.get_flag(GameIds.FLAG_BRIDGE_REPAIRED):
		GameState.request_toast("The bell finds its note at last.", "success")
		GameState.discover("hearthvale.street")
	else:
		GameState.request_toast("The bell gives a dull, waterlogged thud.", "warning")


func _read_sign() -> void:
	AudioService.play_ui("paper")
	if poi_id.is_empty():
		GameState.request_toast("The paint has weathered away.", "info")
		return
	GameState.discover(poi_id)


func _draw_water() -> void:
	AudioService.play_sfx("water")
	var watered := 0
	for i in 4:
		if GameState.water(i):
			watered += 1
	if watered > 0:
		GameState.request_toast("Watered %d bed%s." % [watered, "" if watered == 1 else "s"], "info")
	else:
		GameState.request_toast("Nothing planted needs water.", "info")


func _rest() -> void:
	GameState.rest_until_morning()
	AudioService.play_ui("chime")
	if world != null and world.has_method("on_rested"):
		world.call("on_rested")


func _listen() -> void:
	AudioService.play_ui("chime")
	if GameState.get_flag(GameIds.FLAG_SHRINE_SOLVED):
		GameState.request_toast("The bowl hums a clear, low note.", "success")
	else:
		GameState.request_toast("Under the stone you hear three notes, out of order.", "info")


func _place_torch() -> void:
	if GameState.count_item(GameIds.ITEM_TORCH) <= 0:
		AudioService.play_ui("deny")
		GameState.request_toast("You have no torch.", "warning")
		return
	AudioService.play_sfx("craft")
	GameState.request_toast("The torch catches. The ruin is readable again.", "success")


func _light_hearth() -> void:
	if _lit:
		AudioService.play_ui("click")
		GameState.request_toast("The hearth is already awake.", "info")
		return
	_lit = true
	if _glow_mesh != null:
		var mat := _glow_mesh.material_override as StandardMaterial3D
		if mat != null:
			mat.emission_energy_multiplier = 2.4
	AudioService.play_sfx("craft")
	GameState.set_flag(GameIds.FLAG_LODGE_SWEPT)
	GameState.add_journal("The lodge hearth took the flame on the first try.")
	GameState.request_toast("The lodge is warm. It smells of resin and old paper.", "success")
	if GameState.quest_step(GameIds.QUEST_INTRO) == 0:
		GameState.advance_quest(GameIds.QUEST_INTRO, 1)
	if world != null and world.has_method("on_hearth_lit"):
		world.call("on_hearth_lit")


func _take_relic() -> void:
	if not visual_visible():
		return
	AudioService.play_sfx("harvest")
	GameState.set_flag(GameIds.FLAG_COMPASS_FOUND)
	GameState.add_journal("A Resonance Compass, warm as a held hand. It points at what a place remembers.")
	GameState.request_toast("Resonance Compass acquired. Press Pulse to listen.", "success")
	visuals.visible = false
	set_process(false)


func visual_visible() -> bool:
	return visuals != null and visuals.visible
