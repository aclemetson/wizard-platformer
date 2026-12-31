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
## A name after the gesture is who it is meant for, and "all" has everyone do it. Other marks:
##
##     [beat]  [pause 1.2]        a short silence, or one of so many seconds
##     [look Aria]  [look mug]    turns to somebody, or down at their drink
##     [cut Mortis]  [cut Wide]   shows somebody listening, or what a camera sees
##     [Mortis worried]           somebody else's face, gesture or look: [Mortis look Ember]
##
## With `plays_itself` on, it is a cutscene: the lines follow each other in their own time. These go
## in the brackets before the colon, beside the expression:
##
##     close, medium              how near the speaker is
##     over Aria, two Aria        past somebody's shoulder, or both of them
##     on Aria                    shows somebody else while the line is said
##     stay                       keeps the picture there is
##     push                       the camera moves in
##     after 1.2                  the silence before the line, in seconds
##     cuts in                    starts before the last speaker is done
##
## A line without words is a silent moment: `Aria (worried, close, for 1.5)`, or for all of them
## `Everyone (laughing, Wide, for 2): [Thicket sip] [pause 0.5] [Ember look Aria]`.
##
## Without `plays_itself`, space, click or the jump button moves on, and the first press finishes the
## current line. A cutscene is skipped by holding the button.

signal finished

## How far the cast turn their heads to look at each other.
const HEAD_TURN := 48.0
## How a listener's face answers the speaker's, and how strongly.
const REACTIONS := {
	&"happy": [&"happy", 0.45], &"laughing": [&"happy", 0.8], &"cocky": [&"thinking", 0.45],
	&"angry": [&"worried", 0.5], &"worried": [&"worried", 0.4], &"sad": [&"worried", 0.55],
	&"surprised": [&"surprised", 0.35], &"thinking": [&"thinking", 0.35],
}
## How long a silent moment lasts when the script doesn't say, and how long a beat is.
const MOMENT := 1.4
const BEAT := 0.55
## How long before the end of a line somebody may cut in, and before their own line they draw breath.
const CUT_IN := 0.4
const DRAW_BREATH := 0.38
## Seconds the button has to be held to skip a cutscene.
const SKIP_HOLD := 0.9
const EVERYONE := &"Everyone"

@export_file("*.txt") var script_file := ""
## Holds a mage's model for each speaker, named like in the script.
@export var cast: Node3D
## The first one is the master: every shot is taken from its side of the people talking.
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
## A cutscene that needs nobody to click.
@export var plays_itself := false
## How fast each of them talks, in letters per second.
@export var pace: Dictionary[StringName, float] = {}

var lines: Array[Dictionary] = []
## What is wrong with the script, in words.
var problems: Array[String] = []
var index := -1
var speaker: MageFace

var _faces: Dictionary[StringName, MageFace] = {}
var _hands: Dictionary[StringName, HandLanguage] = {}
var _bodies: Dictionary[StringName, BodyLanguage] = {}
var _next_mark := 0
var _listener: MageFace
var _shot := TalkCamera.new()
## Whom each of them watches, and where they glance for a moment, as [a MageFace or a place, seconds].
var _watched: Dictionary[StringName, MageFace] = {}
var _glances: Dictionary[StringName, Array] = {}
var _until_glance: Dictionary[StringName, float] = {}
## What happens a moment from now, as [seconds, what].
var _soon: Array = []
var _line_clock := 0.0
var _silence := 0.0
var _prepared := false
## The last line the camera was pointed for.
var _filmed := -1
var _until_sip := 5.0
var _skip_held := 0.0
var _playing := false

@onready var _panel: Control = %Panel
@onready var _name: Label = %Name
@onready var _words: Label = %Words
@onready var _subtitles: Subtitles = $Subtitles


func _ready() -> void:
	_shot.attributes = lens.duplicate() if lens else null
	add_child(_shot)
	for actor in cast.get_children():
		var face: MageFace = actor.get_node("Face")
		face.max_head_turn_degrees = HEAD_TURN
		face.has_look_target = true
		face.letters_per_second = pace.get(actor.name, face.letters_per_second)
		_faces[actor.name] = face
		_shot.faces.append(face)
		_until_glance[actor.name] = randf_range(1.5, 5.0)
		var body := BodyLanguage.give_to(actor, busy_hands.get(actor.name, [] as Array[String]))
		_bodies[actor.name] = body
		if body.hands:
			_hands[actor.name] = body.hands
			_seat(body.hands, actor.name)
		face.paused.connect(_on_paused.bind(face))
		_hold_lights(actor)
	read(FileAccess.get_file_as_string(script_file))
	for problem in problems:
		push_error("%s: %s" % [script_file, problem])
	if cameras and cameras.get_child_count():
		_shot.master = (cameras.get_child(0) as Camera3D).global_position
	_panel.hide()
	_subtitles.visible = plays_itself
	# The cast has to be sitting down before a shot can be aimed at them.
	for i in 3:
		await get_tree().process_frame
	if plays_itself:
		play()
	else:
		_panel.show()
		next()


