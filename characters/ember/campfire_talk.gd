extends Node3D
## Ember talking by a campfire, to judge expressions in a real shot. Run this scene with F6.
## Space, click or the jump button moves on. The first press finishes the current line.

## Each line: expression, words, and which camera.
const LINES := [
	[&"surprised", "Oh! I didn't hear you coming.", "Close"],
	[&"cocky", "That web, up there? Easy. Watch and learn.", "Close"],
	[&"worried", "Okay, so... I may have burned a bit more than the web.", "Side"],
	[&"laughing", "Nobody got hurt! Mostly.", "Close"],
	[&"angry", "And don't you dare tell Thicket about the flowers.", "Close"],
	[&"sad", "I really did try to be careful this time.", "Side"],
	[&"thinking", "Maybe if I used a smaller fire...", "Wide"],
	[&"happy", "Right! Where's the next one?", "Close"],
]

var _index := -1

@onready var _face: MageFace = $Ember/Face
@onready var _words: Label = %Words


func _ready() -> void:
	_face.has_look_target = true
	# The flame goes where the hand goes.
	MageAnimator.hold($Ember/PalmFlame, $Ember, "hand_L")
	BodyLanguage.give_to($Ember, ["R"])
	_next()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	_face.look_target = camera.global_position
	if LINES[_index][0] in [&"thinking", &"sad"]: # Looks away.
		_face.look_target += Vector3(-1.2, -0.7 if LINES[_index][0] == &"sad" else 0.7, 0)
	_words.visible_characters = _face.spoken if _face.is_talking() else -1


func _unhandled_input(event: InputEvent) -> void:
	var clicked: bool = event is InputEventMouseButton and event.pressed \
		and event.button_index == MOUSE_BUTTON_LEFT
	if clicked or event.is_action_pressed("jump"):
		if _face.is_talking():
			_face.stop_talking()
		else:
			_next()


func _next() -> void:
	_index = (_index + 1) % LINES.size()
	var line: Array = LINES[_index]
	_face.express(line[0])
	_face.say(line[1])
	_words.text = line[1]
	_words.visible_characters = 0
	get_node("Cameras/" + line[2]).make_current()
