extends SceneTree
## Checks swapping between mages in the real arena.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_switching.gd

const ARENA := preload("res://world/arena.tscn")

var arena: Node3D
var party: Party
var ember: Mage
var thicket: Mage
var rig: CameraRig
var failures := 0


func _initialize() -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	_run.call_deferred()


func _run() -> void:
	party = arena.get_node("Party")
	ember = party.get_node("Ember")
	thicket = party.get_node("Thicket")
	rig = arena.get_node("CameraRig")
	await _frames(10)
	_check("starts as Ember alone", party.active == ember and _only_active_in_play(), party.active)

	await _test_running_switch()
	await _test_attack_belongs_to_ember()
	await _test_mid_air_switch()
	await _test_no_free_air_jump()
	await _test_respawn_after_switch()
	await _test_picking_mages()

	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_running_switch() -> void:
	rig.rotation.y = 0.8
	Input.action_press("move_forward")
	await _frames(20)
	var position := ember.global_position
	var velocity := ember.velocity
	_tap("switch_character")
	await _frames(1)
	_check("switches to Thicket", party.active == thicket and _only_active_in_play(), party.active)
	_check("keeps position", thicket.global_position.distance_to(position) < 0.3,
		thicket.global_position)
	_check("keeps momentum", thicket.velocity.distance_to(velocity) < 0.5, thicket.velocity)
	_check("keeps facing", absf(angle_difference(thicket.visual.rotation.y, 0.8)) < 0.05,
		thicket.visual.rotation.y)
	_check("camera keeps its angle and follows Thicket",
		is_equal_approx(rig.rotation.y, 0.8) and rig.target == thicket, rig.rotation.y)
	var ember_stopped_at := ember.global_position
	await _frames(20)
	_check("Thicket runs on", thicket.velocity.length() > 6.9, thicket.velocity)
	_check("hidden Ember stays put", ember.global_position == ember_stopped_at, "")
	Input.action_release("move_forward")
	await _frames(15)


func _test_attack_belongs_to_ember() -> void:
	_tap("special")
	await _frames(3)
	_check("Thicket can't throw fireballs", _fireballs() == 0, _fireballs())
	_tap("switch_previous")
	await _frames(3)
	_check("switches back to Ember", party.active == ember and _only_active_in_play(), party.active)
	_tap("special")
	await _frames(3)
	_check("Ember still can", _fireballs() == 1, _fireballs())


func _test_mid_air_switch() -> void:
	party.active.teleport(Vector3(-4, 0.05, 14))
	await _frames(10)
	Input.action_press("jump")
	var peak := 0.0
	for i in 50:
		if i == 8:
			_tap("switch_character")
		await physics_frame
		peak = maxf(peak, party.active.global_position.y)
	Input.action_release("jump")
	_check("jump carries through a switch", party.active == thicket and absf(peak - 2.5) < 0.2, peak)


## Ember leaves play standing on the ground, then comes back in mid-air. That must not count
## as standing.
func _test_no_free_air_jump() -> void:
	await _become(ember)
	ember.teleport(Vector3(-4, 0.05, 14))
	await _frames(10)
	await _become(thicket)
	thicket.teleport(Vector3(-4, 9, 14))
	await _frames(12)
	_tap("switch_previous")
	await _frames(1)
	Input.action_press("jump")
	await _frames(3)
	_check("no free jump from a mid-air switch", party.active == ember and ember.velocity.y < 0.0,
		ember.velocity.y)
	Input.action_release("jump")
	await _frames(60)


func _test_respawn_after_switch() -> void:
	await _become(thicket)
	thicket.teleport(Vector3(30, 0, 0))
	await _frames(90)
	var spawn: Vector3 = arena.get_node("Spawn").global_position
	_check("Thicket respawns after a fall", thicket.global_position.distance_to(spawn) < 0.3,
		thicket.global_position)


func _test_picking_mages() -> void:
	for i in party.mages.size():
		_tap("mage_%d" % (i + 1))
		await _frames(2)
		_check("number key %d" % (i + 1), party.active == party.mages[i], party.active.name)
	_tap("switch_character")
	await _frames(2)
	_check("next wraps to the first mage", party.active == party.mages[0], party.active.name)
	_tap("switch_previous")
	await _frames(2)
	_check("previous wraps to the last mage", party.active == party.mages[-1], party.active.name)


func _become(mage: Mage) -> void:
	party.switch_to(mage)
	await _frames(3)


func _only_active_in_play() -> bool:
	for mage in party.mages:
		var in_play := mage.visible and mage.can_process()
		if in_play != (mage == party.active):
			return false
	return true


func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)


func _fireballs() -> int:
	return arena.find_children("*", "Fireball", true, false).size()


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(label: String, passed: bool, got: Variant) -> void:
	if not passed:
		failures += 1
	print("%s  %s (%s)" % ["ok  " if passed else "FAIL", label, got])
