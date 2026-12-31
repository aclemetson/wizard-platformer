class_name Talk
extends Node
## Acts out a conversation written in a plain text file. Each line of the file is one line of talk:
##
##     Ember (cocky): Easy. Watch and learn.
##     Aria (worried, Wide): Please don't.
##
## The brackets are optional and hold an expression from MageFace, a camera from under Cameras, or
## both. Without a camera, the shot is a close one of whoever speaks. Lines starting with # are notes.
## Mages without their staff (EmptyHanded) talk with their hands. What they do suits the mood, or put
## a gesture from HandLanguage where it should happen:
##
##     Ember (cocky): I put out the [shrug] curtain. Ask [point Aria] her. A toast! [toast all]
##
## A name after the gesture is who it is meant for, and "all" has everyone do it.
##
## Space, click or the jump button moves on. The first press finishes the current line.

signal finished

## How far the cast turn their heads to look at each other.
const HEAD_TURN := 48.0
## How a listener's face answers the speaker's, and how strongly.
const REACTIONS := {
	&"happy": [&"happy", 0.45], &"laughing": [&"happy", 0.8], &"cocky": [&"thinking", 0.45],
	&"angry": [&"worried", 0.5], &"worried": [&"worried", 0.4], &"sad": [&"worried", 0.55],
	&"surprised": [&"surprised", 0.35], &"thinking": [&"thinking", 0.35],
}

@export_file("*.txt") var script_file := ""
## Holds a mage's model for each speaker, named like in the script.
@export var cast: Node3D
@export var cameras: Node3D
@export var name_colors: Dictionary[StringName, Color] = {}
@export var lens: CameraAttributes
@export var starts_over := false
## Hands that hold something and shouldn't gesture: "L", "R" or both, for each name.
@export var busy_hands: Dictionary[StringName, Array] = {}
## A round table for hands to rest on, and who drinks from which mug.
@export var table: Node3D
@export var mugs: Dictionary[StringName, NodePath] = {}
## Where each mage's hands like to rest, as [left, right] poses from HandLanguage to change between.
@export var habits: Dictionary[StringName, Array] = {}

var lines: Array[Dictionary] = []
## What is wrong with the script, in words.
var problems: Array[String] = []
var index := -1
var speaker: MageFace

var _faces: Dictionary[StringName, MageFace] = {}
var _hands: Dictionary[StringName, HandLanguage] = {}
var _next_mark := 0
var _listener: MageFace
var _shot := Camera3D.new()

@onready var _panel: Control = %Panel
@onready var _name: Label = %Name
@onready var _words: Label = %Words


func _ready() -> void:
	_shot.fov = 34.0
	_shot.near = 0.05
	_shot.attributes = lens
	add_child(_shot)
	for actor in cast.get_children():
		var face: MageFace = actor.get_node("Face")
		face.max_head_turn_degrees = HEAD_TURN
		face.has_look_target = true
		_faces[actor.name] = face
		var body := BodyLanguage.give_to(actor, busy_hands.get(actor.name, [] as Array[String]))
		if body.hands:
			_hands[actor.name] = body.hands
			_seat(body.hands, actor.name)
		face.paused.connect(_on_paused.bind(face))
		_hold_lights(actor)
	read(FileAccess.get_file_as_string(script_file))
	for problem in problems:
		push_error("%s: %s" % [script_file, problem])
	_panel.hide()
	# The cast has to be sitting down before a shot can be aimed at them.
	for i in 3:
		await get_tree().process_frame
	_panel.show()
	next()


func _seat(hands: HandLanguage, who: StringName) -> void:
	if table:
		var box := AABB()
		for mesh: MeshInstance3D in table.find_children("*", "MeshInstance3D", true, false):
			var part := mesh.global_transform * mesh.get_aabb()
			box = box.merge(part) if box.size else part
		hands.table_top = Vector3(box.get_center().x, box.end.y, box.get_center().z)
		hands.table_radius = minf(box.size.x, box.size.z) / 2.0
	if mugs.has(who):
		hands.give_mug(get_node(mugs[who]))
	if habits.has(who):
		hands.set_habits(habits[who])


## What burns or glows in a hand or a lantern goes where that goes.
func _hold_lights(actor: Node3D) -> void:
	var skeleton: Skeleton3D = actor.find_child("Skeleton3D")
	for thing in actor.get_children():
		if not thing is Node3D or thing.name == "Model":
			continue
		var nearest := "hand_L"
		var lantern := skeleton.find_bone("lantern")
		if lantern >= 0:
			var from_bone := func(bone: int) -> float:
				return (skeleton.global_transform * skeleton.get_bone_global_rest(bone)).origin.distance_to(thing.global_position)
			if from_bone.call(lantern) < from_bone.call(skeleton.find_bone("hand_L")):
				nearest = "lantern"
		MageAnimator.hold(thing, actor, nearest)


func read(text: String) -> void:
	lines.clear()
	problems.clear()
	var pattern := RegEx.create_from_string("^(\\w+)\\s*(?:\\(([^)]*)\\))?\\s*:\\s*(.+)$")
	var number := 0
	for row in text.split("\n"):
		number += 1
		row = row.strip_edges()
		if row.is_empty() or row.begins_with("#"):
			continue
		var found := pattern.search(row)
		if not found:
			problems.append("line %d should look like \"Name (expression): words\"" % number)
			continue
		var line := {who = StringName(found.get_string(1)), face = &"neutral", camera = "", words = "", marks = []}
		if not _faces.has(line.who):
			problems.append("line %d: nobody here is called %s" % [number, line.who])
			continue
		for word in found.get_string(2).split(",", false):
			word = word.strip_edges()
			if MageFace.EXPRESSIONS.has(StringName(word.to_lower())):
				line.face = StringName(word.to_lower())
			elif cameras and cameras.has_node(word):
				line.camera = word
			else:
				problems.append("line %d: \"%s\" is not an expression or a camera" % [number, word])
		_read_words(line, found.get_string(3), number)
		lines.append(line)


