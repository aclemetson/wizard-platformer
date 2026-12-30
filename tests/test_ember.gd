extends SceneTree
## Checks Ember's fireball against the dummy, the web and plain walls in the real arena.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_ember.gd

const ARENA := preload("res://world/arena.tscn")

var arena: Node3D
var ember: Mage
var rig: CameraRig
var web: Burnable
var hits := 0
var failures := 0


func _initialize() -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	_run.call_deferred()


func _run() -> void:
	ember = arena.get_node("Party/Ember")
	rig = arena.get_node("CameraRig")
	web = arena.get_node("Web")
	arena.get_node("TrainingDummy").damaged.connect(func(_amount: int) -> void: hits += 1)

	await _aim(Vector3(0, 0.05, 6), 0.0)
	await _attack()
	await _frames(40)
	_check("hits the dummy", hits == 1, hits)
	_check("fireball is gone after a hit", _fireballs() == 0, _fireballs())

	await _aim(Vector3(1.5, 0.05, 6), 0.0)
	await _attack()
	await _frames(40)
	_check("aim assist bends to a near miss", hits == 2, hits)

	await _aim(Vector3(0, 0.05, 6), PI / 4.0)
	await _attack()
	await _frames(40)
	_check("no assist when aiming well away", hits == 2, hits)

	await _frames(100)
	_check("a miss expires", _fireballs() == 0, _fireballs())

	await _attack()
	await _attack()
	_check("cooldown blocks a second shot", _fireballs() == 1, _fireballs())
	await _frames(120)

	ember.is_active = false
	await _attack()
	_check("inactive mage can't cast", _fireballs() == 0, _fireballs())
	ember.is_active = true

	await _aim(Vector3(-8, 0.05, 6), PI / 2.0)
	await _walk_forward(60)
	_check("web blocks the way", ember.global_position.x > -12.7, ember.global_position)
	await _attack()
	await _frames(5)
	_check("fireball burns the web at point blank", not web.is_in_group("burnable"), "")
	await _walk_forward(40)
	_check("way is open after burning", ember.global_position.x < -13.5, ember.global_position)
	await _frames(40)
	_check("burned web is removed", not is_instance_valid(web), "")

	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _aim(at: Vector3, yaw: float) -> void:
	ember.teleport(at)
	rig.rotation.y = yaw
	rig.snap_to_target()
	await _frames(25)


func _attack() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = "special"
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _walk_forward(frames: int) -> void:
	Input.action_press("move_forward")
	await _frames(frames)
	Input.action_release("move_forward")
	await _frames(10)


func _fireballs() -> int:
	return arena.find_children("*", "Fireball", true, false).size()


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(label: String, passed: bool, got: Variant) -> void:
	if not passed:
		failures += 1
	print("%s  %s (%s)" % ["ok  " if passed else "FAIL", label, got])