## Runs the whole conversation from the start, by itself.
func play() -> void:
	if lines.is_empty():
		return
	index = -1
	speaker = null
	_listener = null
	_filmed = -1
	_skip_held = 0.0
	_soon.clear()
	_playing = true
	_subtitles.open(1.6)
	next()


## Fades out, at the end or when somebody has seen enough.
func end(seconds := 1.4) -> void:
	_playing = false
	_soon.clear()
	index = lines.size()
	for face: MageFace in _faces.values():
		face.stop_talking()
	await _subtitles.close(seconds)
	finished.emit()
	if starts_over:
		play()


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
	var pattern := RegEx.create_from_string("^(\\w+)\\s*(?:\\(([^)]*)\\))?\\s*(?::\\s*(.*))?$")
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
		var line := {who = StringName(found.get_string(1)), face = &"neutral", camera = "", words = "", marks = [],
			silences = {}, shot = [], pushes = false, gap = -1.0, hold = 0.0, cuts_in = false, has_face = false}
		if not _faces.has(line.who) and line.who != EVERYONE:
			problems.append("line %d: nobody here is called %s" % [number, line.who])
			continue
		for word in found.get_string(2).split(",", false):
			word = word.strip_edges()
			if MageFace.EXPRESSIONS.has(StringName(word.to_lower())):
				line.face = StringName(word.to_lower())
				line.has_face = true
			elif cameras and cameras.has_node(word):
				line.camera = word
			elif not _read_direction(line, word.get_slice(" ", 0).to_lower(), word.get_slice(" ", 1)):
				problems.append("line %d: \"%s\" is not an expression or a camera" % [number, word])
		_read_words(line, found.get_string(3), number)
		if line.words and line.who == EVERYONE:
			problems.append("line %d: Everyone can only be silent" % number)
			continue
		if line.words.is_empty() and line.hold == 0.0:
			line.hold = MOMENT
		lines.append(line)


## A word in the brackets that says how a line is filmed or timed. Returns whether it is one.
func _read_direction(line: Dictionary, what: String, more: String) -> bool:
	match what:
		"close", "medium", "stay":
			line.shot = [StringName(what), &""]
		"over", "two", "on":
			line.shot = [StringName(what), StringName(more)]
			return _faces.has(StringName(more))
		"push":
			line.pushes = true
		"after":
			line.gap = more.to_float()
			return more.is_valid_float()
		"for":
			line.hold = more.to_float()
			return more.is_valid_float()
		"cuts":
			line.cuts_in = true
			return more == "in"
		_:
			return false
	return true


## Takes the [marks] out of the words. Each one is remembered as [where, what, whom], and with who
## does it when that isn't the speaker. Where is a letter, or milliseconds in a silent line.
func _read_words(line: Dictionary, text: String, number: int) -> void:
	var rest := text.strip_edges()
	var silent := RegEx.create_from_string("\\[[^\\]]*\\]").sub(rest, "", true).strip_edges().is_empty()
	var waited := 0.0
	while true:
		var from := rest.find("[")
		var to := rest.find("]", from)
		if from < 0 or to < 0:
			break
		var said := Array(rest.substr(from + 1, to - from - 1).split(" ", false))
		rest = rest.left(from) + rest.substr(to + 1).strip_edges(true, false)
		var doer := &""
		if said.size() > 1 and _faces.has(StringName(said[0])):
			doer = StringName(said.pop_front())
		var what := StringName(said[0].to_lower()) if said else &""
		var whom := StringName(said[1]) if said.size() > 1 else &""
		if what == &"beat" or what == &"pause":
			var seconds := BEAT if what == &"beat" else String(whom).to_float()
			waited += seconds
			line.silences[from] = line.silences.get(from, 0.0) + seconds
			continue
		var is_shot: bool = what == &"cut" and cameras and cameras.has_node(NodePath(whom))
		if not (HandLanguage.GESTURES.has(what) or what == &"look" or what == &"cut" or (doer and MageFace.EXPRESSIONS.has(what))):
			problems.append("line %d: \"%s\" is not a gesture" % [number, what])
		elif whom and not whom in [&"all", &"mug"] and not _faces.has(whom) and not is_shot:
			problems.append("line %d: nobody here is called %s" % [number, whom])
		else:
			var mark := [roundi(waited * 1000.0) if silent else from, what, whom]
			if doer:
				mark.append(doer)
			line.marks.append(mark)
	line.words = rest
	if silent:
		line.silences.clear()


