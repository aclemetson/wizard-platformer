extends SceneTree
## Walks through the village into the pub, then plays the talk at the round table.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_village.gd

const VILLAGE := preload("res://world/village/village.tscn")
const PUB_TALK := preload("res://world/village/pub_talk.tscn")

var level: Level
var talk: Talk
var failures := 0


func _initialize() -> void:
	level = VILLAGE.instantiate()
	root.add_child(level)
	_run.call_deferred()


func _run() -> void:
	await _test_walk()
	level.free()
	var scene: Node = PUB_TALK.instantiate()
	root.add_child(scene)
	talk = scene.get_node("Talk")
	# First with somebody who clicks, then by itself.
	talk.plays_itself = false
	await _frames(5)
	_test_seats()
	await _test_talk()
	_test_mistakes()
	scene.free()
	await _test_cutscene()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_walk() -> void:
	await _frames(30)
	_check("no crystal counter where there are none", not level.get_node("LevelHUD/Counter").visible, level.total)
	for stop: Vector3 in [Vector3(0, 0, 46.2), Vector3(0, 0, 24), Vector3(-3, 0, 8), Vector3(-2.2, 0, -2), Vector3(0, 0, -7), Vector3(0, 0, -11)]:
		_check("walks to %s" % stop, await _walk(stop), level.party.active.global_position)
	_check("inside the pub", level.area and level.area.title == "The Pub", level.area.title if level.area else "")
	var height := level.party.active.global_position.y
	_check("stands on the floor boards", absf(height) < 0.15, height)
	await _walk(Vector3(-5.2, 0, -14.8))
	await _walk(Vector3(-5.2, 0, -30))
	_check("the bar and walls are solid", level.party.active.global_position.z > -19.0, level.party.active.global_position)
	level.party.active.teleport(Vector3(0, -12, 0))
	await _frames(30)
	_check("a fall ends back in the village", level.party.active.global_position.y > -1.0, level.party.active.global_position)


func _test_seats() -> void:
	for actor: Node3D in talk.cast.get_children():
		var skeleton: Skeleton3D = actor.find_child("Skeleton3D")
		var hips := (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("hips"))).origin.y
		# A short mage may have a cushion.
		_check("%s sits" % actor.name, absf(hips - 0.62 - actor.position.y) < 0.03 and actor.position.y < 0.08, hips)
		var eyes: float = actor.get_node("Face").eye_position().y
		_check("%s sees over the table" % actor.name, eyes > 0.95, eyes)


func _test_talk() -> void:
	_check("nobody shares a stool", talk.cast.get_child_count() == 6, talk.cast.get_child_count())
	_check("the script reads without mistakes", talk.problems.is_empty() and talk.lines.size() == 20, talk.problems)
	await _frames(20)
	_check("words appear as they are said", talk._words.visible_characters in range(1, 30), talk._words.visible_characters)
	await _press_jump()
	var first := talk.index
	_check("clicking skips the silences", first == 1 and talk.lines[0].words.is_empty(), first)
	_check("the first press finishes the line", not talk.speaker.is_talking(), talk.index)
	await _press_jump()
	_check("the second moves on", talk.index == first + 1 and talk._name.text == talk.lines[first + 1].who, talk._name.text)
	await _frames(60)
	var ember: MageFace = talk.cast.get_node("Ember/Face")
	var speaker := talk.speaker
	_check("somebody else speaks second", speaker != ember, talk._name.text)
	var to_speaker := (speaker.eye_position() - ember.eye_position()).normalized()
	var ahead: Vector3 = ember._head.global_basis * ember._head_rest.inverse() * Vector3.BACK
	var before: Vector3 = (talk.cast.get_node("Ember") as Node3D).global_basis.z
	_check("heads turn to the speaker", ahead.angle_to(to_speaker) < before.angle_to(to_speaker) - 0.1, rad_to_deg(ahead.angle_to(to_speaker)))
	var camera := root.get_camera_3d()
	_check("the speaker is in the shot", camera.is_position_in_frustum(speaker.eye_position()), camera.name)
	for i in talk.lines.filter(func(line: Dictionary) -> bool: return line.words != "").size() - 1:
		await _press_jump()
		await _press_jump()
	_check("it starts over after the last line", talk.index == first, talk.index)
	var ended := [false]
	talk.finished.connect(func() -> void: ended[0] = true)
	talk.starts_over = false
	talk.index = talk.lines.size() - 1
	talk.next()
	_check("or it ends", ended[0] and not talk._panel.visible, ended[0])
	await _press_jump()
	await _test_opening()


## A talk that opens on a close shot has to aim at a mage who is already sitting.
func _test_opening() -> void:
	var scene: Node = PUB_TALK.instantiate()
	var opening: Talk = scene.get_node("Talk")
	opening.script_file = ""
	root.add_child(scene)
	opening.read("Mortis: Good evening.")
	await _frames(8)
	var eyes := opening.speaker.eye_position()
	_check("the first close shot is aimed at the eyes", absf(opening._shot.global_position.y - eyes.y) < 0.1, opening._shot.global_position.y - eyes.y)
	scene.free()


