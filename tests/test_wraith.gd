extends SceneTree
## Checks Wraith's decoy, which the player walks, and the swap, and crosses the wide gap with it.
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
	await _test_menu()
	await _test_limits()
	await _test_vanishing()
	await _test_gap()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_decoy() -> void:
	var wraith := party.active
	var caster: DecoyCaster = wraith.get_node("DecoyCaster")
	await _place(Vector3(-2, 0.05, 16))
	rig.rotation.y = -PI / 2.0
	wraith.visual.hide() # As if mid-blink after a hit.
	await _project(30, false)
	wraith.visual.show()
	var decoy: Decoy = _decoys()[0]
	_check("decoy appears and costs mana", _decoys().size() == 1 and wraith.mana.current == 70.0, wraith.mana.current)
	_check("decoy made mid-blink is visible", decoy.get_node("Visual").visible, "")
	_check("time stands still while it walks", paused and caster.is_walking and wraith.global_position.x < -1.9, wraith.global_position)
	_check("the player walks it", decoy.global_position.x > 0.5, decoy.global_position)
	_check("the camera goes along", rig.target == decoy and rig.global_position.x > 0.0, rig.global_position)
	var there := decoy.global_position
	await _frames(30)
	_check("it waits for the player", decoy.global_position.distance_to(there) < 0.1, decoy.global_position)
	Input.action_press("move_left")
	await _frames(30)
	Input.action_release("move_left")
	_check("it turns corners", decoy.global_position.z < there.z - 2.0, decoy.global_position)
	Input.action_press("move_forward")
	await _until(func() -> bool: return not caster.is_walking, 200)
	await _frames(5)
	_tap("ability")
	await _frames(20)
	_check("a press just too late doesn't swap", decoy.global_position.distance_to(wraith.global_position) > 5.0, "")
	_check("after 13 steps time goes on", not paused and rig.target == wraith, "")
	var walked := absf(there.x + 2.0) + absf(decoy.global_position.z - there.z) + absf(decoy.global_position.x - there.x)
	_check("and it took no more", absf(walked - 13.0) < 0.6, walked)
	_check("Wraith doesn't run on by herself", wraith.global_position.distance_to(Vector3(-2, 0, 16)) < 0.2, wraith.global_position)
	Input.action_release("move_forward")
	var reached := decoy.global_position
	_tap("ability")
	await _frames(3)
	_check("the next press swaps places", wraith.global_position.distance_to(reached) < 0.2 \
		and _decoys()[0].global_position.distance_to(Vector3(-2, 0, 16)) < 0.2, wraith.global_position)
	await _frames(200)
	_check("the one left behind fades", _decoys().is_empty(), _decoys().size())
	wraith.mana.current = 100.0
	await _project(10)
	_check("a second press leaves it where it is", not paused and _decoys().size() == 1, _decoys().size())
	await _frames(500)
	_check("an unused decoy fades too", _decoys().is_empty(), _decoys().size())
	wraith.mana.current = 100.0
	await _project(10, false)
	_tap("special")
	await _frames(3)
	_check("special calls it off and gives the mana back", not paused and _decoys().is_empty() and wraith.mana.current == 100.0,
		wraith.mana.current)


func _test_menu() -> void:
	var wraith := party.active
	await _project(10, false)
	var menu: PauseMenu = arena.find_children("*", "PauseMenu", true, false)[0]
	menu.open()
	var there: Vector3 = _decoys()[0].global_position
	Input.action_press("move_forward")
	await _frames(20)
	_check("the pause menu stops the decoy too", _decoys()[0].global_position.distance_to(there) < 0.01, "")
	menu.close()
	await _frames(20)
	Input.action_release("move_forward")
	_check("and closing it goes on with the walk", paused and _decoys()[0].global_position.distance_to(there) > 1.0, "")
	_tap("special")
	await _frames(3)
	wraith.mana.current = 100.0


func _test_limits() -> void:
	var wraith := party.active
	wraith.mana.current = 100.0
	await _place(Vector3(12, 0.05, -4))
	rig.rotation.y = 0.0
	await _project(20)
	await _frames(10)
	_check("weighs nothing on a plate", not arena.get_node("PlateLeft").pressed, "")
	_clear_decoys()
	Input.action_press("jump")
	await _frames(10)
	Input.action_release("jump")
	_tap("ability")
	await _frames(3)
	_check("can't be sent from mid-air", not paused and _decoys().is_empty(), _decoys().size())
	await _frames(60)

	wraith.mana.current = 100.0
	await _place(Vector3(-19, 0.05, 14))
	rig.rotation.y = PI / 2.0
	await _project(150)
	var taint: Corruption = get_nodes_in_group("purifiable")[0]
	_check("corruption stops it", _decoys().size() == 1 and not _decoys()[0]._is_tainted(_decoys()[0].global_position) \
		and _decoys()[0].global_position.x > taint.global_position.x, _decoys()[0].global_position)
	_clear_decoys()
	wraith.mana.current = 100.0
	await _place(Vector3(22, 0.05, 14))
	rig.rotation.y = -PI / 2.0
	await _project(100)
	_check("ghost wall stops it", _decoys()[0].global_position.x < 25.0, _decoys()[0].global_position)
	_clear_decoys()


func _clear_decoys() -> void:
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
	await _project(60) # Left halfway over the gap.
	await _frames(20)
	var halfway: Decoy = _decoys()[0]
	_check("it can't be left over a gap", halfway.global_position.z > -21.0 and halfway.has_footing(), halfway.global_position)
	halfway.free()
	party.active.mana.current = 100.0
	await _project()
	await _frames(25)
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

## Walks Wraith's decoy forwards until its steps run out, or for so many ticks.
func _project(ticks := 200, leave := true) -> void:
	var caster: DecoyCaster = party.active.get_node("DecoyCaster")
	_tap("ability")
	await _frames(2)
	Input.action_press("move_forward")
	for i in ticks:
		if not caster.is_walking:
			break
		await physics_frame
	Input.action_release("move_forward")
	if leave and caster.is_walking:
		_tap("ability")
	await _frames(2)
