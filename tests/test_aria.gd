extends SceneTree
## Checks Aria's healing burst, the corrupted ground, and the way past it, in the real arena.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_aria.gd

const ARENA := preload("res://world/arena.tscn")
const EDGE := Vector3(-19, 0.05, 14)

var arena: Node3D
var party: Party
var aria: Mage
var rig: CameraRig
var crystals := 0
var failures := 0


func _initialize() -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	_run.call_deferred()


func _run() -> void:
	party = arena.get_node("Party")
	aria = party.get_node("Aria")
	rig = arena.get_node("CameraRig")
	arena.get_node("TaintedCrystal").collected.connect(func() -> void: crystals += 1)
	await _frames(10)
	await _test_burst()
	await _test_corruption()
	await _test_purify()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_burst() -> void:
	_tap("mage_4")
	await _frames(3)
	_check("key 4 picks Aria", party.active == aria, party.active.name)
	aria.take_damage(1)
	await _frames(90)
	_tap("special")
	await _frames(3)
	_check("burst heals one", party.health == 5, party.health)
	_check("burst costs mana", aria.mana.current == 50.0, aria.mana.current)
	await _frames(150)
	_tap("special")
	await _frames(3)
	_check("healing stops at full", party.health == 5, party.health)
	await _frames(60)

	var gloop: Gloop = load("res://enemies/gloop/gloop.tscn").instantiate()
	gloop.position = Vector3(3, 0.1, 14)
	arena.add_child(gloop)
	aria.teleport(Vector3(1, 0.05, 14))
	aria.mana.current = 100.0
	_tap("special")
	await _frames(25)
	_check("burst throws a gloop back unhurt", gloop.global_position.x > 4.0 and gloop.health == 3,
		gloop.global_position)
	gloop.queue_free()


func _test_corruption() -> void:
	party.restore_health()
	aria.teleport(EDGE)
	rig.rotation.y = PI / 2.0
	await _frames(5)
	Input.action_press("move_forward")
	await _until(func() -> bool: return party.health < 5, 120)
	_check("corruption hurts", party.health == 4, party.health)
	await _frames(5)
	_check("and throws the mage back out", aria.velocity.x > 5.0, aria.velocity)

	# Keep charging and jumping at it with every mage, topping up health.
	var furthest := 0.0
	for mage in party.mages:
		party.switch_to(mage)
		for i in 240:
			if i % 45 == 0:
				Input.action_press("jump")
			elif i % 45 == 30:
				Input.action_release("jump")
				party.restore_health()
			await physics_frame
			furthest = minf(furthest, mage.global_position.x)
	Input.action_release("jump")
	Input.action_release("move_forward")
	_check("no mage can force a way across", furthest > -28.5, furthest)

	await _frames(100) # Let the safe time after the last hit run out.
	party.health = 1
	party.active.teleport(Vector3(-24, 1.0, 14))
	await _frames(80)
	var spawn: Vector3 = arena.get_node("Spawn").global_position
	_check("defeat there returns cleanly to the start",
		party.active.global_position.distance_to(spawn) < 0.3 and party.health == 5,
		party.active.global_position)


func _test_purify() -> void:
	arena.get_node("GuardSpawn").free()
	party.switch_to(party.get_node("Thicket"))
	party.active.teleport(EDGE + Vector3(-1.5, 0, 0))
	await _frames(5)
	_tap("ability")
	await _frames(5)
	_check("Thicket can't purify", not get_nodes_in_group("purifiable").is_empty(), "")
	party.switch_to(aria)
	aria.mana.current = 100.0
	_tap("ability")
	await _frames(5)
	_check("Aria can", get_nodes_in_group("purifiable").is_empty(), "")
	await _frames(60)
	rig.rotation.y = PI / 2.0
	Input.action_press("move_forward")
	await _until(func() -> bool: return crystals > 0, 300)
	Input.action_release("move_forward")
	_check("cleared ground is safe all the way to the crystal", crystals == 1 and party.health == 5,
		aria.global_position)


func _until(condition: Callable, limit: int) -> void:
	for i in limit:
		if condition.call():
			return
		await physics_frame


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
