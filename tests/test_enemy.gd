extends SceneTree
## Checks the gloop enemy, all three attacks against it, and player health in the real arena.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_enemy.gd

const ARENA := preload("res://world/arena.tscn")
const YARD := Vector3(0, 0.05, 26)

var arena: Node3D
var party: Party
var rig: CameraRig
var failures := 0


func _initialize() -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	_run.call_deferred()


func _run() -> void:
	party = arena.get_node("Party")
	rig = arena.get_node("CameraRig")
	await _frames(60)
	_check("gloops leave a distant player alone", _gloops().size() == 4 and _farthest_from_home() < 0.4,
		_farthest_from_home())

	# Keep one gloop for the one-on-one checks.
	for spawn_name: String in ["GloopSpawn2", "GloopSpawn3", "GuardSpawn"]:
		arena.get_node(spawn_name).free()
	await _test_touch()
	await _test_defeat()
	await _test_fireball()
	await _test_snare()
	await _test_decoy_lure()
	await _test_charm()

	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_touch() -> void:
	var gloop := await _fresh_gloop()
	await _place(gloop.global_position + Vector3(0, 0, -6))
	await _frames(20)
	_check("gloop chases a mage nearby", gloop.velocity.z < -3.0, gloop.velocity)
	await _until(func() -> bool: return party.health < 5, 180)
	_check("touch costs one health", party.health == 4, party.health)
	await _frames(3)
	_check("touch knocks the mage away", party.active.velocity.z < -4.0, party.active.velocity)
	party.active.take_damage(1)
	_check("no second hit right away", party.health == 4, party.health)
	_tap("switch_character")
	await _frames(2)
	_check("health is shared between mages", party.health == 4, party.health)
	party.switch_to(party.mages[0])


func _test_defeat() -> void:
	await _place(YARD)
	for i in 4:
		await _frames(90)
		party.active.take_damage(1)
	await _frames(20)
	var spawn: Vector3 = arena.get_node("Spawn").global_position
	_check("defeat returns to the start with full health", party.health == 5 \
		and party.active.global_position.distance_to(spawn) < 0.3, party.active.global_position)
	await _frames(90)
	_check("mage is visible after the hit blinking", party.active.visual.visible, "")


func _test_fireball() -> void:
	var gloop := await _fresh_gloop()
	var deaths := [0]
	gloop.died.connect(func() -> void: deaths[0] += 1)
	for shot in 2:
		await _face_from(gloop, 6.0)
		_tap("special")
		await _frames(30)
		if shot == 0:
			_check("fireball hurts a blob", gloop.health == 1, gloop.health)
	_check("two fireballs beat it", deaths[0] == 1, deaths[0])
	await _place(Vector3(0, 0.05, 6))
	await _frames(420)
	_check("a new one appears later", _gloops().size() == 1, _gloops().size())


func _test_snare() -> void:
	party.switch_to(party.get_node("Thicket"))
	var gloop := await _fresh_gloop()
	await _face_from(gloop, 6.0)
	_tap("special")
	await _frames(12)
	_check("roots hurt it", gloop.health == 2, gloop.health)
	var held_at := gloop.global_position
	await _frames(100)
	_check("roots hold it", gloop.global_position.distance_to(held_at) < 0.1, gloop.global_position)
	await _frames(80)
	_check("then it breaks free", gloop.global_position.distance_to(held_at) > 0.5, gloop.global_position)


func _test_decoy_lure() -> void:
	party.switch_to(party.get_node("Wraith"))
	var gloop := await _fresh_gloop()
	var decoy: Decoy = load("res://combat/decoy.tscn").instantiate()
	decoy.position = gloop.global_position + Vector3(-5, 0.1, 0)
	arena.add_child(decoy)
	await _place(gloop.global_position + Vector3(4, 0, 0))
	await _frames(30)
	_check("gloop goes for the decoy, not the closer mage", gloop.velocity.x < -3.0, gloop.velocity)
	decoy.queue_free()


func _test_charm() -> void:
	var ally := await _fresh_gloop()
	var rival: Gloop = load("res://enemies/gloop/gloop.tscn").instantiate()
	rival.position = ally.global_position + Vector3(0, 0, 5)
	arena.add_child(rival)
	var health_before := party.health
	await _face_from(ally, 5.0)
	_tap("special")
	await _until(ally.is_charmed, 60)
	_check("bolt charms a blob", ally.is_charmed() and ally.health == 3, ally.health)
	await _until(func() -> bool: return rival.health < 3, 240)
	_check("charmed gloop fights another", rival.health < 3, rival.health)
	rival.queue_free()
	await _until(func() -> bool: return not ally.is_charmed(), 600)
	_check("charmed gloop never hurt the player", party.health == health_before, party.health)
	_check("charm wears off", not ally.is_charmed(), "")


## A full-health gloop standing at home.
func _fresh_gloop() -> Gloop:
	await _place(Vector3(0, 0.05, 6))
	party.restore_health()
	var spawn: EnemySpawn = arena.get_node("GloopSpawn1")
	for old in spawn.get_children():
		old.free()
	spawn._spawn()
	for mage in party.mages:
		mage.mana.current = mage.mana.maximum
	await _frames(80)
	return spawn.get_child(0)


## Stands between the gloop and the start, looking at it.
func _face_from(gloop: Gloop, distance: float) -> void:
	party.active.teleport(gloop.global_position + Vector3(0, 0.05, -distance))
	rig.rotation.y = PI
	await _frames(4)


func _place(at: Vector3) -> void:
	party.active.teleport(at)
	await _frames(5)


func _gloops() -> Array[Node]:
	return get_nodes_in_group("enemies")


func _farthest_from_home() -> float:
	var farthest := 0.0
	for gloop: Gloop in _gloops():
		farthest = maxf(farthest, gloop.global_position.distance_to(gloop.get_parent().global_position))
	return farthest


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
