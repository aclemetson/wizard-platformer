extends SceneTree
## Checks Mortis's drain, skeleton and ghost-wall walking, and plays the crypt puzzle.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_mortis.gd

const ARENA := preload("res://world/arena.tscn")
const OUTSIDE := Vector3(22, 0.05, 14)

var arena: Node3D
var party: Party
var mortis: Mage
var rig: CameraRig
var door: PlateDoor
var crystals := 0
var failures := 0


func _initialize() -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	_run.call_deferred()


func _run() -> void:
	party = arena.get_node("Party")
	mortis = party.get_node("Mortis")
	rig = arena.get_node("CameraRig")
	door = arena.get_node("CryptDoor")
	arena.get_node("CryptCrystal").collected.connect(func() -> void: crystals += 1)
	await _frames(10)
	await _test_drain()
	await _test_skeleton_fights()
	await _test_ghost_wall()
	await _test_crypt()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_drain() -> void:
	_tap("mage_5")
	await _frames(3)
	_check("key 5 picks Mortis", party.active == mortis, party.active.name)
	party.health = 3
	party.health_changed.emit(3)
	rig.rotation.y = 0.0
	_tap("attack")
	await _frames(40)
	_check("draining the dummy gives nothing", party.health == 3, party.health)
	var blob := await _blob_at(Vector3(6, 0.1, 14))
	mortis.teleport(Vector3(1, 0.05, 14))
	rig.rotation.y = -PI / 2.0
	mortis.mana.current = 100.0
	_tap("attack")
	await _until(func() -> bool: return blob.health < 3, 60)
	_check("draining a blob hurts it", blob.health == 2 and party.health == 3, blob.health)
	await _frames(35)
	_check("the wisp brings the health back", party.health == 4, party.health)
	var pip: ColorRect = arena.get_node("HUD/Panel/Rows/Health").get_child(3)
	_check("the new health block flashes", pip.color.g > 0.35, pip.color)
	blob.free()


func _test_skeleton_fights() -> void:
	var blob := await _blob_at(Vector3(6, 0.1, 14))
	mortis.teleport(Vector3(-4, 0.05, 14))
	mortis.mana.current = 100.0
	var health := party.health
	_tap("ability")
	await _frames(3)
	_check("skeleton costs mana", mortis.mana.current == 55.0, mortis.mana.current)
	await _until(func() -> bool: return not is_instance_valid(blob) or blob.health < 3, 300)
	_check("skeleton fights a blob", not is_instance_valid(blob) or blob.health < 3, "")
	_check("Mortis is left alone meanwhile", party.health == health, party.health)
	if is_instance_valid(blob):
		blob.queue_free()
	await _until(func() -> bool: return _skeletons().is_empty(), 600)
	_check("skeleton crumbles in time", _skeletons().is_empty(), _skeletons().size())


func _test_ghost_wall() -> void:
	for mage in party.mages:
		party.switch_to(mage)
		mage.teleport(OUTSIDE)
		await _walk(Vector3(28, 0, 14), 90)
		if mage == mortis:
			_check("Mortis walks through the ghost wall", mage.global_position.x > 27.0,
				mage.global_position.x)
		else:
			_check("ghost wall stops %s" % mage.name, mage.global_position.x < 25.0,
				mage.global_position.x)


func _test_crypt() -> void:
	party.switch_to(mortis)
	mortis.teleport(Vector3(30, 0.05, 17))
	await _walk(Vector3(37.5, 0, 17), 90)
	_check("bars stop a mage", mortis.global_position.x < 34.0, mortis.global_position.x)
	# Sent from off to one side, so it has to find the gap.
	mortis.teleport(Vector3(30, 0.05, 13.5))
	rig.rotation.y = -PI / 2.0
	mortis.mana.current = 100.0
	await _frames(5)
	_tap("ability")
	await _until(func() -> bool: return door.is_open, 420)
	_check("skeleton slips under the bars and opens the door", door.is_open, "")
	await _frames(60)
	await _walk(Vector3(30, 0, 11), 60)
	await _walk(Vector3(42, 0, 11), 180)
	_check("Mortis reaches the crystal", crystals == 1, mortis.global_position)


func _blob_at(at: Vector3) -> Blob:
	var blob: Blob = load("res://enemies/blob.tscn").instantiate()
	blob.position = at
	arena.add_child(blob)
	await _frames(3)
	return blob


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
