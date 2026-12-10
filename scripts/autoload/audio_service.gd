extends Node

## Original audio, synthesised in code.
##
## No third-party audio is shipped or downloaded. Every tone below is generated
## from maths into an AudioStreamWAV at runtime, which keeps the build licence-clean,
## tiny and fully offline. Generation is lazy per group so the first frame is cheap.

signal music_changed(track_id)

const RATE := 16000
const BUSES := ["Music", "Ambience", "SFX", "UI", "Voice"]

const UI_SFX := ["click", "hover", "paper", "confirm", "deny", "chime"]
const WORLD_SFX := ["step_grass", "step_wood", "chop", "pickup", "plant", "water", "harvest", "craft", "jump", "land"]

var _ui_cache: Dictionary = {}
var _world_cache: Dictionary = {}
var _music_cache: Dictionary = {}
var _ambience_cache: Dictionary = {}

var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _ui_pool: Array[AudioStreamPlayer] = []
var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_cursor: Dictionary = {"ui": 0, "sfx": 0}

var _current_music: String = ""
var _music_tween: Tween = null


func _ready() -> void:
	_ensure_buses()
	_build_players()
	_apply_volumes()
	_generate_ui()


# --------------------------------------------------------------------- setup ---

func _ensure_buses() -> void:
	for bus_name in BUSES:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")


func _build_players() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = "Music"
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "AmbiencePlayer"
	_ambience_player.bus = "Ambience"
	_ambience_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_ambience_player)

	for i in 3:
		var p := AudioStreamPlayer.new()
		p.name = "UiVoice%d" % i
		p.bus = "UI"
		add_child(p)
		_ui_pool.append(p)

	for i in 6:
		var p := AudioStreamPlayer.new()
		p.name = "SfxVoice%d" % i
		p.bus = "SFX"
		add_child(p)
		_sfx_pool.append(p)


# ------------------------------------------------------------------- volumes ---

func _apply_volumes() -> void:
	var muted := bool(ThemeService.get_setting("muted"))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), muted)
	_set_bus_linear("Music", float(ThemeService.get_setting("music")))
	_set_bus_linear("Ambience", float(ThemeService.get_setting("ambience")))
	_set_bus_linear("SFX", float(ThemeService.get_setting("sfx")))
	_set_bus_linear("UI", float(ThemeService.get_setting("ui")))
	_set_bus_linear("Voice", float(ThemeService.get_setting("sfx")))


