class_name MageFace
extends Node
## Brings a mage's face to life: expressions, talking, blinking and looking around. Works on any
## model with the same face shapes, a HeadPivot, and eyeballs that point along +Z.

signal finished_talking
## A word the speaker leans on, from 0 to 1. The body moves with these.
signal stressed(strength: float)
## A breath between two parts of a line: others may nod.
signal paused

const MOUTH_SHAPES: Array[StringName] = [
	&"jaw_open", &"mouth_wide", &"mouth_pucker", &"lip_up", &"lip_down", &"lip_press"]

## Face shapes for each expression, from 0 to 1. "tilt" turns the head: nod, turn, lean in degrees.
const EXPRESSIONS := {
	&"neutral": {},
	&"happy": {smile_L = 0.85, smile_R = 0.85, squint_L = 0.4, squint_R = 0.4, brow_up_L = 0.35,
		brow_up_R = 0.55, mouth_wide = 0.2},
	&"laughing": {smile_L = 1.0, smile_R = 1.0, jaw_open = 0.6, squint_L = 0.95, squint_R = 0.95,
		brow_up_L = 0.5, brow_up_R = 0.7, lip_up = 0.35, tilt = Vector3(-7, 0, 3)},
	&"cocky": {smile_L = 0.95, smile_R = 0.15, brow_up_L = 0.9, brow_down_R = 0.6, squint_R = 0.6,
		squint_L = 0.2, tilt = Vector3(-4, 6, -5)},
	&"angry": {brow_down_L = 1.0, brow_down_R = 1.0, frown_L = 0.7, frown_R = 0.7, squint_L = 0.45,
		squint_R = 0.45, lip_press = 0.5, tilt = Vector3(6, 0, 0)},
	&"worried": {brow_worry = 1.0, frown_L = 0.4, frown_R = 0.4, wide_L = 0.35, wide_R = 0.35,
		mouth_wide = 0.35, tilt = Vector3(2, -5, 4)},
	&"sad": {brow_worry = 1.0, frown_L = 0.95, frown_R = 0.95, squint_L = 0.4, squint_R = 0.4,
		lip_press = 0.2, tilt = Vector3(10, 0, 4)},
	&"surprised": {brow_up_L = 1.0, brow_up_R = 1.0, wide_L = 1.0, wide_R = 1.0, jaw_open = 0.5,
		mouth_pucker = 0.35, tilt = Vector3(-5, 0, 0)},
	&"thinking": {brow_up_R = 0.8, brow_down_L = 0.6, mouth_pucker = 0.35, frown_L = 0.35,
		squint_L = 0.45, tilt = Vector3(-3, -8, 6)},
}

## What a face with more shapes adds to its expressions. Shapes a face doesn't have are left out.
const FINER := {
	&"happy": {brow_outer_L = 0.15, brow_outer_R = 0.15, smile_open = 0.12, brow_up_L = 0.25, brow_up_R = 0.25},
	&"laughing": {smile_open = 0.45, nose_wrinkle = 0.3, sneer_L = 0.15, sneer_R = 0.15, brow_inner_L = 0.3,
		brow_inner_R = 0.3, brow_up_L = 0.3, brow_up_R = 0.3, squint_L = 0.7, squint_R = 0.7},
	&"cocky": {brow_outer_L = 0.6, sneer_L = 0.2, smile_L = 0.8, smile_R = 0.2, squint_L = 0.35, lip_press = 0.15},
	&"angry": {sneer_L = 0.45, sneer_R = 0.55, nostril = 0.8, nose_wrinkle = 0.4, brow_outer_L = 0.25,
		brow_outer_R = 0.25, frown_L = 0.35, frown_R = 0.35, neck = 0.25},
	&"worried": {lip_part = 0.3, neck = 0.35, brow_down_L = 0.2, brow_down_R = 0.2, frown_L = 0.3, frown_R = 0.25},
	&"sad": {lip_press = 0.3, brow_down_L = 0.25, brow_down_R = 0.25, frown_L = 0.6, frown_R = 0.65,
		cheek_puff = 0.1},
	&"surprised": {brow_inner_L = 0.4, brow_inner_R = 0.4, nostril = 0.4, jaw_open = 0.4, mouth_pucker = 0.15},
	&"thinking": {mouth_forward = 0.3, lip_press = 0.35, sneer_L = 0.15, brow_outer_R = 0.4},
}