func next() -> void:
	index = _after(index)
	if index >= lines.size():
		if plays_itself:
			end()
			return
		if not starts_over or lines.is_empty():
			index = lines.size()
			_panel.hide()
			finished.emit()
			return
		index = _after(-1)
		_filmed = -1
	var line := lines[index]
	_next_mark = 0
	_line_clock = 0.0
	_silence = 0.0
	_prepared = false
	if line.words:
		_speak(line)
	else:
		_be_silent(line)
	# Somebody who cuts in is heard before they are seen.
	if plays_itself and line.cuts_in:
		_later(CUT_IN * 0.8, _film.bind(index))
	else:
		_film(index)


## The line that comes after one. Nobody wants to click through a silence.
func _after(which: int) -> int:
	which += 1
	while not plays_itself and which < lines.size() and lines[which].words.is_empty():
		which += 1
	return which


func _speak(line: Dictionary) -> void:
	var face: MageFace = _faces[line.who]
	if face != speaker:
		_listener = speaker if speaker else _next_other(line.who)
		if speaker and _hands.has(_name_of(speaker)):
			_hands[_name_of(speaker)].settle()
		speaker = face
	if line.shot and line.shot[1] and _faces[line.shot[1]] != speaker:
		_listener = _faces[line.shot[1]]
	if _hands.has(line.who):
		_hands[line.who].settle()
		if line.marks.any(func(mark: Array) -> bool: return mark.size() == 3 and HandLanguage.GESTURES.has(mark[1])):
			_hands[line.who].keep_still()
	speaker.express(line.face)
	speaker.say(line.words, line.silences)
	_glances.erase(line.who)
	if _listener:
		_watched[line.who] = _listener
	for who: StringName in _faces:
		if who == line.who:
			_bodies[who].interest = 0.9
			continue
		# Whoever is spoken to turns first, and the others in their own time.
		var spoken_to := _faces[who] == _listener
		_later(randf_range(0.1, 0.25) if spoken_to else randf_range(0.25, 0.9), _watch.bind(who, speaker))
		_bodies[who].interest = randf_range(0.2, 0.6) if spoken_to else randf_range(-0.4, 0.3)
		_react(_faces[who], line.face)
	var color: Color = name_colors.get(line.who, Color.WHITE)
	_name.text = line.who
	_name.add_theme_color_override("font_color", color)
	_words.text = line.words
	_words.visible_characters = 0
	_subtitles.say(line.who, color, line.words, line.silences)


func _be_silent(line: Dictionary) -> void:
	_subtitles.clear()
	if not line.has_face:
		return
	if line.who != EVERYONE:
		_faces[line.who].express(line.face, 1.0, 5.0)
		return
	for face: MageFace in _faces.values():
		_later(randf_range(0.0, 0.45), face.express.bind(line.face, randf_range(0.75, 1.0), 6.0))


func _process(delta: float) -> void:
	_do_soon(delta)
	if plays_itself:
		_check_skip(delta)
	if _playing:
		_keep_time(delta)
	if index < 0:
		return
	_line_clock += delta
	for who: StringName in _faces:
		_look_around(who, delta)
	if index < lines.size():
		_do_marks()
	if speaker:
		_words.visible_characters = speaker.spoken if speaker.is_talking() else -1
		_subtitles.follow(speaker.spoken)


## Decides when the next line comes.
func _keep_time(delta: float) -> void:
	var line := lines[index]
	var coming: Dictionary = lines[index + 1] if index + 1 < lines.size() else {}
	var goes_on: bool = speaker.is_talking() if line.words else _line_clock < line.hold
	if coming and coming.cuts_in and line.words and goes_on and speaker.time_left() < CUT_IN:
		next()
		return
	if goes_on:
		return
	_silence += delta
	var gap := _gap_before(line, coming)
	if not _prepared and coming and _silence >= gap - DRAW_BREATH:
		_prepared = true
		_prepare(coming, minf(gap, DRAW_BREATH) - 0.14)
	if _silence >= gap:
		next()
	elif _silence > 1.0:
		_subtitles.clear()