## Plays by itself: in its own time, with silences, people who cut in, and a way out.
func _test_cutscene() -> void:
	var scene: Node = PUB_TALK.instantiate()
	talk = scene.get_node("Talk")
	talk.script_file = ""
	talk.starts_over = false
	root.add_child(scene)
	talk.read("Everyone (happy, Wide, for 1): [Ember laughing]\nEmber (cocky, medium): I put it out. [pause 1] Mostly.\n"
		+ "Aria (worried, close, cuts in): Mostly?\nMortis (thinking, over Aria, after 1.5): I see.")
	_check("stage directions are understood", talk.problems.is_empty() and talk.lines[0].hold == 1.0 and talk.lines[1].silences == {14: 1.0}
		and talk.lines[2].cuts_in and talk.lines[3].gap == 1.5 and talk.lines[3].shot == [&"over", &"Aria"], talk.lines)
	await _frames(5)
	talk.play()
	var ended := [false]
	talk.finished.connect(func() -> void: ended[0] = true)
	var began: Array[float] = []
	var both := false
	var hidden := true
	var clock := 0.0
	var ember: MageFace = talk.cast.get_node("Ember/Face")
	var aria: MageFace = talk.cast.get_node("Aria/Face")
	var quiet_since := 0.0
	var waited := 0.0
	while not ended[0] and clock < 25.0:
		await process_frame
		clock += 1.0 / 60.0
		if began.size() <= talk.index and talk.index < talk.lines.size():
			began.append(clock)
			if talk.index == 3:
				waited = clock - quiet_since
		if talk.speaker and talk.speaker.is_talking():
			quiet_since = clock
		both = both or (ember.is_talking() and aria.is_talking())
		if talk.index == 1 and ember.spoken < 14:
			hidden = hidden and not "Mostly" in talk._subtitles.said()
	_check("nobody has to click", ended[0] and began.size() == 4, [began, clock])
	_check("a silent moment lasts as long as it should", absf(began[1] - began[0] - 1.2) < 0.15, began)
	_check("somebody can cut in", both, both)
	_check("or wait before answering", absf(waited - 1.5) < 0.1, waited)
	_check("subtitles don't run ahead of a pause", hidden, hidden)
	ended[0] = false
	talk.play()
	await _frames(30)
	Input.action_press("jump")
	await _frames(110)
	Input.action_release("jump")
	_check("holding the button skips it", ended[0], ended[0])
	await _test_whole_cutscene(scene)


## The one in the pub: everybody who speaks is seen, and no camera stands in somebody's head.
func _test_whole_cutscene(old: Node) -> void:
	old.free()
	var scene: Node = PUB_TALK.instantiate()
	talk = scene.get_node("Talk")
	talk.starts_over = false
	root.add_child(scene)
	var ended := [false]
	talk.finished.connect(func() -> void: ended[0] = true)
	var nearest := INF
	var unseen: Array[String] = []
	var frames := 0
	while not ended[0] and frames < 6000:
		await process_frame
		frames += 1
		var camera := root.get_camera_3d()
		if frames % 10 or camera != talk._shot:
			continue
		for face in talk._shot.faces:
			nearest = minf(nearest, face.eye_position().distance_to(camera.global_position))
		var subject := talk._shot.subject
		if subject:
			var ahead: Vector3 = subject._head.global_basis * subject._head_rest.inverse() * Vector3.BACK
			var turned := rad_to_deg(ahead.angle_to(camera.global_position - subject.eye_position()))
			if turned > 100.0 or not camera.is_position_in_frustum(subject.eye_position()):
				unseen.append("line %d: %d" % [talk.index, turned])
	_check("the pub talk plays to its end", ended[0] and frames > 2400, frames)
	_check("cameras keep their distance", nearest > 0.45, nearest)
	_check("whoever is filmed shows their face", unseen.size() < 4, unseen)
	scene.free()


func _test_mistakes() -> void:
	talk.read("# a note\n\nNobody: Hello.\nEmber (hapy): Hi.\nno colon here\nAria (Sad, Wide): Time: late.")
	_check("mistakes in a script are named by line", talk.problems.size() == 3 and talk.problems[0].begins_with("line 3"), talk.problems)
	var last: Dictionary = talk.lines.back()
	_check("brackets hold a face and a camera", last.face == &"sad" and last.camera == "Wide" and last.words == "Time: late.", last)


func _walk(target: Vector3) -> bool:
	var mage := level.party.active
	for i in 420:
		var offset := target - mage.global_position
		offset.y = 0.0
		if offset.length() < 0.3:
			break
		level.camera_rig.rotation.y = atan2(-offset.x, -offset.z)
		Input.action_press("move_forward")
		await physics_frame
	Input.action_release("move_forward")
	await _frames(15)
	return Vector2(target.x - mage.global_position.x, target.z - mage.global_position.z).length() < 0.8


func _press_jump() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = "jump"
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
		await process_frame


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(label: String, passed: bool, got: Variant) -> void:
	if not passed:
		failures += 1
	print("%s  %s (%s)" % ["ok  " if passed else "FAIL", label, got])