## How eagerly the head follows, for a spring without bounce.
const HEAD_PULL := 9.0

## Mouth shapes for sounds, by letter or by two letters that make one sound.
const SOUNDS := {
	"th": {jaw_open = 0.2, mouth_wide = 0.2, lip_up = 0.3, lip_down = 0.3},
	"sh": {jaw_open = 0.12, mouth_pucker = 0.6, lip_up = 0.35, lip_down = 0.3},
	"ch": {jaw_open = 0.14, mouth_pucker = 0.6, lip_up = 0.35, lip_down = 0.3},
	"oo": {jaw_open = 0.24, mouth_pucker = 0.9},
	"ou": {jaw_open = 0.45, mouth_pucker = 0.6},
	"ow": {jaw_open = 0.45, mouth_pucker = 0.6},
	"ee": {jaw_open = 0.22, mouth_wide = 0.75, lip_up = 0.2},
	"ea": {jaw_open = 0.26, mouth_wide = 0.65, lip_up = 0.2},
	"ai": {jaw_open = 0.42, mouth_wide = 0.5, lip_up = 0.15},
	"ay": {jaw_open = 0.42, mouth_wide = 0.5, lip_up = 0.15},
	"a": {jaw_open = 0.62, mouth_wide = 0.15},
	"e": {jaw_open = 0.32, mouth_wide = 0.6, lip_up = 0.2},
	"i": {jaw_open = 0.28, mouth_wide = 0.7, lip_up = 0.2},
	"o": {jaw_open = 0.5, mouth_pucker = 0.65},
	"u": {jaw_open = 0.22, mouth_pucker = 0.95},
	"w": {jaw_open = 0.12, mouth_pucker = 1.0},
	"r": {jaw_open = 0.18, mouth_pucker = 0.45},
	"m": {lip_press = 1.0}, "b": {lip_press = 1.0}, "p": {lip_press = 1.0},
	"f": {jaw_open = 0.08, lip_up = 0.7}, "v": {jaw_open = 0.08, lip_up = 0.7},
	"l": {jaw_open = 0.34, lip_up = 0.2},
	"": {jaw_open = 0.16, mouth_wide = 0.25, lip_up = 0.25, lip_down = 0.35},
}

## Seconds of silence a mark in the text is worth.
const PAUSES := {",": 0.2, "-": 0.16, ".": 0.36, "!": 0.36, "?": 0.36}
## Small words nobody dwells on.
const LIGHT_WORDS: Array[String] = ["a", "an", "the", "and", "of", "to", "it", "was", "in", "is", "i", "had", "for", "at"]

@export var model: Node3D
@export var letters_per_second := 14.0
@export var auto_blink := true
## Face shapes this mage never quite loses: what their face does when it is doing nothing.
@export var resting: Dictionary[StringName, float] = {}
@export_range(0.0, 45.0) var max_eye_turn_degrees := 24.0
## How far the head turns after what the eyes look at. 0 leaves it to the eyes.
@export_range(0.0, 80.0) var max_head_turn_degrees := 0.0

## Small movements that never stop: glances, a mood that swells and fades. 0 holds the face still.
@export_range(0.0, 1.0) var liveliness := 1.0

## Added on top of everything else, for tools that set shapes by hand.
var manual := {}
## What the eyes look at, in world space. Off means straight ahead with small natural darts.
var look_target := Vector3.ZERO
var has_look_target := false
## Letters of the current line spoken so far, for subtitles.
var spoken := 0

var _shapes := {}
var _now := {}
var _mood := {}
var _mood_speed := 8.0
var _mood_name := &"neutral"
var _mood_age := 0.0
var _tilt := Vector3.ZERO
var _tilt_speed := Vector3.ZERO
var _line := ""
var _talk_time := 0.0
## When each letter of the line is over, in seconds.
var _over_at := PackedFloat32Array()
var _sound := {}
var _spoken_index := -1
var _stress := 0.0
var _blink := 0.0
var _next_blink := 1.5
var _dart := Vector2.ZERO
var _next_dart := 1.0
var _glance := Vector2.ZERO
var _glance_left := 0.0
var _nod := 1.0
var _nod_size := 0.0
var _clock := 0.0
var _head_rest := Basis()

