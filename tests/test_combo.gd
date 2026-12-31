extends SceneTree
## Checks the staff combos: every mage has their own.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_combo.gd

const ARENA := preload("res://world/arena.tscn")

var arena: Node3D
var party: Party
var swing: StaffSwing
var swings := 0
var failures := 0


func _initialize() -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	_run.call_deferred()


func _run() -> void:
	party = arena.get_node("Party")
	arena.get_node("CameraRig").rotation.y = 0.0
	for mage in party.mages:
		mage.acted.connect(func(_move: StringName) -> void: swings += 1)
	await _use("Ember")
	await _test_steps()
	await _test_hits()
	await _test_legs()
	await _test_switching()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_steps() -> void:
	swings = 0
	_tap("attack")
	await _frames(70)
	_check("one press is one swing", swings == 1 and swing.step_index == 0, [swings, swing.step_index])
	var seen: Array[int] = []
	for i in 4:
		_tap("attack")
		await _frames(3)
		seen.append(swing.step_index)
		await _frames(34)
	_check("each press is the next step, then it starts over", seen == [0, 1, 2, 0], seen)
	await _frames(60)
	_tap("attack")
	await _frames(20)
	_tap("attack")
	await _frames(70)
	_check("can stop at the second step", swing.step_index == 1, swing.step_index)
	_tap("attack")
	await _frames(3)
	_check("starts over after a rest", swing.step_index == 0, swing.step_index)
	await _frames(70)
	swings = 0
	_tap("attack")
	await _frames(6)
	_tap("attack")
	await _frames(70)
	_check("a quick double press gives two swings", swings == 2, swings)


func _test_hits() -> void:
	arena.get_node("CameraRig").rotation.y = -PI / 2.0 # Along the open floor, away from the wall.
	for mage_name: String in ["Ember", "Thicket", "Wraith", "Aria", "Mortis"]:
		await _use(mage_name)
		_check("%s's streak follows the real staff" % mage_name,
			String(party.active.get_path_to(party.active.staff_tip)).contains("Skeleton3D"), party.active.staff_tip)
		var gloop: Gloop = load("res://enemies/gloop/gloop.tscn").instantiate()
		gloop.position = Vector3(1.6, 0.1, 15)
		gloop.health = 20
		arena.add_child(gloop)
		await _frames(2)
		var landed := 0
		var away: Array[float] = []
		var hurt := party.health
		var time := 0.0
		var harm := 0
		for step in swing.combo:
			var before := gloop.health
			_tap("attack")
			await _frames(ceili(step.cooldown * 60.0) + 3)
			landed += int(before - gloop.health == step.damage)
			harm += step.damage
			time += step.cooldown
			away.append(snappedf(gloop.global_position.distance_to(party.active.global_position), 0.01))
		_check("%s lands the whole combo on a free blob" % mage_name, landed == swing.combo.size(), [landed, away])
		_check("%s's last hit sends it flying" % mage_name, away[-1] > away[-2] + 0.8, away)
		_check("%s isn't touched during it" % mage_name, party.health == hurt, party.health)
		_check("%s is about as strong as the others" % mage_name, harm / time > 2.9 and harm / time < 4.3, harm / time)
		if mage_name == "Mortis":
			_check("Mortis's reaps drag it in", away[1] < 1.6 and away[0] < 1.75, away)
		gloop.free()
		await _frames(60)
	await _use("Aria")
	var ring: Array[Gloop] = []
	for at: Vector3 in [Vector3(1.5, 0.1, 15), Vector3(-1.5, 0.1, 15), Vector3(0, 0.1, 16.5)]:
		var gloop: Gloop = load("res://enemies/gloop/gloop.tscn").instantiate()
		gloop.position = at
		gloop.health = 20
		arena.add_child(gloop)
		gloop.snare(5.0)
		ring.append(gloop)
	for step in swing.combo:
		_tap("attack")
		await _frames(ceili(step.cooldown * 60.0) + 3)
	_check("Aria's whirl reaches all around", ring.all(func(each: Gloop) -> bool: return each.health <= 18), ring.map(
		func(each: Gloop) -> int: return each.health))
	_check("and she faces the same way after", absf(party.active.get_node("Visual/Aria").rotation.y) > 3.1, "")
	for gloop in ring:
		gloop.free()
	await _frames(40)


func _test_legs() -> void:
	await _use("Ember")
	var animator: MageAnimator = party.active.get_node("Animator")
	_tap("attack")
	await _frames(5)
	_check("steps into a swing when standing", animator._tree["parameters/legs/active"], "")
	var trail: StaffTrail = party.active.get_node("StaffTrail")
	_check("leaves a streak", trail.mesh.get_surface_count() == 1, "")
	await _frames(50)
	_check("the streak fades", trail.mesh.get_surface_count() == 0, "")
	Input.action_press("move_right")
	await _frames(25)
	_tap("attack")
	await _frames(5)
	_check("keeps running through a swing", not animator._tree["parameters/legs/active"]
		and animator._tree["parameters/act/active"], "")
	Input.action_release("move_right")
	await _frames(60)


func _test_switching() -> void:
	await _use("Ember")
	_tap("attack")
	await _frames(4)
	party.switch_to(party.get_node("Thicket"))
	await _frames(4)
	party.switch_to(party.get_node("Ember"))
	await _frames(20)
	_tap("attack")
	await _frames(3)
	_check("switching away ends the combo", swing.step_index == 0, swing.step_index)


func _use(mage_name: String) -> void:
	party.switch_to(party.get_node(mage_name))
	swing = party.active.get_node("StaffSwing")
	party.active.teleport(Vector3(0, 0.05, 15))
	await _frames(50)


func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(label: String, passed: bool, got: Variant) -> void:
	if not passed:
		failures += 1
	print("%s  %s (%s)" % ["ok  " if passed else "FAIL", label, got])
