extends SceneTree
## Checks the dodge every mage shares: reach, protection, and that it can't stretch a jump.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_dodge.gd

const ARENA := preload("res://world/arena.tscn")

var arena: Node3D
var party: Party
var failures := 0


func _initialize() -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	_run.call_deferred()


func _run() -> void:
	party = arena.get_node("Party")
	arena.get_node("CameraRig").rotation.y = 0.0
	await _frames(10)
	for mage in party.mages:
		party.switch_to(mage)
		await _test_reach()
	party.switch_to(party.mages[0])
	await _test_protection()
	await _test_limits()
	await _test_gap()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_reach() -> void:
	var mage := party.active
	await _place(Vector3(-4, 0.05, 15))
	Input.action_press("move_right")
	await _frames(3)
	var from := mage.global_position
	_tap("dodge")
	await _frames(2)
	_check("%s dodges" % mage.name, mage.is_dodging(), "")
	_check("with their own move", mage.get_node("Animator").state == &"dodge", mage.get_node("Animator").state)
	await _until(func() -> bool: return not mage.is_dodging(), 60)
	Input.action_release("move_right")
	var reach := mage.global_position.x - from.x
	_check("about three metres", reach > 2.9 and reach < 3.6, reach)
	await _place(Vector3(2, 0.05, 15))
	mage.face(Vector3.RIGHT)
	from = mage.global_position
	_tap("dodge")
	await _frames(30)
	_check("hops back when the stick is let go, still facing front",
		mage.global_position.x - from.x < -2.0 and mage.facing().x > 0.99, mage.global_position.x - from.x)


func _test_protection() -> void:
	await _place(Vector3(0, 0.05, 15))
	party.restore_health()
	_tap("dodge")
	await _frames(4)
	party.active.take_damage(1)
	_check("nothing hurts at the start of a dodge", party.health == 5, party.health)
	await _frames(17)
	_check("still going near the end", party.active.is_dodging(), "")
	party.active.take_damage(1, Vector3(0, 3, 0))
	_check("but the end of it isn't safe", party.health == 4, party.health)
	_check("a hit stops it", not party.active.is_dodging(), "")
	await _frames(100)


func _test_limits() -> void:
	var mage := party.active
	await _place(Vector3(0, 0.05, 15))
	Input.action_press("jump")
	await _frames(8)
	_tap("dodge")
	await _frames(3)
	Input.action_release("jump")
	_check("not in the air", not mage.is_dodging(), "")
	await _frames(60)
	_tap("dodge")
	await _frames(26)
	_tap("dodge")
	await _frames(3)
	_check("not twice in a row", not mage.is_dodging(), "")
	await _frames(40)
	var mana := mage.mana.current
	_tap("dodge")
	await _frames(3)
	_check("free", mage.mana.current >= mana, mage.mana.current)
	_tap("attack")
	await _frames(3)
	_check("no swinging halfway through", not mage.get_node("StaffSwing")._swinging, "")
	await _frames(60)


## The furthest a jump gets must not grow, or puzzles could be skipped.
func _test_gap() -> void:
	var plain := await _jump_length(false)
	var dodged := await _jump_length(true)
	_check("a dodge doesn't make a jump longer", dodged < plain + 0.3, [plain, dodged])


## Ground covered in the air by a full running jump.
func _jump_length(dodge_first: bool) -> float:
	var mage := party.active
	await _place(Vector3(-6, 0.05, 15))
	Input.action_press("move_right")
	await _frames(15)
	if dodge_first:
		_tap("dodge")
		await _frames(20)
	Input.action_press("jump")
	await _until(func() -> bool: return not mage.is_grounded(), 60)
	var from := mage.global_position.x
	await _frames(3)
	await _until(mage.is_grounded, 90)
	Input.action_release("jump")
	Input.action_release("move_right")
	return mage.global_position.x - from


func _place(at: Vector3) -> void:
	party.active.teleport(at)
	await _frames(45)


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