@onready var _face: MeshInstance3D = model.find_child("FaceMesh")
@onready var _head: Node3D = model.find_child("HeadPivot")
@onready var _eyes: Array[Node3D] = [model.find_child("EyeballL"), model.find_child("EyeballR")]


func _ready() -> void:
	HairFollow.give_to(model)
	_head_rest = _head.basis
	express(&"neutral")
	for i in _face.mesh.get_blend_shape_count():
		_shapes[_face.mesh.get_blend_shape_name(i)] = i
		_now[_face.mesh.get_blend_shape_name(i)] = 0.0


func _process(delta: float) -> void:
	_clock += delta
	_update_talking(delta)
	_update_blink(delta)
	_update_shapes(delta)
	_update_head(delta)
	_update_eyes(delta)


func shape_names() -> Array:
	return _shapes.keys().filter(func(shape: StringName) -> bool: return not shape.begins_with("blink_bow"))


## Higher speed snaps into the expression faster.
func express(expression: StringName, strength := 1.0, speed := 8.0) -> void:
	_mood = {}
	_mood_speed = speed
	_mood_age = 0.0
	_mood_name = expression
	var wanted := recipe(expression)
	for shape: StringName in wanted:
		_mood[shape] = wanted[shape] * (1.0 if expression == &"neutral" else strength)


## The face shapes of an expression on this face.
func recipe(expression: StringName) -> Dictionary:
	if expression == &"neutral":
		return resting.duplicate()
	var shapes := {}
	for shape: String in EXPRESSIONS[expression]:
		shapes[StringName(shape)] = EXPRESSIONS[expression][shape]
	if _face.find_blend_shape_by_name(&"brow_inner_L") >= 0:
		for shape: String in FINER.get(expression, {}):
			shapes[StringName(shape)] = FINER[expression][shape]
	return shapes


func mood() -> StringName:
	return _mood_name


## A small nod: "I'm listening."
func nod(size := 1.0) -> void:
	_nod = 0.0
	_nod_size = size


## Silences can be put into a line: seconds to wait before a letter, by its index.
func say(line: String, silences := {}) -> void:
	_line = line
	_set_pace(silences)
	_talk_time = 0.0
	_spoken_index = -1
	spoken = 0
	# People often look away while they find the words, and blink as they begin.
	if randf() < 0.4:
		_look_aside(randf_range(0.35, 0.8))
	_next_blink = minf(_next_blink, 0.1)


## Seconds until the line is over.
func time_left() -> float:
	return _over_at[-1] - _talk_time if is_talking() and _over_at else 0.0


## Nobody talks like a clock: small words are quick, and the last word before a stop is drawn out.
func _set_pace(silences: Dictionary) -> void:
	_over_at.resize(_line.length())
	var clock: float = silences.get(0, 0.0)
	var from := 0
	while from < _line.length():
		var to := from
		while to < _line.length() and not _line[to] in " .,!?-":
			to += 1
		var share := 1.0
		if _line.substr(from, to - from).to_lower() in LIGHT_WORDS:
			share = 0.8
		elif to < _line.length() and _line[to] in ".!?":
			share = 1.25
		for i in range(from, mini(to + 1, _line.length())):
			clock += PAUSES.get(_line[i], share / letters_per_second)
			clock += silences.get(i + 1, 0.0)
			_over_at[i] = clock
		from = to + 1


## The point between the eyes, in world space.
func eye_position() -> Vector3:
	return (_eyes[0].global_position + _eyes[1].global_position) / 2.0


func is_talking() -> bool:
	return not _line.is_empty()


func stop_talking() -> void:
	if is_talking():
		spoken = _line.length()
		_line = ""
		_sound = {}
		finished_talking.emit()


func shape_value(shape: StringName) -> float:
	return _face.get_blend_shape_value(_shapes[shape])


