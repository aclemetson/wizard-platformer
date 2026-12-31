class_name Sound
extends Node
## Plays every sound effect and the music. An autoload, but used through its static functions:
##
##     Sound.at(self, &"fire_burst")     something that happens at a place
##     Sound.ui(&"ui_press")             the same loudness wherever the camera is
##
## A name stands for the files assets/sounds/<name>_1.ogg, _2.ogg and so on. One is picked at
## random and played slightly higher or lower, so nothing repeats exactly. To add a sound, put its
## files there and give it a line in BANK. Loops that belong to a place are ordinary
## AudioStreamPlayers in the scene, on the Surroundings bus.

const FOLDER := "res://assets/sounds/"
## Loudness in decibels, and how far the pitch may wander.
const BANK: Dictionary[StringName, Vector2] = {
	&"step_grass": Vector2(-8, 0.1), &"step_stone": Vector2(-10, 0.07), &"step_wood": Vector2(-9, 0.07),
	&"step_water": Vector2(-8, 0.1), &"jump": Vector2(-13, 0.08), &"land": Vector2(-9, 0.08),
	&"dodge": Vector2(-8, 0.08), &"swing": Vector2(-9, 0.08), &"swing_heavy": Vector2(-6, 0.06),
	&"hit": Vector2(-4, 0.08), &"hit_heavy": Vector2(-1, 0.06), &"hurt": Vector2(-1, 0.05),
	&"heal": Vector2(-8, 0.0), &"defeat": Vector2(-4, 0.0), &"no_mana": Vector2(-9, 0.0),
	&"switch_mage": Vector2(-10, 0.04),
	&"fire_cast": Vector2(-7, 0.07), &"fire_burst": Vector2(-3, 0.07), &"fire_dash": Vector2(-5, 0.06),
	&"burn": Vector2(-3, 0.05), &"roots": Vector2(-3, 0.07), &"grow": Vector2(-3, 0.05),
	&"smoke": Vector2(-8, 0.07), &"charm_cast": Vector2(-7, 0.05), &"charm": Vector2(-5, 0.05),
	&"light": Vector2(-4, 0.04), &"cleanse": Vector2(-3, 0.03), &"bones": Vector2(-6, 0.1),
	&"raise_dead": Vector2(-3, 0.05), &"bone_break": Vector2(-3, 0.08), &"whoosh": Vector2(-7, 0.08),
	&"crystal": Vector2(-4, 0.0), &"level_done": Vector2(-3, 0.0), &"door": Vector2(0, 0.04),
	&"plate": Vector2(-3, 0.04), &"smash": Vector2(0, 0.05), &"bloom": Vector2(-3, 0.03),
	&"gloop_hop": Vector2(-14, 0.12), &"gloop_ready": Vector2(-6, 0.08), &"gloop_leap": Vector2(-6, 0.08),
	&"gloop_hurt": Vector2(-6, 0.1), &"gloop_burst": Vector2(-4, 0.08), &"puffcap_ready": Vector2(-6, 0.07),
	&"puffcap_lob": Vector2(-5, 0.08), &"puffcap_hurt": Vector2(-6, 0.08), &"spore": Vector2(-6, 0.08),
	&"pop": Vector2(-1, 0.05), &"rootback_ready": Vector2(-4, 0.05), &"rootback_charge": Vector2(-3, 0.05),
	&"rootback_hurt": Vector2(-5, 0.07), &"rootback_dizzy": Vector2(-6, 0.05), &"clang": Vector2(-3, 0.06),
	&"crash": Vector2(-1, 0.06), &"stray_magic": Vector2(-6, 0.06),
	&"ui_move": Vector2(-16, 0.02), &"ui_press": Vector2(-10, 0.0),
}
const VOICES := 20
const FLAT_VOICES := 6
## The same sound again within this many milliseconds would only be louder.
const GAP := 45
## Nothing further from the camera than this is played.
const REACH := 45.0
const MUSIC_FADE := 1.4
## Low enough to hear footsteps over it.
const MUSIC_DB := -8.0
## The music steps back while the game is paused.
const PAUSED_DB := -16.0
const SILENT_DB := -60.0

## How often each sound was asked for, for the tests.
static var heard: Dictionary[StringName, int] = {}

static var _only: Sound

var _streams: Dictionary[StringName, Array] = {}
var _last_time: Dictionary[StringName, int] = {}
var _last_pick: Dictionary[StringName, int] = {}
var _voices: Array[AudioStreamPlayer3D] = []
var _flat_voices: Array[AudioStreamPlayer] = []
var _next := 0
var _next_flat := 0
var _music := AudioStreamPlayer.new()
var _wanted_music: AudioStream