func _set_bus_linear(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var v := clampf(linear, 0.0001, 1.5)
	AudioServer.set_bus_volume_db(idx, linear_to_db(v))


func refresh_volumes() -> void:
	_apply_volumes()


# ------------------------------------------------------------------- playback ---

func play_ui(kind: String = "click") -> void:
	if not _ui_cache.has(kind):
		return
	if not _ui_cache[kind] is AudioStream:
		return
	var p := _next_voice("ui")
	if p == null:
		return
	p.stream = _ui_cache[kind]
	p.pitch_scale = randf_range(0.98, 1.02)
	p.play()


func play_sfx(kind: String, pitch: float = 1.0) -> void:
	if not _world_cache.has(kind):
		_generate_world_one(kind)
	if not _world_cache.has(kind):
		return
	var p := _next_voice("sfx")
	if p == null:
		return
	p.stream = _world_cache[kind]
	p.pitch_scale = pitch * randf_range(0.94, 1.06)
	p.play()


func _next_voice(group: String) -> AudioStreamPlayer:
	var pool: Array[AudioStreamPlayer] = _ui_pool if group == "ui" else _sfx_pool
	if pool.is_empty():
		return null
	var i: int = int(_pool_cursor.get(group, 0)) % pool.size()
	_pool_cursor[group] = i + 1
	return pool[i]


func play_music(track_id: String = "hearthvale", fade_seconds: float = 1.6) -> void:
	if _current_music == track_id and _music_player.playing:
		return
	if not _music_cache.has(track_id):
		_generate_music(track_id)
	if not _music_cache.has(track_id):
		return
	_current_music = track_id
	var target_db := 0.0
	_music_player.stream = _music_cache[track_id]
	_music_player.volume_db = -40.0 if fade_seconds > 0.0 else target_db
	_music_player.play()
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	if fade_seconds > 0.0:
		_music_tween = create_tween()
		_music_tween.tween_property(_music_player, "volume_db", target_db, fade_seconds)
	music_changed.emit(track_id)


func stop_music(fade_seconds: float = 1.0) -> void:
	_current_music = ""
	if _music_player == null or not _music_player.playing:
		return
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	if fade_seconds <= 0.0:
		_music_player.stop()
		return
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", -40.0, fade_seconds)
	_music_tween.tween_callback(_music_player.stop)


func set_music_ducked(ducked: bool, amount_db: float = -9.0) -> void:
	if _music_player == null:
		return
	_music_player.volume_db = amount_db if ducked else 0.0


func play_ambience(kind: String = "valley") -> void:
	if not _ambience_cache.has(kind):
		_generate_ambience(kind)
	if not _ambience_cache.has(kind):
		return
	if _ambience_player.stream == _ambience_cache[kind] and _ambience_player.playing:
		return
	_ambience_player.stream = _ambience_cache[kind]
	_ambience_player.volume_db = -40.0
	_ambience_player.play()
	var t := create_tween()
	t.tween_property(_ambience_player, "volume_db", 0.0, 2.0)


func stop_ambience() -> void:
	if _ambience_player != null:
		_ambience_player.stop()


# ---------------------------------------------------------------- synthesis ---

func _make_wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var v := clampf(samples[i], -1.0, 1.0)
		bytes.encode_s16(i * 2, int(v * 32000.0))
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _sine(phase: float) -> float:
	return sin(phase * TAU)


func _env(t: float, dur: float, attack: float, release: float) -> float:
	if t < attack:
		return t / maxf(attack, 0.0001)
	var rel_start := maxf(dur - release, attack)
	if t > rel_start:
		return clampf(1.0 - (t - rel_start) / maxf(release, 0.0001), 0.0, 1.0)
	return 1.0


func _generate_ui() -> void:
	_ui_cache["click"] = _make_wav(_tone(1180.0, 0.055, 0.001, 0.05, 0.34, 0.15), false)
	_ui_cache["hover"] = _make_wav(_tone(1560.0, 0.04, 0.001, 0.035, 0.14, 0.0), false)
	_ui_cache["paper"] = _make_wav(_noise_burst(0.14, 0.20, 0.55, 0.9), false)
	_ui_cache["confirm"] = _make_wav(_two_note(660.0, 990.0, 0.12, 0.34), false)
	_ui_cache["deny"] = _make_wav(_tone(220.0, 0.16, 0.002, 0.14, 0.30, 0.25), false)
	_ui_cache["chime"] = _make_wav(_bell(1320.0, 1.1, 0.26), false)


func _tone(freq: float, dur: float, attack: float, release: float, gain: float, overtone: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var e := _env(t, dur, attack, release)
		var s := _sine(t * freq) * (1.0 - overtone) + _sine(t * freq * 2.0) * overtone
		out[i] = s * gain * e
	return out


func _two_note(f1: float, f2: float, note_dur: float, gain: float) -> PackedFloat32Array:
	var n := int(note_dur * 2.0 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var half := int(note_dur * RATE)
	for i in n:
		var t := float(i) / RATE
		var local := float(i % half) / RATE
		var f := f1 if i < half else f2
		var e := _env(local, note_dur, 0.006, note_dur * 0.7)
		var s := _sine(t * f) * 0.75 + _sine(t * f * 2.0) * 0.25
		out[i] = s * gain * e
	return out


func _bell(freq: float, dur: float, gain: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var e := exp(-t * 3.2) * _env(t, dur, 0.004, 0.1)
		var s := _sine(t * freq) * 0.6 + _sine(t * freq * 2.01) * 0.22 + _sine(t * freq * 3.02) * 0.12 + _sine(t * freq * 5.4) * 0.06
		out[i] = s * gain * e
	return out


func _noise_burst(dur: float, gain: float, lowpass: float, brightness: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261211
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var e := _env(t, dur, 0.004, dur * 0.8)
		var w := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, w, lowpass)
		out[i] = (lp * (1.0 - brightness) + (w - lp) * brightness) * gain * e
	return out


func _generate_world_one(kind: String) -> void:
	match kind:
		"step_grass":
			_world_cache[kind] = _make_wav(_noise_burst(0.09, 0.16, 0.28, 0.25), false)
		"step_wood":
			_world_cache[kind] = _make_wav(_tone(190.0, 0.075, 0.001, 0.06, 0.26, 0.55), false)
		"chop":
			_world_cache[kind] = _make_wav(_noise_burst(0.13, 0.34, 0.16, 0.5), false)
		"pickup":
			_world_cache[kind] = _make_wav(_two_note(880.0, 1320.0, 0.07, 0.24), false)
		"plant":
			_world_cache[kind] = _make_wav(_noise_burst(0.16, 0.2, 0.1, 0.15), false)
		"water":
			_world_cache[kind] = _make_wav(_noise_burst(0.5, 0.18, 0.55, 0.7), false)
		"harvest":
			_world_cache[kind] = _make_wav(_two_note(520.0, 700.0, 0.1, 0.28), false)
		"craft":
			_world_cache[kind] = _make_wav(_bell(760.0, 0.8, 0.22), false)
		"jump":
			_world_cache[kind] = _make_wav(_tone(420.0, 0.1, 0.004, 0.08, 0.16, 0.2), false)
		"land":
			_world_cache[kind] = _make_wav(_tone(140.0, 0.12, 0.002, 0.1, 0.22, 0.4), false)
		_:
			_world_cache[kind] = _make_wav(_tone(600.0, 0.08, 0.002, 0.06, 0.2, 0.1), false)


func _generate_music(track_id: String) -> void:
	var n := int(12.0 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	# A slow pentatonic bed: D, E, G, A, B. Written as frequencies.
	var scale := [293.66, 329.63, 392.00, 440.00, 493.88, 587.33]
	var pattern := [0, 2, 4, 3, 2, 0, 3, 5, 4, 2, 1, 0]
	var note_dur := 1.0
	for step in pattern.size():
		var f: float = scale[int(pattern[step]) % scale.size()]
		var start := int(step * note_dur * RATE)
		var length := int(note_dur * 1.9 * RATE)
		for i in length:
			var idx := start + i
			if idx >= n:
				break
			var t := float(i) / RATE
			var e := exp(-t * 1.9) * _env(t, note_dur * 1.9, 0.02, 0.5)
			var s := _sine(t * f) * 0.5 + _sine(t * f * 2.0) * 0.13 + _sine(t * f * 0.5) * 0.10
			out[idx] += s * 0.075 * e
	# A low pad that breathes underneath.
	for i in n:
		var t := float(i) / RATE
		var breathe := 0.5 + 0.5 * sin(t * 0.35)
		var pad := _sine(t * 146.83) * 0.5 + _sine(t * 220.0) * 0.25 + _sine(t * 293.66) * 0.12
		out[i] += pad * 0.030 * breathe
	# Fade the head and tail so the loop seam is inaudible.
	var fade := int(0.35 * RATE)
	for i in fade:
		var g := float(i) / fade
		out[i] *= g
		out[n - 1 - i] *= g
	_music_cache[track_id] = _make_wav(out, true)


func _generate_ambience(kind: String) -> void:
	var n := int(8.0 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 771223
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var w := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, w, 0.02)
		var gust := 0.55 + 0.45 * sin(t * 0.21) * sin(t * 0.083 + 1.3)
		out[i] = lp * 0.9 * gust
	# A faint water texture in the same bed so one player covers the valley.
	var lp2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var w := rng.randf_range(-1.0, 1.0)
		lp2 = lerpf(lp2, w, 0.35)
		var burble := (w - lp2) * 0.4 * (0.5 + 0.5 * sin(t * 0.9))
		out[i] = out[i] * 0.12 + burble * 0.05
	_ambience_cache[kind] = _make_wav(out, true)
