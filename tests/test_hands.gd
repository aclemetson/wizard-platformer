extends SceneTree
## Checks the staffless mages and the hands they talk with, around the table in the pub.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_hands.gd

const PUB_TALK := preload("res://world/village/pub_talk.tscn")

var scene: Node
var talk: Talk
var failures := 0
## Where every finger joint is once the hands have been placed, by mage.
var joints := {}


func _initialize() -> void:
	scene = PUB_TALK.instantiate()
	root.add_child(scene)
	talk = scene.get_node("Talk")
	_run.call_deferred()


func _run() -> void:
	await _frames(10)
	talk.set_process(false)
	for who: StringName in talk._hands:
		talk._hands[who].get_skeleton().skeleton_updated.connect(_note_joints.bind(who))
	_test_empty_hands()
	await _test_rests()
	await _test_every_gesture()
	await _test_toast()
	await _test_sip()
	_test_script()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_empty_hands() -> void:
	for actor: Node3D in talk.cast.get_children():
		var left := EmptyHanded.LEFT_BEHIND.filter(func(mesh: String) -> bool:
			var found := actor.find_child(mesh, true, false)
			return found and found.visible)
		_check("%s put everything down" % actor.name, left.is_empty() and actor.find_child("FreeHandMesh").visible, left)
		_check("%s holds no light" % actor.name, actor.find_children("*", "OmniLight3D", true, false).is_empty(), "")
	for mage: String in ["ember", "thicket", "wraith", "mortis", "aria", "mentor"]:
		var playing: Node = load("res://characters/%s/model/%s_model.tscn" % [mage, mage]).instantiate()
		_check("%s still grips the staff while playing" % mage, playing.find_child("GripMesh").visible
			and playing.find_child("StaffMesh").visible and not playing.find_child("FreeHandMesh").visible, "")
		playing.free()
	_check("six staffs lean in the room", scene.get_node("Staffs").get_children().all(
		func(staff: Node) -> bool: return staff.get_child_count(true) > 0), "")


## Poses set by a modifier can only be read while the skeleton updates.
func _note_joints(who: StringName) -> void:
	var hands: HandLanguage = talk._hands[who]
	var skeleton := hands.get_skeleton()
	var found: Array[Vector3] = []
	for arm in hands._arms:
		for finger: Array in arm.bones:
			for bone: int in finger:
				var pose := skeleton.global_transform * skeleton.get_bone_global_pose(bone)
				found.append(pose.origin)
				if bone == finger[2]:
					found.append(pose * (Vector3.UP * skeleton.get_bone_rest(bone).origin.length() * 0.8))
	joints[who] = found


## How far the nearest finger is from sinking into the table, in metres. Below 0 it has.
func _room_under_fingers() -> float:
	var room := INF
	for who: StringName in joints:
		var hands: HandLanguage = talk._hands[who]
		for joint: Vector3 in joints[who]:
			if Vector2(joint.x - hands.table_top.x, joint.z - hands.table_top.z).length() < hands.table_radius:
				room = minf(room, joint.y - hands.table_top.y - hands.finger_depth * 0.8)
	return room


## Hands lie on the table: not in it, not above it.
func _test_rests() -> void:
	for hands in _all():
		hands.settle()
		hands.set_habits([[&"table", &"table"]])
	await _frames(150)
	for who: StringName in talk._hands:
		var hands: HandLanguage = talk._hands[who]
		for side: String in ["L", "R"]:
			var above := hands.wrist(side).y - hands.table_top.y
			_check("%s rests a hand (%s) on the table" % [who, side], above > 0.02 and above < 0.10, above)
	for habit: Array in [[&"table", &"table"], [&"table_near", &"table_near"], [&"folded_under", &"folded_over"]]:
		for hands in _all():
			hands.set_habits([habit])
		await _frames(120)
		_check("no finger is in the table (%s)" % habit[1], _room_under_fingers() > -0.002, _room_under_fingers())


func _test_every_gesture() -> void:
	for gesture: StringName in HandLanguage.GESTURES:
		var poses: Array = []
		for step: Array in HandLanguage.GESTURES[gesture].steps:
			poses.append_array([step[1], step[2]])
		_check("%s uses poses that exist" % gesture, poses.all(func(pose: StringName) -> bool:
			return not pose or (HandLanguage.POSES.has(pose) and HandLanguage.SHAPES.has(HandLanguage.POSES[pose].shape))), poses)
		for hands in _all():
			hands.settle()
			hands.gesture(gesture)
		var before := {}
		var fastest := 0.0
		var by := ""
		var lowest := INF
		var bones_fine := true
		var room := INF
		for i in 110:
			await process_frame
			room = minf(room, _room_under_fingers())
			for who: StringName in talk._hands:
				var hands: HandLanguage = talk._hands[who]
				for side: String in ["L", "R"]:
					var at := hands.wrist(side)
					var key := who + side
					if before.has(key) and at.distance_to(before[key]) > fastest:
						fastest = at.distance_to(before[key])
						by = "%s, frame %d" % [key, i]
					before[key] = at
					bones_fine = bones_fine and at.is_finite()
					if Vector2(at.x - hands.table_top.x, at.z - hands.table_top.z).length() < hands.table_radius:
						lowest = minf(lowest, at.y - hands.table_top.y)
		_check("%s stays out of the table" % gesture, bones_fine and lowest > 0.0 and room > -0.004, [lowest, room])
		_check("%s moves without a jump" % gesture, fastest < 0.12, [fastest, by])
	for hands in _all():
		hands.settle()
	await _frames(120)
	_check("every gesture ends", _all().all(func(hands: HandLanguage) -> bool: return not hands.is_gesturing()), "")


func _test_toast() -> void:
	var hands: HandLanguage = talk._hands[&"Aria"]
	await _frames(120)
	var home := hands.mug.global_position
	hands.gesture(&"toast")
	await _frames(80)
	_check("a toast lifts the mug", hands.mug.global_position.y > home.y + 0.1, hands.mug.global_position.y - home.y)
	_check("without spilling", hands.mug.global_basis.y.normalized().y > 0.9, hands.mug.global_basis.y.y)
	await _frames(420)
	_check("and it is put back", hands.mug.global_position.distance_to(home) < 0.001, hands.mug.global_position.distance_to(home))


func _test_sip() -> void:
	var hands: HandLanguage = talk._hands[&"Mortis"]
	hands.gesture(&"sip")
	await _frames(110)
	var rim := hands.mug.global_transform * Vector3(0.0, HandLanguage.MUG_SIZE.y, 0.0)
	_check("a sip brings the mug to the mouth", rim.distance_to(hands.face.eye_position() + Vector3.DOWN * 0.1) < 0.16, rim.distance_to(hands.face.eye_position()))


func _test_script() -> void:
	talk.read("Ember: I put out [shrug] the curtain.\nAria: Ask [point Mortis] him.\nWraith: A [juggle] trick.\nWraith: Ask [point Nobody] them.")
	_check("gestures come out of the words", talk.lines[0].words == "I put out the curtain."
		and talk.lines[0].marks == [[10, &"shrug", &""]], talk.lines[0])
	_check("a gesture can be meant for somebody", talk.lines[1].marks[0][2] == &"Mortis", talk.lines[1].marks)
	_check("wrong gestures and names are reported", talk.problems.size() == 2, talk.problems)


func _all() -> Array:
	return talk._hands.values()


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check(what: String, passed: bool, detail: Variant) -> void:
	if not passed:
		failures += 1
	print("%s  %s%s" % ["ok  " if passed else "FAIL", what, "" if passed else "  (%s)" % str(detail)])
