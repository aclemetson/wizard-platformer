extends SceneTree
## Checks Mortis's skeleton and ghost-wall walking, and plays both plate puzzles.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_mortis.gd

const ARENA := preload("res://world/arena.tscn")

var arena: Node3D
var party: Party
var rig: CameraRig
var crystals := 0
var failures := 0


func _initialize() -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	_run.call_deferred()


func _run() -> void:
	party = arena.get_node("Party")
	rig = arena.get_node("CameraRig")
	for crystal_name: String in ["CryptCrystal", "PlateCrystal"]:
		arena.get_node(crystal_name).collected.connect(func() -> void: crystals += 1)
	await _frames(10)
	_tap("mage_5")
	await _frames(3)
	_check("key 5 picks Mortis", party.active.name == "Mortis", party.active.name)
	await _test_companion()
	await _test_shield()
	await _test_ghost_wall()
	await _test_crypt()
	await _test_two_plates()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_companion() -> void:
	var mortis := party.active
	await _place(Vector3(-4, 0.05, 14))
	_tap("special")
	await _frames(5)
	_check("special raises a skeleton", _skeletons().size() == 1 and mortis.mana.current == 55.0,
		mortis.mana.current)
	await _walk(Vector3(8, 0, 14), 150)
	await _frames(40)
	_check("it follows", _skeletons()[0].global_position.distance_to(mortis.global_position) < 3.0,
		_skeletons()[0].global_position)
	var gloop := await _gloop_at(Vector3(14, 0.1, 14))
	var health := party.health
	var gloop_id := gloop.get_instance_id()
	await _until(func() -> bool: return not is_instance_id_valid(gloop_id), 400)
	_check("it beats a gloop by itself", not is_instance_id_valid(gloop_id), "")
	_check("Mortis is left alone and gains nothing", party.health == health, party.health)
	await _until(func() -> bool: return _skeletons().is_empty(), 900)
	_check("it crumbles in time", _skeletons().is_empty(), _skeletons().size())
	mortis.mana.current = 100.0
	await _place(Vector3(14, 0.05, -17.5 + 34.0))
	rig.rotation.y = PI # Toward the edge of the arena.
	_tap("special")
	await _frames(60)
	var left: float = mortis.mana.current
	_tap("special")
	await _frames(5)
	_check("sending the one that is out is free", mortis.mana.current >= left and _skeletons().size() == 1, mortis.mana.current)
	await _frames(150)
	_check("sent ahead, it stops at the edge",
		_skeletons().size() == 1 and _skeletons()[0].is_on_floor(), _skeletons().size())
	_skeletons()[0].free()


func _test_shield() -> void:
	var mortis := party.active
	mortis.mana.current = 100.0
	await _place(Vector3(-4, 0.05, 14))
	rig.rotation.y = -PI / 2.0
	_tap("ability")
	await _frames(20)
	_check("ability raises a ring of bones", is_instance_valid(mortis.guard) and mortis.mana.current < 70.0, mortis.mana.current)
	var health := party.health
	for i in 5:
		mortis.take_damage(1, Vector3(6, 4, 0))
		mortis.take_damage(1, Vector3(6, 4, 0)) # The same blow, a tick later.
		await _frames(45)
	_check("five bones take five blows", party.health == health, party.health)
	mortis.take_damage(1)
	await _frames(5)
	_check("the sixth one hurts", party.health == health - 1, party.health)
	party.restore_health()
	await _until(func() -> bool: return not is_instance_valid(mortis.guard), 480)
	_check("the ring falls in time", not is_instance_valid(mortis.guard), "")

	var gloop := await _gloop_at(Vector3(1, 0.1, 14))
	gloop.snare(20.0)
	mortis.mana.current = 100.0
	_tap("ability")
	await _frames(6)
	_tap("ability")
	await _frames(4)
	_check("a double tap doesn't waste it", is_instance_valid(mortis.guard), "")
	await _frames(40)
	var paid: float = mortis.mana.current
	_tap("ability")
	await _frames(2)
	_check("throwing it is free", mortis.mana.current >= paid, mortis.mana.current)
	var gloop_id := gloop.get_instance_id()
	await _frames(70)
	_check("the bones find who is near", not is_instance_id_valid(gloop_id) or gloop._dead, "")
	mortis.mana.current = 100.0
	_tap("ability")
	await _frames(30)
	party.switch_to(party.get_node("Aria"))
	await _frames(5)
	_check("it doesn't wait for him", not is_instance_valid(mortis.guard), "")
	party.switch_to(mortis)
	await _frames(30)


func _test_ghost_wall() -> void:
	for mage in party.mages:
		party.switch_to(mage)
		mage.teleport(Vector3(22, 0.05, 14))
		await _walk(Vector3(28, 0, 14), 90)
		var through := mage.global_position.x > 25.0
		_check("ghost wall and %s" % mage.name, through == (mage.name == "Mortis"),
			mage.global_position.x)


func _test_crypt() -> void:
	party.switch_to(party.get_node("Mortis"))
	var door: PlateDoor = arena.get_node("CryptDoor")
	await _place(Vector3(30, 0.05, 17))
	await _walk(Vector3(37.5, 0, 17), 90)
	_check("bars stop a mage", party.active.global_position.x < 34.0, party.active.global_position.x)
	# Sent from off to one side, so it has to find the gap.
	await _place(Vector3(30, 0.05, 13.5))
	rig.rotation.y = -PI / 2.0
	party.active.mana.current = 100.0
	_tap("special")
	await _until(func() -> bool: return door.is_open, 420)
	_check("skeleton slips under the bars and opens the door", door.is_open, "")
	await _frames(60)
	await _walk(Vector3(30, 0, 11), 60)
	await _walk(Vector3(42, 0, 11), 180)
	_check("Mortis reaches the crypt crystal", crystals == 1, party.active.global_position)


func _test_two_plates() -> void:
	var door: PlateDoor = arena.get_node("PlateDoor")
	await _until(func() -> bool: return _skeletons().is_empty(), 900)
	await _place(Vector3(12, 0.05, -7))
	rig.rotation.y = -PI / 2.0
	party.active.mana.current = 100.0
	_check("one plate is not enough", not door.is_open, "")
	_tap("special")
	await _until(func() -> bool: return door.is_open, 240)
	_check("Mortis and skeleton hold both plates", door.is_open, "")
	await _frames(60)
	await _walk(Vector3(15, 0, -9), 60)
	await _walk(Vector3(15, 0, -15), 90)
	_check("Mortis reaches the second crystal", crystals == 2, party.active.global_position)


func _place(at: Vector3) -> void:
	party.active.teleport(at)
	await _frames(8)


func _gloop_at(at: Vector3) -> Gloop:
	var gloop: Gloop = load("res://enemies/gloop/gloop.tscn").instantiate()
	gloop.position = at
	arena.add_child(gloop)
	await _frames(3)
	return gloop


func _walk(target: Vector3, limit: int) -> void:
	for i in limit:
		var offset := target - party.active.global_position
		rig.rotation.y = atan2(-offset.x, -offset.z)
		if Vector2(offset.x, offset.z).length() < 0.3:
			break
		Input.action_press("move_forward")
		await physics_frame
	Input.action_release("move_forward")
	await _frames(10)


func _skeletons() -> Array[Node]:
	return arena.find_children("*", "Skeleton", true, false)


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