func _update_talking(delta: float) -> void:
	if not is_talking():
		return
	_talk_time += delta
	var index := _over_at.bsearch(_talk_time, false)
	if index >= _line.length():
		stop_talking()
		return
	spoken = index + 1
	if index == _spoken_index:
		return
	_spoken_index = index
	_sound = _sound_at(index)
	var letter := _line[index]
	if letter in ",.!?":
		paused.emit()
		if randf() < 0.3:
			_look_aside(randf_range(0.3, 0.7))
	elif index == 0 or _line[index - 1] == " ":
		_stress = _stress_of(index)
		if _stress > 0.0:
			stressed.emit(_stress)


## The mouth for a letter, minding its neighbours: "sh" is one sound and a last e is silent.
func _sound_at(index: int) -> Dictionary:
	var low := _line.to_lower()
	var letter := low[index]
	if letter in " .,!?-'\"":
		return {}
	var before := low[index - 1] if index > 0 else " "
	var after := low[index + 1] if index + 1 < low.length() else " "
	if SOUNDS.has(before + letter):
		return SOUNDS[before + letter]
	if SOUNDS.has(letter + after):
		return SOUNDS[letter + after]
	if letter == "e" and after in " .,!?" and index > 2 and low[index - 2] != " ":
		return _sound
	return SOUNDS.get(letter, SOUNDS[""])


## Longer words carry the weight, most of all in a line that is called out.
func _stress_of(index: int) -> float:
	var end := index
	while end < _line.length() and not _line[end] in " .,!?":
		end += 1
	var loud := end < _line.length() and _line[end] == "!"
	var strength := clampf((end - index - 3) / 5.0, 0.0, 0.8) + (0.3 if loud else 0.0)
	return minf(strength, 1.0)


func _update_blink(delta: float) -> void:
	_next_blink -= delta
	if auto_blink and _next_blink <= 0.0:
		_next_blink = randf_range(1.6, 4.5) if randf() > 0.15 else 0.28
		_shut_eyes()


func _shut_eyes() -> void:
	var tween := create_tween()
	tween.tween_property(self, "_blink", 1.0, 0.07)
	tween.tween_property(self, "_blink", 0.0, 0.17).set_delay(0.03).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


func _update_shapes(delta: float) -> void:
	var talking := is_talking()
	_mood_age += delta
	_stress = move_toward(_stress, 0.0, delta * 1.5)
	# Nobody holds a face quite still.
	var swell := 1.0 + liveliness * (sin(_clock * 1.3) * 0.05 + sin(_clock * 0.47 + 1.0) * 0.07 - 0.04)
	for shape: StringName in _shapes:
		var goal: float = _mood.get(shape, 0.0) * swell
		var speed := _mood_speed
		# The eyes say it first and the mouth follows.
		if shape.begins_with("brow") or shape.begins_with("squint") or shape.begins_with("wide"):
			speed *= 1.4
			if talking and shape.begins_with("brow_up"):
				goal += _stress * 0.35
		elif _mood_age < 0.08 and _mood_speed < 12.0:
			goal = _now[shape]
		if shape in MOUTH_SHAPES:
			if talking:
				goal = goal * 0.25 + _sound.get(shape, 0.0) * (0.85 + _stress * 0.35)
				# Lips have to meet in time; the jaw is heavy and slower.
				speed = 30.0 if shape == &"lip_press" else (15.0 if shape == &"jaw_open" else 19.0)
		elif talking and (shape.begins_with("smile") or shape.begins_with("frown")):
			goal *= 0.7
		_now[shape] = lerpf(_now[shape], goal, 1.0 - exp(-speed * delta))
		_face.set_blend_shape_value(_shapes[shape], clampf(_now[shape] + manual.get(shape, 0.0), 0.0, 1.0))
	# A shut lid can't also be squinting or wide, or it would push through the eye.
	# The upper lids ride on the eyeballs, so they sink when the eyes look down.
	var lowered := clampf(_eyes[0].rotation_degrees.x / 14.0, 0.0, 1.0) * 0.32
	for side: String in ["L", "R"]:
		var shut := maxf(maxf(shape_value("blink_" + side), _blink), lowered)
		if _shapes.has(StringName("blink_bow_" + side)):
			_face.set_blend_shape_value(_shapes[StringName("blink_bow_" + side)], 4.0 * shut * (1.0 - shut))
		_face.set_blend_shape_value(_shapes[StringName("blink_" + side)], shut)
		for lid: String in ["squint_", "wide_"]:
			var index: int = _shapes[StringName(lid + side)]
			_face.set_blend_shape_value(index, _face.get_blend_shape_value(index) * (1.0 - shut))