func _ready() -> void:
	_only = self
	for what in BANK:
		var takes := []
		while ResourceLoader.exists(_path(what, takes.size() + 1)):
			takes.append(load(_path(what, takes.size() + 1)))
		_streams[what] = takes
	for i in VOICES:
		var voice := AudioStreamPlayer3D.new()
		voice.bus = &"Effects"
		voice.unit_size = 9.0
		voice.max_distance = REACH
		voice.attenuation_filter_db = -12.0
		add_child(voice)
		_voices.append(voice)
	for i in FLAT_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"Effects"
		voice.process_mode = Node.PROCESS_MODE_ALWAYS # Menus are used while paused.
		add_child(voice)
		_flat_voices.append(voice)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for voice in _voices:
		voice.process_mode = Node.PROCESS_MODE_PAUSABLE
	_music.bus = &"Music"
	_music.volume_db = SILENT_DB
	add_child(_music)


func _process(delta: float) -> void:
	var step := -SILENT_DB / MUSIC_FADE * delta / Engine.time_scale
	if _music.stream == _wanted_music:
		var goal := PAUSED_DB if get_tree().paused else MUSIC_DB
		_music.volume_db = move_toward(_music.volume_db, goal, step)
	elif _music.playing and _music.volume_db > SILENT_DB:
		_music.volume_db -= step
	else:
		_music.stream = _wanted_music
		_music.volume_db = SILENT_DB / 2.0
		if _wanted_music:
			_music.play()


func _exit_tree() -> void:
	for voice in _voices + _flat_voices + [_music]:
		voice.stop()
		voice.stream = null
	_streams.clear()


## A sound at a place. `louder` is in decibels, `higher` multiplies the pitch.
static func at(where: Node3D, what: StringName, louder := 0.0, higher := 1.0) -> void:
	if _only and what and where.is_inside_tree():
		_only._play_at(where.global_position, what, louder, higher)


static func ui(what: StringName) -> void:
	if _only and what:
		_only._play_flat(what)


## Fades over to this music. Asking for what is already playing changes nothing, so it carries on
## from one scene to the next. Null fades to silence.
static func music(stream: AudioStream) -> void:
	if _only:
		_only._wanted_music = stream


## The music that is playing or about to.
static func current_music() -> AudioStream:
	return _only._wanted_music if _only else null


## Lets every button below this node click.
static func give_to_buttons(menu: Node) -> void:
	for button: BaseButton in menu.find_children("*", "BaseButton", true, false):
		if button.has_meta(&"clicks"):
			continue
		button.set_meta(&"clicks", true)
		button.pressed.connect(ui.bind(&"ui_press"))
		button.mouse_entered.connect(ui.bind(&"ui_move"))
		button.focus_entered.connect(_on_focused)


# Focus also moves by itself when a panel opens. Only the player's own moves are heard.
static func _on_focused() -> void:
	for action: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]:
		if Input.is_action_pressed(action):
			ui(&"ui_move")
			return


func _play_at(point: Vector3, what: StringName, louder: float, higher: float) -> void:
	if not _may_play(what):
		return
	var camera := get_viewport().get_camera_3d()
	if camera and camera.global_position.distance_to(point) > REACH:
		return
	var voice := _voices[_next]
	for i in VOICES: # The oldest gives way if all are busy.
		var other := _voices[(_next + i) % VOICES]
		if not other.playing:
			voice = other
			break
	_next = (_voices.find(voice) + 1) % VOICES
	voice.global_position = point
	voice.stream = _pick(what)
	voice.volume_db = BANK[what].x + louder
	voice.pitch_scale = higher * randf_range(1.0 - BANK[what].y, 1.0 + BANK[what].y)
	voice.play()


func _play_flat(what: StringName) -> void:
	if not _may_play(what):
		return
	var voice := _flat_voices[_next_flat]
	_next_flat = (_next_flat + 1) % FLAT_VOICES
	voice.stream = _pick(what)
	voice.volume_db = BANK[what].x
	voice.pitch_scale = randf_range(1.0 - BANK[what].y, 1.0 + BANK[what].y)
	voice.play()


func _may_play(what: StringName) -> bool:
	if not _streams.get(what):
		push_error("There is no sound called " + what)
		return false
	heard[what] = heard.get(what, 0) + 1
	var now := Time.get_ticks_msec()
	if now - _last_time.get(what, -GAP) < GAP:
		return false
	_last_time[what] = now
	return true


## Any of its files but the one played last.
func _pick(what: StringName) -> AudioStream:
	var takes := _streams[what]
	var pick := randi() % takes.size()
	if takes.size() > 1 and pick == _last_pick.get(what, -1):
		pick = (pick + 1) % takes.size()
	_last_pick[what] = pick
	return takes[pick]


func _path(what: StringName, take: int) -> String:
	return "%s%s_%d.ogg" % [FOLDER, what, take]
