extends Node

## Single owner of scene transitions, the fade curtain and Android back routing.

signal scene_changed(path: String)
signal fade_finished
signal back_pressed

const MENU_SCENE := "res://scenes/menu/MainMenu.tscn"
const INTRO_SCENE := "res://scenes/intro/IntroSequence.tscn"
const CREATOR_SCENE := "res://scenes/character_creator/CharacterCreator.tscn"
const WORLD_SCENE := "res://scenes/world/Hearthvale.tscn"
const BOOT_SCENE := "res://scenes/boot/Boot.tscn"

var _fading: bool = false
var _payload: Dictionary = {}
var _back_handler: Callable = Callable()
var _curtain: CanvasLayer
var _veil: ColorRect
var _spinner: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_curtain()
	_apply_quality()


func _build_curtain() -> void:
	_curtain = CanvasLayer.new()
	_curtain.name = "FadeCurtain"
	_curtain.layer = 200
	add_child(_curtain)

	_veil = ColorRect.new()
	_veil.color = Color(0.04, 0.05, 0.07, 0.0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.add_child(_veil)

	_spinner = Label.new()
	_spinner.text = ""
	_spinner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_spinner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_spinner.set_anchors_preset(Control.PRESET_FULL_RECT)
	_spinner.visible = false
	_curtain.add_child(_spinner)


func _apply_quality() -> void:
	var low := String(ThemeService.get_setting("quality")) == "low"
	Engine.max_fps = 30 if low else 60


func refresh_quality() -> void:
	_apply_quality()


# ------------------------------------------------------------------ transitions ---

func goto_scene(path: String, next_payload: Dictionary = {}, message: String = "") -> void:
	if _fading:
		push_warning("[SceneRouter] ignored re-entrant transition to %s" % path)
		return
	if not ResourceLoader.exists(path):
		push_error("[SceneRouter] scene missing: %s" % path)
		return
	_fading = true
	_back_handler = Callable()
	# `next_payload` was named `payload`, which shadowed payload() below.
	_payload = next_payload
	AudioService.play_ui("paper")
	await _fade_to(1.0, 0.28, message)
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("[SceneRouter] change_scene_to_file failed (%d) for %s" % [err, path])
		_fading = false
		await _fade_to(0.0, 0.28)
		return
	await get_tree().process_frame
	await get_tree().process_frame
	ThemeService.apply_theme(get_tree().root)
	await _fade_to(0.0, 0.45)
	_fading = false
	scene_changed.emit(path)


func _fade_to(alpha: float, seconds: float, message: String = "") -> void:
	if _veil == null:
		return
	_spinner.text = message
	_spinner.visible = not message.is_empty()
	if ThemeService.is_reduced_motion() or seconds <= 0.0:
		_veil.color.a = alpha
		await get_tree().create_timer(0.05).timeout
		fade_finished.emit()
		return
	var t := create_tween()
	t.tween_property(_veil, "color:a", alpha, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	fade_finished.emit()


func take_payload() -> Dictionary:
	var p := _payload
	_payload = {}
	return p


func payload() -> Dictionary:
	return _payload


func is_transitioning() -> bool:
	return _fading


# ------------------------------------------------------------------- shortcuts ---

func goto_menu() -> void:
	goto_scene(MENU_SCENE)


func goto_intro(replay: bool = false) -> void:
	goto_scene(INTRO_SCENE, {"replay": replay})


func goto_creator() -> void:
	goto_scene(CREATOR_SCENE)


func goto_world(slot: int = 1) -> void:
	goto_scene(WORLD_SCENE, {"slot": slot})


func goto_boot() -> void:
	goto_scene(BOOT_SCENE)


func quit_app() -> void:
	AudioService.stop_music(0.4)
	get_tree().quit()


# ------------------------------------------------------------------------ back ---

func register_back_handler(handler: Callable) -> void:
	_back_handler = handler


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _back_handler.is_valid():
			_back_handler.call()
		else:
			back_pressed.emit()