## The silence before a line, when the script doesn't say: an answer comes quickly, a new thought or
## a laugh takes a moment.
func _gap_before(line: Dictionary, coming: Dictionary) -> float:
	if coming.is_empty():
		return 0.9
	if coming.gap >= 0.0:
		return coming.gap
	if coming.words.is_empty():
		return 0.12
	if line.words.is_empty():
		return 0.2
	if line.words.ends_with("?"):
		return 0.32
	return 0.62 if line.face == &"laughing" or line.who == coming.who else 0.42


## Somebody is about to speak: they breathe in, look up and are seen a moment before.
func _prepare(coming: Dictionary, seen_after: float) -> void:
	if coming.words:
		var face: MageFace = _faces[coming.who]
		_bodies[coming.who].take_breath()
		_glances.erase(coming.who)
		if speaker and speaker != face:
			_watched[coming.who] = speaker
		face.express(coming.face, 0.6, 6.0)
	_later(maxf(seen_after, 0.0), _film.bind(index + 1))


func _later(seconds: float, what: Callable) -> void:
	_soon.append([seconds, what])


func _do_soon(delta: float) -> void:
	var due: Array = []
	for entry: Array in _soon:
		entry[0] -= delta
		if entry[0] <= 0.0:
			due.append(entry)
	for entry: Array in due:
		_soon.erase(entry)
	for entry: Array in due:
		(entry[1] as Callable).call()


func _watch(who: StringName, face: MageFace) -> void:
	if face != _faces[who]:
		_watched[who] = face


func _glance(who: StringName, at: Variant, seconds: float) -> void:
	if at is MageFace and at == _faces[who] or _turns_away(who, at):
		return
	_glances[who] = [at, seconds]


## Whoever is filmed doesn't look round so far that we only see the back of their head.
func _turns_away(who: StringName, at: Variant) -> bool:
	if not plays_itself or _shot.subject != _faces[who]:
		return false
	var eyes := _faces[who].eye_position()
	var way: Vector3 = (at.eye_position() if at is MageFace else at) - eyes
	var to_us := _shot.global_position - eyes
	return absf(Vector2(way.x, way.z).angle_to(Vector2(to_us.x, to_us.z))) > 1.2


## Where somebody looks. Nobody stares: listeners check each other's faces or their drink, and a
## speaker takes in the whole table.
func _look_around(who: StringName, delta: float) -> void:
	var face := _faces[who]
	_until_glance[who] -= delta
	if _until_glance[who] <= 0.0:
		var speaks := face == speaker and speaker.is_talking()
		_until_glance[who] = randf_range(2.0, 3.8) if speaks else randf_range(2.8, 7.0)
		var others := _faces.values().filter(func(other: MageFace) -> bool: return other != face and other != _watched.get(who))
		if not speaks and _hands.has(who) and _hands[who].mug and randf() < 0.25:
			_glance(who, _hands[who].mug.global_position + Vector3.UP * 0.12, randf_range(0.5, 1.1))
		elif others:
			_glance(who, others.pick_random(), randf_range(0.7, 1.4))
	var at: Variant = _watched.get(who)
	if _glances.has(who):
		at = _glances[who][0]
		_glances[who][1] -= delta
		if _glances[who][1] <= 0.0:
			_glances.erase(who)
	if at is MageFace:
		face.look_target = at.eye_position()
	elif at is Vector3:
		face.look_target = at
	elif speaker and speaker != face:
		face.look_target = speaker.eye_position()
	elif table:
		face.look_target = Vector3(table.global_position.x, face.eye_position().y - 0.1, table.global_position.z)
	if _hands.has(who):
		_hands[who].aim = face.look_target
	_maybe_sip(who, delta)


## Now and then somebody who only listens takes a drink.
func _maybe_sip(who: StringName, delta: float) -> void:
	_until_sip -= delta / _faces.size()
	if not plays_itself or _until_sip > 0.0 or not _hands.has(who) or not _hands[who].mug:
		return
	var face := _faces[who]
	if face == speaker or face == _listener or _hands[who].is_gesturing() or randf() > 0.2:
		return
	_until_sip = randf_range(8.0, 15.0)
	_hands[who].gesture(&"sip")


func _do_marks() -> void:
	var line := lines[index]
	while _next_mark < line.marks.size() and _is_due(line, line.marks[_next_mark]):
		var mark: Array = line.marks[_next_mark]
		_next_mark += 1
		_do_mark(mark, mark[3] if mark.size() > 3 else line.who)


func _is_due(line: Dictionary, mark: Array) -> bool:
	if line.words.is_empty():
		return _line_clock * 1000.0 >= mark[0]
	# A hand sets off just before the word it goes with.
	return speaker.is_talking() and speaker.spoken >= mark[0] - (3 if HandLanguage.GESTURES.has(mark[1]) else 0)