func _update_head(delta: float) -> void:
	var goal: Vector3 = _mood.get(&"tilt", Vector3.ZERO)
	goal += Vector3(sin(_clock * 0.9), sin(_clock * 0.53) * 1.4, sin(_clock * 0.7) * 0.8)
	if is_talking():
		goal += Vector3(_stress * 7.0 + _now[&"jaw_open"] * -2.5, sin(_clock * 1.7) * 2.5,
			sin(_clock * 2.3) * 1.8)
	_nod = minf(_nod + delta / 0.55, 1.0)
	goal.x += sin(_nod * TAU) * (1.0 - _nod) * 9.0 * _nod_size
	goal += Vector3(-_glance.y, _glance.x, 0.0) * 0.35
	if has_look_target and max_head_turn_degrees > 0.0:
		var rest := (_head.get_parent() as Node3D).global_transform * Transform3D(_head_rest, _head.position)
		var aim := (rest.affine_inverse() * look_target - _eyes[0].position).normalized()
		var limit := max_head_turn_degrees
		# Not quite all the way: the eyes do the rest.
		goal += Vector3(clampf(-rad_to_deg(asin(aim.y)) * 0.7, -14.0, 20.0),
			clampf(rad_to_deg(atan2(aim.x, aim.z)) * 0.8, -limit, limit), 0.0)
	# The head has weight: it starts gently, swings through and settles.
	var steps := ceili(delta * 60.0)
	for i in steps:
		var dt := delta / steps
		_tilt_speed += ((goal - _tilt) * HEAD_PULL * HEAD_PULL - _tilt_speed * 2.0 * HEAD_PULL) * dt
		_tilt += _tilt_speed * dt
	_head.basis = _head_rest * Basis.from_euler(_tilt * PI / 180.0)


## Looks past the other person for a moment.
func _look_aside(seconds: float) -> void:
	if liveliness <= 0.0:
		return
	var down := _mood_name in [&"sad", &"worried"]
	_glance = Vector2(randf_range(8.0, 15.0) * (1.0 if randf() < 0.5 else -1.0), randf_range(-9.0, -5.0) if down else randf_range(-3.0, 6.0))
	_glance_left = seconds


func _update_eyes(delta: float) -> void:
	_glance_left -= delta
	if _glance_left <= 0.0:
		_glance = Vector2.ZERO
	_next_dart -= delta
	if _next_dart <= 0.0:
		_next_dart = randf_range(0.5, 2.2)
		if has_look_target:
			# From one eye of the other to the other eye, and now and then the mouth.
			_dart = [Vector2(-1.6, 0.0), Vector2(1.6, 0.0), Vector2(0.0, -2.6)][randi() % 3]
		else:
			_dart = Vector2(randf_range(-2.5, 2.5), randf_range(-1.5, 1.5))
			if randf() < 0.2:
				_look_aside(randf_range(0.6, 1.6))
		_dart *= liveliness
	for eye in _eyes:
		var turn := _dart + _glance
		if has_look_target:
			var aim := (_head.global_transform.affine_inverse() * look_target - eye.position).normalized()
			turn += Vector2(rad_to_deg(atan2(aim.x, aim.z)), rad_to_deg(asin(aim.y)))
		var limit := max_eye_turn_degrees
		turn = turn.clamp(Vector2(-limit, -limit * 0.6), Vector2(limit, limit * 0.6))
		var goal := Vector3(-turn.y, turn.x, 0.0)
		# Eyes jump rather than glide.
		eye.rotation_degrees = eye.rotation_degrees.lerp(goal, 1.0 - exp(-32.0 * delta))
