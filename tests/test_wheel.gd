extends SceneTree
## Checks the mage wheel: tap against hold, choosing, cancelling, and time always recovering.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_wheel.gd

const ARENA := preload("res://world/arena.tscn")

var arena: Node3D
var party: Party
var rig: CameraRig
var wheel: MageWheel
var failures := 0


func _initialize() -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	_run.call_deferred()


func _run() -> void:
	party = arena.get_node("Party")
	rig = arena.get_node("CameraRig")
	wheel = arena.get_node("HUD/MageWheel")
	await _frames(20)
	await _test_tap_and_hold()
	await _test_choosing()
	await _test_blocking()
	await _test_time()
	await _test_mid_jump()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_tap_and_hold() -> void:
	_send("switch_character", true)
	await _frames(5)
	_check("wheel stays shut at first", not wheel.is_open and Engine.time_scale == 1.0, "")
	_send("switch_character", false)
	await _frames(2)
	_check("a tap goes to the next mage", party.active == party.mages[1], party.active.name)
	await _open()
	_check("holding opens it and slows time", wheel.is_open and wheel.visible \
		and is_equal_approx(Engine.time_scale, 0.15), Engine.time_scale)
	_send("switch_character", false)
	await _frames(2)
	_check("letting go without choosing keeps the mage", party.active == party.mages[1] \
		and not wheel.is_open and Engine.time_scale == 1.0, party.active.name)


func _test_choosing() -> void:
	for i in party.mages.size():
		party.switch_to(party.mages[(i + 2) % 5])
		await _open()
		_point(Vector2.from_angle(i * TAU / 5.0 - PI / 2.0) * 80.0)
		await _frames(2)
		_send("switch_character", false)
		await _frames(2)
		_check("mouse picks %s" % party.mages[i].name, party.active == party.mages[i],
			party.active.name)
	await _open()
	Input.action_press("camera_right")
	await _frames(3)
	Input.action_release("camera_right")
	await _frames(3)
	_send("switch_character", false)
	await _frames(2)
	_check("stick picks the mage on the right, even once let go", party.active == party.mages[1],
		party.active.name)


func _test_blocking() -> void:
	party.switch_to(party.mages[0])
	var yaw := rig.rotation.y
	await _open()
	_point(Vector2(90, 0))
	Input.action_press("camera_right")
	for action: StringName in [&"attack", &"special", &"ability"]:
		_send(action, true)
		_send(action, false)
	await _frames(10)
	Input.action_release("camera_right")
	_check("camera holds still", rig.rotation.y == yaw, rig.rotation.y)
	_check("spells are blocked", party.active.mana.current == 100.0 \
		and not party.active.is_dashing(), party.active.mana.current)
	_send("release_mouse", true)
	_send("release_mouse", false)
	await _frames(2)
	_check("Esc closes it", not wheel.is_open and Engine.time_scale == 1.0, Engine.time_scale)
	_send("switch_character", false)
	await _frames(2)
	_check("and nobody changes", party.active == party.mages[0], party.active.name)
	Input.action_press("camera_right")
	await _frames(3)
	Input.action_release("camera_right")
	_check("camera works again", rig.rotation.y != yaw, rig.rotation.y)
	_send("special", true)
	_send("special", false)
	await _frames(4)
	_check("spells work again", party.active.mana.current == 80.0, party.active.mana.current)
	await _frames(90) # Let the fireball land, so its hit pause is over.


func _test_time() -> void:
	await _open()
	party.active.take_damage(1)
	await _frames(2)
	_check("a hit still pauses the action", is_equal_approx(Engine.time_scale, 0.05),
		Engine.time_scale)
	await _frames(20)
	_check("then the wheel's slow motion returns", is_equal_approx(Engine.time_scale, 0.15),
		Engine.time_scale)
	_send("switch_character", false)
	await _frames(2)
	_check("and normal speed after that", Engine.time_scale == 1.0, Engine.time_scale)

	await _frames(100)
	party.health = 1
	await _open()
	party.active.take_damage(1)
	await _frames(20)
	_check("defeat closes the wheel", not wheel.is_open and rig.look_enabled \
		and Engine.time_scale == 1.0, Engine.time_scale)
	_send("switch_character", false)

	await _open()
	wheel.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check("losing the window closes it", not wheel.is_open and Engine.time_scale == 1.0,
		Engine.time_scale)
	_send("switch_character", false)
	await _frames(100)


func _test_mid_jump() -> void:
	party.switch_to(party.mages[0])
	Input.action_press("jump")
	await _frames(3)
	await _open()
	_point(Vector2(0, -80).rotated(TAU / 5.0 * 2.0))
	await _frames(20)
	_send("switch_character", false)
	await _frames(1)
	Input.action_release("jump")
	_check("works mid-jump", party.active == party.mages[2] and not party.active.is_on_floor() \
		and party.active.global_position.y > 0.3, party.active.global_position.y)


func _open() -> void:
	_send("switch_character", true)
	await _frames(16)


func _point(travel: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = travel
	event.screen_relative = travel
	Input.parse_input_event(event)


func _send(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


## Drawn frames, which keep coming at the normal rate in slow motion.
func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check(label: String, passed: bool, got: Variant) -> void:
	if not passed:
		failures += 1
	print("%s  %s (%s)" % ["ok  " if passed else "FAIL", label, got])
