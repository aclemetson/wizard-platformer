extends SceneTree
## Checks the staff swing every mage has, and Ember's flame dash.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_staff_and_dash.gd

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
	await _frames(10)
	await _test_staff()
	await _test_dash()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_staff() -> void:
	rig.rotation.y = -PI / 2.0
	for mage in party.mages:
		party.switch_to(mage)
		mage.mana.current = 0.0
		var gloop := await _held_gloop(Vector3(6, 0.1, 14))
		await _place(Vector3(4.4, 0.05, 14))
		_tap("attack")
		await _frames(12)
		_check("%s hits with the staff, no mana needed" % mage.name, gloop.health == 2, gloop.health)
		gloop.free()
	var far := await _held_gloop(Vector3(8, 0.1, 14))
	var behind := await _held_gloop(Vector3(2.6, 0.1, 14))
	await _place(Vector3(4.4, 0.05, 14))
	_tap("attack")
	await _frames(12)
	_check("misses what is out of reach or behind", far.health == 3 and behind.health == 3,
		[far.health, behind.health])
	far.free()
	behind.free()
	var staff: Node3D = party.active.get_node("Visual/Staff")
	_tap("attack")
	await _frames(3)
	var swinger := party.active
	_tap("switch_character")
	await _frames(3)
	_check("staff is back at rest after switching out mid-swing",
		party.active != swinger and staff.rotation.is_zero_approx(), staff.rotation)


func _test_dash() -> void:
	party.switch_to(party.get_node("Ember"))
	var ember := party.active
	ember.mana.current = 100.0
	await _place(Vector3(0, 0.05, 16))
	rig.rotation.y = -PI / 2.0
	Input.action_press("move_forward")
	await _frames(20)
	var start := ember.global_position.x
	_tap("ability")
	await _frames(12)
	Input.action_release("move_forward")
	_check("dash covers ground", ember.global_position.x - start > 3.0, ember.global_position.x - start)
	_check("dash costs mana", ember.mana.current == 75.0, ember.mana.current)
	await _frames(40)

	Input.action_press("jump")
	await _frames(10)
	_tap("ability")
	await _frames(2)
	_check("dash works in the air", ember.is_dashing(), "")
	Input.action_release("jump")
	await _frames(60)
	ember.mana.current = 100.0
	ember.teleport(Vector3(0, 18, 16))
	await _frames(2)
	_tap("ability")
	await _frames(36) # Past the cooldown, still falling.
	_tap("ability")
	await _frames(2)
	_check("only once per jump", not ember.is_dashing() and not ember.is_on_floor(),
		ember.global_position.y)
	await _frames(60)

	var gloop := await _held_gloop(Vector3(4, 0.1, 14))
	await _place(Vector3(1.8, 0.05, 14))
	var health := party.health
	Input.action_press("move_forward")
	await _frames(2)
	_tap("ability")
	await _frames(5)
	_check("dash scorches a blob", gloop.health == 2, gloop.health)
	_check("nothing hurts Ember during it", party.health == health, party.health)
	Input.action_release("move_forward")
	gloop.free()

	await _frames(60)
	var web: Burnable = arena.get_node("Web")
	await _place(Vector3(-10.5, 0.05, 6))
	rig.rotation.y = PI / 2.0
	Input.action_press("move_forward")
	await _frames(4)
	_tap("ability")
	await _frames(20)
	Input.action_release("move_forward")
	_check("dash burns through a web", not web.is_in_group("burnable") and ember.global_position.x < -13.0,
		ember.global_position.x)


## A gloop rooted in place, so only the attack is tested.
func _held_gloop(at: Vector3) -> Gloop:
	var gloop := await _gloop_at(at)
	gloop.snare(30.0)
	gloop._wait_left = 30.0
	return gloop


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
