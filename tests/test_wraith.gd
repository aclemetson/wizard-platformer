extends SceneTree
## Plays Wraith's puzzle: a decoy holds one pressure plate while Wraith stands on the other.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_wraith.gd

const ARENA := preload("res://world/arena.tscn")
const LEFT := Vector3(12, 0.05, -7)
const RIGHT := Vector3(18, 0.05, -7)
const OPEN_FLOOR := Vector3(14, 0.05, 14)

var arena: Node3D
var party: Party
var wraith: Mage
var rig: CameraRig
var left: PressurePlate
var right: PressurePlate
var door: PlateDoor
var crystals := 0
var failures := 0


func _initialize() -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	_run.call_deferred()


func _run() -> void:
	party = arena.get_node("Party")
	wraith = party.get_node("Wraith")
	rig = arena.get_node("CameraRig")
	left = arena.get_node("PlateLeft")
	right = arena.get_node("PlateRight")
	door = arena.get_node("PlateDoor")
	arena.get_node("PlateCrystal").collected.connect(func() -> void: crystals += 1)
	await _frames(10)

	await _test_one_mage_is_not_enough()
	party.switch_to(wraith)
	await _test_decoy_basics()
	await _test_puzzle()
	await _test_decoy_cannot_collect()

	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_one_mage_is_not_enough() -> void:
	await _place(LEFT)
	_check("plate goes down under a mage", left.pressed and not right.pressed, "")
	_tap("ability")
	await _walk_to(RIGHT)
	_check("plate comes back up", right.pressed and not left.pressed, "")
	party.switch_to(party.get_node("Thicket"))
	await _frames(10)
	_check("running and switching can't open the door", not door.is_open, "")


func _test_decoy_basics() -> void:
	await _place(OPEN_FLOOR)
	var caster: DecoyCaster = wraith.get_node("DecoyCaster")
	_tap("ability")
	await _frames(2)
	_check("decoy appears on the spot", _decoys().size() == 1 \
		and _decoys()[0].global_position.distance_to(wraith.global_position) < 0.1, _decoys().size())
	_check("decoy costs mana", wraith.mana.current == 100.0 - caster.mana_cost, wraith.mana.current)
	await _walk_to(OPEN_FLOOR + Vector3(-3, 0, 0))
	_check("Wraith walks out of it freely", wraith.global_position.x < 11.5, wraith.global_position)
	wraith.visual.hide()
	_tap("ability")
	await _frames(3)
	_check("a new decoy replaces the old", _decoys().size() == 1, _decoys().size())
	_check("decoy made mid-blink is visible", _decoys()[0].get_node("Visual").visible, "")
	wraith.visual.show()
	await _frames(500)
	_check("decoy fades in time", _decoys().is_empty(), _decoys().size())


func _test_puzzle() -> void:
	await _place(LEFT)
	_tap("ability")
	await _frames(3)
	await _walk_to(RIGHT)
	_check("decoy holds the plate and the door opens", left.pressed and door.is_open, "")
	await _frames(600)
	_check("door stays open after the decoy fades", _decoys().is_empty() and door.position.y < -4.0,
		door.position.y)
	await _walk_to(Vector3(15, 0, -9))


func _test_decoy_cannot_collect() -> void:
	var decoy: Decoy = load("res://combat/decoy.tscn").instantiate()
	decoy.position = Vector3(15, 0.05, -15)
	arena.add_child(decoy)
	await _frames(20)
	_check("decoy can't take the crystal", crystals == 0, crystals)
	await _walk_to(Vector3(15, 0, -15))
	_check("Wraith walks in and takes it", crystals == 1, crystals)


func _walk_to(target: Vector3) -> void:
	for i in 180:
		var offset := target - party.active.global_position
		rig.rotation.y = atan2(-offset.x, -offset.z)
		if Vector2(offset.x, offset.z).length() < 0.4:
			break
		Input.action_press("move_forward")
		await physics_frame
	Input.action_release("move_forward")
	await _frames(12)


func _place(at: Vector3) -> void:
	party.active.teleport(at)
	await _frames(10)


func _decoys() -> Array[Node]:
	return arena.find_children("*", "Decoy", true, false)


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
