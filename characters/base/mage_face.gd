class_name MageFace
extends Node
## Brings a mage's face to life: expressions, talking, blinking and looking around. Works on any
## model with the same face shapes, a HeadPivot, and eyeballs that point along +Z.

signal finished_talking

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

## Mouth shapes for sounds, by letter.
const SOUNDS := {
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

@export var model: Node3D
@export var letters_per_second := 14.0
@export var auto_blink := true
## Face shapes this mage never quite loses: what their face does when it is doing nothing.
@export var resting: Dictionary[StringName, float] = {}
@export_range(0.0, 45.0) var max_eye_turn_degrees := 24.0
## How far the head turns after what the eyes look at. 0 leaves it to the eyes.
@export_range(0.0, 80.0) var max_head_turn_degrees := 0.0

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
var _tilt := Vector3.ZERO
var _line := ""
var _talk_time := 0.0
var _sound := {}
var _blink := 0.0
var _next_blink := 1.5
var _dart := Vector2.ZERO
var _next_dart := 1.0
var _clock := 0.0
var _head_rest := Basis()

@onready var _face: MeshInstance3D = model.find_child("FaceMesh")
@onready var _head: Node3D = model.find_child("HeadPivot")
@onready var _eyes: Array[Node3D] = [model.find_child("EyeballL"), model.find_child("EyeballR")]


func _ready() -> void:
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
	return _shapes.keys()


## Higher speed snaps into the expression faster.
func express(expression: StringName, strength := 1.0, speed := 8.0) -> void:
	_mood = {}
	_mood_speed = speed
	if expression == &"neutral":
		_mood = resting.duplicate()
	for shape: String in EXPRESSIONS[expression]:
		_mood[StringName(shape)] = EXPRESSIONS[expression][shape] * strength


func say(line: String) -> void:
	_line = line
	_talk_time = 0.0
	spoken = 0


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
	# Pauses are spent as extra letters, so the text and the mouth stay together.
	var budget := _talk_time * letters_per_second
	var index := 0
	while index < _line.length():
		budget -= _cost(_line[index])
		if budget < 0.0:
			break
		index += 1
	if index >= _line.length():
		stop_talking()
		return
	spoken = index + 1
	var letter := _line[index].to_lower()
	if letter in " .,!?-'\"":
		_sound = {}
	else:
		_sound = SOUNDS.get(letter, SOUNDS[""])


func _cost(letter: String) -> float:
	if letter in ".!?":
		return 5.0
	return 3.0 if letter in ",-" else 1.0


func _update_blink(delta: float) -> void:
	_next_blink -= delta
	if auto_blink and _next_blink <= 0.0:
		_next_blink = randf_range(1.6, 4.5) if randf() > 0.15 else 0.28
		var tween := create_tween()
		tween.tween_property(self, "_blink", 1.0, 0.06)
		tween.tween_property(self, "_blink", 0.0, 0.13).set_delay(0.03)


func _update_shapes(delta: float) -> void:
	var talking := is_talking()
	for shape: StringName in _shapes:
		var goal: float = _mood.get(shape, 0.0)
		var speed := _mood_speed
		if shape in MOUTH_SHAPES:
			if talking:
				goal = goal * 0.25 + _sound.get(shape, 0.0)
				speed = 22.0
		elif talking and (shape.begins_with("smile") or shape.begins_with("frown")):
			goal *= 0.7
		_now[shape] = lerpf(_now[shape], goal, 1.0 - exp(-speed * delta))
		_face.set_blend_shape_value(_shapes[shape], clampf(_now[shape] + manual.get(shape, 0.0), 0.0, 1.0))
	# A shut lid can't also be squinting or wide, or it would push through the eye.
	for side: String in ["L", "R"]:
		var shut := maxf(shape_value("blink_" + side), _blink)
		_face.set_blend_shape_value(_shapes[StringName("blink_" + side)], shut)
		for lid: String in ["squint_", "wide_"]:
			var index: int = _shapes[StringName(lid + side)]
			_face.set_blend_shape_value(index, _face.get_blend_shape_value(index) * (1.0 - shut))


func _update_head(delta: float) -> void:
	var goal: Vector3 = _mood.get(&"tilt", Vector3.ZERO)
	goal += Vector3(sin(_clock * 0.9), sin(_clock * 0.53) * 1.4, sin(_clock * 0.7) * 0.8)
	if is_talking():
		goal += Vector3(sin(_clock * 7.1) * 1.6 + _now[&"jaw_open"] * -2.5, sin(_clock * 2.3) * 3.0,
			sin(_clock * 3.1) * 1.5)
	if has_look_target and max_head_turn_degrees > 0.0:
		var rest := (_head.get_parent() as Node3D).global_transform * Transform3D(_head_rest, _head.position)
		var aim := (rest.affine_inverse() * look_target - _eyes[0].position).normalized()
		var limit := max_head_turn_degrees
		# Not quite all the way: the eyes do the rest.
		goal += Vector3(clampf(-rad_to_deg(asin(aim.y)) * 0.7, -14.0, 20.0),
			clampf(rad_to_deg(atan2(aim.x, aim.z)) * 0.8, -limit, limit), 0.0)
	_tilt = _tilt.lerp(goal, 1.0 - exp(-6.0 * delta))
	_head.basis = _head_rest * Basis.from_euler(_tilt * PI / 180.0)


func _update_eyes(delta: float) -> void:
	_next_dart -= delta
	if _next_dart <= 0.0:
		_next_dart = randf_range(0.5, 2.2)
		_dart = Vector2(randf_range(-2.5, 2.5), randf_range(-1.5, 1.5))
	for eye in _eyes:
		var turn := _dart
		if has_look_target:
			var aim := (_head.global_transform.affine_inverse() * look_target - eye.position).normalized()
			turn += Vector2(rad_to_deg(atan2(aim.x, aim.z)), rad_to_deg(asin(aim.y)))
		var limit := max_eye_turn_degrees
		turn = turn.clamp(Vector2(-limit, -limit * 0.6), Vector2(limit, limit * 0.6))
		var goal := Vector3(-turn.y, turn.x, 0.0)
		eye.rotation_degrees = eye.rotation_degrees.lerp(goal, 1.0 - exp(-24.0 * delta))
