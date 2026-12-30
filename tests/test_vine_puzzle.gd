extends SceneTree
## Plays the two-mage puzzle: Thicket grows the vine, Ember burns the web at the top.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_vine_puzzle.gd

const ARENA := preload("res://world/arena.tscn")
const PATCH := Vector3(-14, 0, -9.4)
const BESIDE_PATCH := Vector3(-11.7, 0.05, -8.9)

var arena: Node3D
var party: Party
var rig: CameraRig
var patch: Growable
var web: Burnable
var crystals := 0
var failures := 0


func _initialize() -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	_run.call_deferred()


func _run() -> void:
	party = arena.get_node("Party")
	rig = arena.get_node("CameraRig")
	patch = arena.get_node("VinePatch")
	web = arena.get_node("LedgeWeb")
	arena.get_node("Crystal").collected.connect(func() -> void: crystals += 1)

	# Ember alone.
	await _place(BESIDE_PATCH)
	await _tap("ability")
	_check("Ember can't grow the vine", patch.is_in_group("growable"), "")
	await _place(Vector3(-14, 0.05, -1))
	rig.rotation.y = 0.0
	await _frames(5)
	await _tap("attack")
	await _frames(100)
	_check("web can't be burned from the ground", web.is_in_group("burnable"), "")

	# Thicket grows it.
	await _tap("switch_character")
	await _tap("ability")
	_check("too far away does nothing", patch.is_in_group("growable"), "")
	await _place(PATCH + Vector3(0.6, 0.05, -0.3))
	await _tap("ability")
	await _frames(70)
	_check("vine grows", not patch.is_in_group("growable"), "")
	_check("growing over the caster doesn't push them",
		party.active.global_position.distance_to(PATCH + Vector3(0.6, 0, -0.3)) < 0.05,
		party.active.global_position)

	_check("Thicket climbs to the ledge", await _climb(), party.active.global_position)
	await _steer(Vector3(-14, 5, -16), 60)
	_check("web stops Thicket at the top", crystals == 0 and party.active.global_position.z > -13.4,
		party.active.global_position)

	# Ember finishes, climbing the same vine.
	await _tap("switch_character")
	await _place(BESIDE_PATCH)
	_check("Ember climbs it too", await _climb(), party.active.global_position)
	rig.rotation.y = 0.0
	await _frames(2)
	await _tap("attack")
	await _frames(40)
	_check("Ember burns the web", not is_instance_valid(web), "")
	await _steer(Vector3(-14, 5, -15), 60)
	_check("crystal collected once", crystals == 1, crystals)

	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


## Jumps up leaf by leaf, then onto the ledge.
func _climb() -> bool:
	await _place(BESIDE_PATCH)
	for leaf: Node3D in patch.get_node("Leaves").get_children():
		if not await _jump_to(leaf.global_position):
			print("      missed ", leaf.name, " at ", party.active.global_position)
			return false
	return await _jump_to(Vector3(-14, 5, -12))


func _jump_to(target: Vector3) -> bool:
	var mage := party.active
	Input.action_press("jump")
	await _frames(3)
	for i in 80:
		var offset := target - mage.global_position
		rig.rotation.y = atan2(-offset.x, -offset.z)
		var near := Vector2(offset.x, offset.z).length() < 0.25
		if mage.global_position.y > target.y - 0.1 and not near:
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		await physics_frame
		if mage.is_on_floor():
			break
	_release()
	await _frames(12)
	return mage.is_on_floor() and absf(mage.global_position.y - target.y) < 0.1


func _steer(target: Vector3, frames: int) -> void:
	for i in frames:
		var offset := target - party.active.global_position
		rig.rotation.y = atan2(-offset.x, -offset.z)
		if Vector2(offset.x, offset.z).length() < 0.2:
			break
		Input.action_press("move_forward")
		await physics_frame
	_release()
	await _frames(10)


func _place(at: Vector3) -> void:
	_release()
	party.active.teleport(at)
	await _frames(10)


func _release() -> void:
	Input.action_release("move_forward")
	Input.action_release("jump")


func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(label: String, passed: bool, got: Variant) -> void:
	if not passed:
		failures += 1
	print("%s  %s (%s)" % ["ok  " if passed else "FAIL", label, got])