func _do_mark(mark: Array, who: StringName) -> void:
	var whom: StringName = mark[2]
	if mark[1] == &"cut":
		_show(whom)
		return
	if who == EVERYONE:
		for one: StringName in _faces:
			_later(randf_range(0.0, 0.5), _do_mark.bind(mark, one))
		return
	if whom == &"mug" and _hands.has(who) and _hands[who].mug:
		_glances[who] = [_hands[who].mug.global_position, 1.2]
	elif _faces.has(whom):
		_look_at(who, _faces[whom])
	if MageFace.EXPRESSIONS.has(mark[1]):
		_faces[who].express(mark[1], 1.0, 6.0)
	elif HandLanguage.GESTURES.has(mark[1]) and _hands.has(who):
		_hands[who].gesture(mark[1])
		if whom == &"all":
			for other: StringName in _hands:
				if other != who:
					_later(randf_range(0.2, 0.8), _hands[other].gesture.bind(mark[1]))


func _look_at(who: StringName, whom: MageFace) -> void:
	_glances.erase(who)
	_watch(who, whom)
	if _hands.has(who):
		_hands[who].aim = whom.eye_position()
	if _faces[who] != speaker:
		return
	_listener = whom
	# The others look where a speaker looks or points.
	for other: StringName in _faces:
		if other != who:
			_later(randf_range(0.2, 0.6), _glance.bind(other, whom, randf_range(0.8, 1.6)))


func _check_skip(delta: float) -> void:
	_skip_held = _skip_held + delta if _playing and Input.is_action_pressed("jump") else 0.0
	_subtitles.show_skip(minf(_skip_held / SKIP_HOLD, 1.0))
	if _skip_held >= SKIP_HOLD:
		end(0.5)


func _unhandled_input(event: InputEvent) -> void:
	var clicked: bool = event is InputEventMouseButton and event.pressed \
		and event.button_index == MOUSE_BUTTON_LEFT
	if plays_itself or not (clicked or event.is_action_pressed("jump")) or not speaker or index >= lines.size():
		return
	if speaker.is_talking():
		speaker.stop_talking()
	else:
		next()


## Everyone who listens shows it, each in their own time.
func _react(listener: MageFace, mood: StringName) -> void:
	var said := index
	_later(randf_range(0.35, 0.9), func() -> void:
		if index != said or listener == speaker:
			return
		if REACTIONS.has(mood):
			listener.express(REACTIONS[mood][0], REACTIONS[mood][1], 4.0)
		else:
			listener.express(&"neutral", 1.0, 4.0))


func _on_paused(face: MageFace) -> void:
	if face == speaker and _listener and randf() < 0.4:
		_later(randf_range(0.05, 0.3), _listener.nod.bind(randf_range(0.5, 1.0)))


func _next_other(who: StringName) -> MageFace:
	for line in lines.slice(maxi(index, 0)):
		if line.who != who and _faces.has(line.who):
			return _faces[line.who]
	return null


func _name_of(face: MageFace) -> StringName:
	return _faces.find_key(face)


## Points the camera for a line, once.
func _film(which: int) -> void:
	if which <= _filmed or which < index or which >= lines.size():
		return
	_filmed = which
	var line := lines[which]
	var face: MageFace = _faces.get(line.who)
	var kind: StringName = line.shot[0] if line.shot else &""
	var other: MageFace = _faces.get(line.shot[1]) if line.shot else null
	if line.camera:
		_show(StringName(line.camera), line.pushes)
	elif kind == &"stay" or not face:
		return
	elif kind == &"over":
		_shot.show_over(other, face, line.pushes)
	elif kind == &"two":
		_shot.show_two(face, other, line.pushes)
	elif kind == &"on":
		_shot.show_one(other, face, &"close", line.pushes)
	elif not kind and plays_itself and line.words.length() < 24 and _shot.shows(face):
		# Not worth a cut.
		return
	else:
		var towards := speaker if speaker != face else _listener
		if not kind:
			kind = &"medium" if _hands.has(line.who) else &"close"
		_shot.show_one(face, towards if towards else _next_other(line.who), kind, line.pushes)


## Cuts to a camera of the scene, or to somebody.
func _show(what: StringName, pushes := false) -> void:
	if _faces.has(what):
		var face := _faces[what]
		var other := speaker if speaker != face else _listener
		_shot.show_one(face, other, &"medium" if speaker == face else &"close", pushes)
	else:
		_shot.show_from(cameras.get_node(NodePath(what)), pushes)
