extends SceneTree
## Checks Wraith's gliding decoy and swap, and crosses the wide gap with it.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_wraith.gd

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
	arena.get_node("FarCrystal").collected.connect(func() -> void: crystals += 1)
	await _frames(10)
	party.switch_to(party.get_node("Wraith"))
	await _test_decoy()
	await _test_limits()
	await _test_vanishing()
	await _test_gap()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_decoy() -> void:
	var wraith := party.active
	await _place(Vector3(-2, 0.05, 16))
	rig.rotation.y = -PI / 2.0
	wraith.visual.hide() # As if mid-blink after a hit.
	_tap("ability")
	await _frames(3)
	wraith.visual.show()
	_check("decoy appears and costs mana", _decoys().size() == 1 and wraith.mana.current == 70.0,
		wraith.mana.current)
	_check("decoy made mid-blink is visible", _decoys()[0].get_node("Visual").visible, "")
	await _frames(100)
	var reached: Vector3 = _decoys()[0].global_position
	_check("it glides 13 m and hovers", absf(reached.x - 11.0) < 0.5 and absf(reached.y) < 0.2, reached)
	_tap("ability")
	await _frames(3)
	_check("second press swaps places", wraith.global_position.distance_to(reached) < 0.2 \
		and _decoys()[0].global_position.distance_to(Vector3(-2, 0, 16)) < 0.2, wraith.global_position)
	await _frames(200)
	_check("the one left behind fades", _decoys().is_empty(), _decoys().size())
	_tap("ability")
	await _frames(520)
	_check("an unused decoy fades too", _decoys().is_empty(), _decoys().size())


func _test_limits() -> void:
	var wraith := party.active
	wraith.mana.current = 100.0
	await _place(Vector3(12, 0.05, -4))
	rig.rotation.y = 0.0
	_tap("ability")
	await _frames(20)
	_check("weighs nothing on a plate", not arena.get_node("PlateLeft").pressed, "")
	for decoy in _decoys():
		decoy.free()
	Input.action_press("jump")
	await _frames(10)
	Input.action_release("jump")
	_tap("ability")
	await _frames(3)
	_check("can't be sent from mid-air", _decoys().is_empty(), _decoys().size())
	await _frames(60)

	wraith.mana.current = 100.0
	await _place(Vector3(-19, 0.05, 14))
	rig.rotation.y = PI / 2.0
	_tap("ability")
	await _frames(100)
	_check("corruption dispels it", _decoys().is_empty(), _decoys().size())
	await _place(Vector3(22, 0.05, 14))
	rig.rotation.y = -PI / 2.0
	_tap("ability")
	await _frames(100)
	_check("ghost wall stops it", _decoys()[0].global_position.x < 25.0, _decoys()[0].global_position)
	for decoy in _decoys():
		decoy.free()


func _test_vanishing() -> void:
	var wraith := party.active
	wraith.mana.current = 100.0
	await _place(Vector3(0, 0.05, 15))
	rig.rotation.y = -PI / 2.0
	var gloop: Gloop = load("res://enemies/gloop/gloop.tscn").instantiate()
	gloop.position = Vector3(5, 0.1, 15)
	arena.add_child(gloop)
	await _frames(20)
	_check("a blob sees her", gloop._target() == wraith, gloop._target())
	var mesh: MeshInstance3D = wraith.get_node("Visual/Wraith").find_children("*", "MeshInstance3D", true, false)[0]
	var worn := mesh.material_override
	_tap_real("dodge")
	await _frames(6)
	_check("a dodge makes her vanish", wraith.is_unseen and mesh.material_override != worn, "")
	_check("and the blob loses her", gloop._target() == null, gloop._target())
	await _frames(80)
	_check("she comes back", not wraith.is_unseen and mesh.material_override == worn, "")
	_tap_real("dodge")
	await _frames(6)
	_check("not twice in a row", not wraith.is_unseen, "")
	await _frames(140)
	_tap_real("dodge")
	await _frames(30)
	_check("later she can again", wraith.is_unseen, "")
	_tap("attack")
	await _frames(4)
	_check("a swing gives her away", not wraith.is_unseen, "")
	await _frames(150)
	_tap_real("dodge")
	await _frames(6)
	party.switch_to(party.get_node("Ember"))
	await _frames(3)
	_check("switching ends it", not wraith.is_unseen and mesh.material_override == worn, "")
	gloop.free()
	await _frames(40)


## For what is read with is_action_just_pressed().
func _tap_real(action: StringName) -> void:
	Input.action_press(action)
	await physics_frame
	await physics_frame
	Input.action_release(action)


func _test_gap() -> void:
	# Ember's best try: run, jump at the edge, dash at the top.
	party.switch_to(party.get_node("Ember"))
	await _place(Vector3(0, 0.05, -14))
	rig.rotation.y = 0.0
	Input.action_press("move_forward")
	await _until(func() -> bool: return party.active.global_position.z < -19.8, 120)
	Input.action_press("jump")
	await _frames(26)
	_tap("ability")
	var furthest := 0.0
	for i in 60:
		await physics_frame
		if party.active.global_position.y > -0.5:
			furthest = minf(furthest, party.active.global_position.z)
	Input.action_release("jump")
	Input.action_release("move_forward")
	_check("gap is too wide for Ember's jump and dash", furthest > -30.4 and furthest < -26.0, furthest)

	await _frames(90)
	party.switch_to(party.get_node("Wraith"))
	party.active.mana.current = 100.0
	await _place(Vector3(0, 0.05, -19.3))
	rig.rotation.y = 0.0
	_tap("ability")
	await _frames(95)
	_tap("ability")
	await _frames(20)
	_check("Wraith swaps across", party.active.global_position.z < -31.0 and party.active.is_on_floor(),
		party.active.global_position)
	await _walk(Vector3(0, 0, -36), 90)
	_check("and takes the crystal", crystals == 1, party.active.global_position)


func _decoys() -> Array[Node]:
	return arena.find_children("*", "Decoy", true, false)


func _place(at: Vector3) -> void:
	party.active.teleport(at)
	await _frames(8)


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