## Takes the [gestures] out of the words and remembers how far in each one comes.
func _read_words(line: Dictionary, text: String, number: int) -> void:
	var rest := text
	while true:
		var from := rest.find("[")
		var to := rest.find("]", from)
		if from < 0 or to < 0:
			break
		var gesture := rest.substr(from + 1, to - from - 1).strip_edges()
		var whom := StringName(gesture.get_slice(" ", 1)) if " " in gesture else &""
		gesture = gesture.get_slice(" ", 0).to_lower()
		if not HandLanguage.GESTURES.has(StringName(gesture)):
			problems.append("line %d: \"%s\" is not a gesture" % [number, gesture])
		elif whom and whom != &"all" and not _faces.has(whom):
			problems.append("line %d: nobody here is called %s" % [number, whom])
		else:
			line.marks.append([from, StringName(gesture), whom])
		rest = rest.left(from) + rest.substr(to + 1).strip_edges(true, false)
	line.words = rest


func next() -> void:
	index += 1
	if index >= lines.size():
		if not starts_over or lines.is_empty():
			index = lines.size()
			_panel.hide()
			finished.emit()
			return
		index = 0
	var line := lines[index]
	var face: MageFace = _faces[line.who]
	if face != speaker:
		_listener = speaker if speaker else _next_other(line.who)
		speaker = face
	_next_mark = 0
	for hands: HandLanguage in _hands.values():
		hands.settle()
	if _hands.has(line.who) and line.marks:
		_hands[line.who].keep_still()
	speaker.express(line.face)
	speaker.say(line.words)
	for other: MageFace in _faces.values():
		if other != speaker:
			_react(other, line.face)
	_name.text = line.who
	_name.add_theme_color_override("font_color", name_colors.get(line.who, Color.WHITE))
	_words.text = line.words
	_words.visible_characters = 0
	if line.camera:
		(cameras.get_node(NodePath(line.camera)) as Camera3D).make_current()
	else:
		_frame(cast.get_node(NodePath(line.who)))


func _process(_delta: float) -> void:
	if not speaker:
		return
	for face: MageFace in _faces.values():
		var other := _listener if face == speaker else speaker
		if other:
			face.look_target = other.eye_position()
	for who in _hands:
		_hands[who].aim = _faces[who].look_target
	_do_gestures()
	_words.visible_characters = speaker.spoken if speaker.is_talking() else -1


func _do_gestures() -> void:
	if index < 0 or index >= lines.size() or not _hands.has(lines[index].who) or not speaker.is_talking():
		return
	var marks: Array = lines[index].marks
	# A hand sets off just before the word it goes with.
	while _next_mark < marks.size() and speaker.spoken >= marks[_next_mark][0] - 3:
		var mark: Array = marks[_next_mark]
		_next_mark += 1
		if _faces.has(mark[2]):
			_listener = _faces[mark[2]]
			_hands[lines[index].who].aim = _listener.eye_position()
		_hands[lines[index].who].gesture(mark[1])
		if mark[2] == &"all":
			for who in _hands:
				if who != lines[index].who:
					_join_in(_hands[who], mark[1])


func _join_in(hands: HandLanguage, gesture: StringName) -> void:
	var said := index
	await get_tree().create_timer(randf_range(0.25, 0.8)).timeout
	if index == said:
		hands.gesture(gesture)


func _unhandled_input(event: InputEvent) -> void:
	var clicked: bool = event is InputEventMouseButton and event.pressed \
		and event.button_index == MOUSE_BUTTON_LEFT
	if not (clicked or event.is_action_pressed("jump")) or not speaker or index >= lines.size():
		return
	if speaker.is_talking():
		speaker.stop_talking()
	else:
		next()


## Everyone who listens shows it, each in their own time.
func _react(listener: MageFace, mood: StringName) -> void:
	var said := index
	await get_tree().create_timer(randf_range(0.35, 0.9)).timeout
	if index != said or listener == speaker:
		return
	if REACTIONS.has(mood):
		listener.express(REACTIONS[mood][0], REACTIONS[mood][1], 4.0)
	else:
		listener.express(&"neutral", 1.0, 4.0)


func _on_paused(face: MageFace) -> void:
	if face == speaker and _listener and randf() < 0.4:
		_listener.nod(randf_range(0.5, 1.0))


func _next_other(who: StringName) -> MageFace:
	for line in lines.slice(index):
		if line.who != who:
			return _faces[line.who]
	return null


## A close shot from the side the speaker is looking towards.
func _frame(actor: Node3D) -> void:
	var eyes := speaker.eye_position()
	var ahead := actor.global_basis.z.normalized()
	var side := 1.0
	if _listener and ahead.cross(_listener.eye_position() - eyes).y < 0.0:
		side = -1.0
	_shot.global_position = eyes + ahead.rotated(Vector3.UP, 0.34 * side) * 1.85 + Vector3.UP * 0.08
	# Low enough to see what the hands are doing.
	_shot.look_at(eyes - Vector3.UP * (0.20 if _hands.has(actor.name) else 0.07))
	_shot.make_current()
