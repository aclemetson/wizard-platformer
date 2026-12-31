extends SceneTree
## Checks how the first enemies fight, and what each mage can do about it, in their own clearing.
## test_enemy.gd covers what a Gloop does in the arena.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_creatures.gd

const CLEARING := preload("res://enemies/showcase.tscn")

var clearing: Node3D
var party: Party
var rig: CameraRig
var failures := 0


func _initialize() -> void:
	clearing = CLEARING.instantiate()
	root.add_child(clearing)
	_run.call_deferred()


func _run() -> void:
	party = clearing.get_node("Party")
	rig = clearing.get_node("CameraRig")
	await _frames(10)
	await _test_gloop()
	await _test_puffcap()
	await _test_puffcap_fire()
	await _test_puffcap_light()
	await _test_puffcap_charm()
	await _test_rootback_shell()
	await _test_rootback_charge()
	await _test_rootback_crash()
	await _test_rootback_roots()
	await _test_rootback_stubborn()
	await _test_respawn()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_gloop() -> void:
	var gloop: Enemy = await _bring(0, "Ember", Vector3(0, 0.05, 2))
	await _until(func() -> bool: return gloop.state == &"windup", 200)
	_check("a gloop squashes down first", gloop.state == &"windup" and party.health == 5, gloop.state)
	Input.action_press("move_right")
	await _frames(25)
	_tap("dodge")
	await _frames(30)
	Input.action_release("move_right")
	_check("dodging its leap costs nothing", party.health == 5, party.health)
	var standing: Enemy = await _bring(0, "Ember", Vector3(0, 0.05, 0))
	await _until(func() -> bool: return party.health < 5, 240)
	_check("standing there does", party.health == 4 and is_instance_valid(standing), party.health)


func _test_puffcap() -> void:
	var puffcap: Enemy = await _bring(1, "Ember", Vector3(0, 0.05, 2))
	await _until(func() -> bool: return not _spores().is_empty(), 200)
	_check("a puffcap lobs a spore", _spores().size() == 1, "")
	var start: Vector3 = _spores()[0].from - puffcap.global_position
	_check("the spore leaves from the puffcap itself", Vector2(start.x, start.z).length() < 0.3 and start.y > 0.0, start)
	await _frames(90)
	_check("which hurts who stays put", party.health == 4, party.health)
	await _until(func() -> bool: return not _spores().is_empty(), 300)
	Input.action_press("move_right")
	await _frames(80)
	Input.action_release("move_right")
	_check("and misses who walks away", party.health == 4, party.health)
	party.active.teleport(puffcap.global_position + Vector3(0, 0.05, 2.5))
	puffcap._wait_left = 5.0
	puffcap._enter(&"move")
	var gap := puffcap.global_position.distance_to(party.active.global_position)
	await _frames(40)
	_check("backs away from who comes close", puffcap.global_position.distance_to(party.active.global_position) > gap + 0.7, gap)


func _test_puffcap_fire() -> void:
	var puffcap: Enemy = await _bring(1, "Ember", Vector3(0, 0.05, 2))
	puffcap._wait_left = 9.0
	var gloop: Enemy = load("res://enemies/gloop/gloop.tscn").instantiate()
	gloop.position = puffcap.global_position + Vector3(1.4, 0, -0.5)
	clearing.add_child(gloop)
	gloop.snare(9.0)
	_aim_at(puffcap)
	_tap("special")
	await _until(func() -> bool: return puffcap.health <= 0, 60)
	_check("fire makes a puffcap go off", puffcap.health <= 0, puffcap.health)
	_check("which hurts what is next to it", gloop.health == 1, gloop.health)
	gloop.queue_free()


func _test_puffcap_light() -> void:
	await _bring(1, "Aria", Vector3(0, 0.05, 2))
	await _until(func() -> bool: return not _spores().is_empty(), 200)
	await _frames(50)
	_tap("special")
	await _frames(30)
	_check("Aria's light knocks a spore away", party.health == 5 and _spores().is_empty(), party.health)


func _test_puffcap_charm() -> void:
	var puffcap: Enemy = await _bring(1, "Wraith", Vector3(0, 0.05, 3))
	var gloop: Enemy = load("res://enemies/gloop/gloop.tscn").instantiate()
	gloop.position = puffcap.global_position + Vector3(-5, 0, 0)
	clearing.add_child(gloop)
	gloop.snare(9.0)
	_aim_at(puffcap)
	_tap("special")
	await _until(puffcap.is_charmed, 60)
	_check("a puffcap can be charmed", puffcap.is_charmed(), "")
	await _until(func() -> bool: return gloop.health < 3, 300)
	_check("then lobs spores at the others", gloop.health < 3 and party.health == 5, [gloop.health, party.health])
	gloop.queue_free()


func _test_rootback_shell() -> void:
	var rootback: Rootback = await _bring(2, "Ember", Vector3(0, 0.05, -3.2))
	rootback._wait_left = 9.0
	await _frames(60)
	_aim_at(rootback)
	_tap("attack")
	await _frames(20)
	_check("a hit from the front bounces off a rootback", rootback.health == 4, rootback.health)
	rootback.snare(9.0)
	rootback._enter(&"move")
	party.active.teleport(rootback.global_position - rootback.facing() * 1.6 + Vector3.UP * 0.05)
	_aim_at(rootback)
	await _frames(30)
	_tap("attack")
	await _frames(20)
	_check("one from behind doesn't", rootback.health == 3, rootback.health)
	rootback._get_dizzy(5.0)
	party.active.teleport(rootback.global_position + rootback.facing() * 1.6 + Vector3.UP * 0.05)
	_aim_at(rootback)
	await _frames(30)
	_tap("attack")
	await _frames(20)
	_check("when it's dizzy the front is open too", rootback.health == 2, rootback.health)


func _test_rootback_charge() -> void:
	var rootback: Rootback = await _bring(2, "Ember", Vector3(0, 0.05, 2))
	await _until(func() -> bool: return rootback.state == &"windup", 200)
	_check("it warns before it charges", rootback.state == &"windup", rootback.state)
	await _until(func() -> bool: return rootback.state == &"charge", 80)
	_check("then charges", rootback.velocity.z > 9.0, rootback.velocity)
	await _until(func() -> bool: return party.health < 5, 60)
	_check("and hurts who is in the way", party.health == 4, party.health)

	rootback = await _bring(2, "Ember", Vector3(0, 0.05, 2))
	await _until(func() -> bool: return rootback.state == &"windup", 200)
	await _frames(50)
	Input.action_press("move_right")
	_tap("dodge")
	await _frames(40)
	Input.action_release("move_right")
	_check("a side dodge gets clear", party.health == 5, party.health)
	await _until(func() -> bool: return rootback.state == &"dizzy", 90)
	_check("a missed charge leaves it dizzy", rootback.state == &"dizzy", rootback.state)


func _test_rootback_crash() -> void:
	var rootback: Rootback = await _bring(2, "Wraith", Vector3(8, 0.05, 6))
	rootback.global_position = Vector3(0, 0.1, 7)
	rootback._home = rootback.global_position
	var decoy: Decoy = load("res://combat/decoy.tscn").instantiate()
	decoy.position = Vector3(-7, 0.1, 7)
	clearing.add_child(decoy)
	await _until(func() -> bool: return rootback.state == &"charge", 300)
	_check("it charges a decoy", rootback.velocity.x < -9.0, rootback.velocity)
	await _until(func() -> bool: return rootback.state == &"dizzy", 90)
	_check("a crash makes it dizzy for longer", rootback._dizzy_for == rootback.crash_dizzy_time, rootback._dizzy_for)
	decoy.queue_free()


func _test_rootback_roots() -> void:
	var rootback: Rootback = await _bring(2, "Thicket", Vector3(0, 0.05, 2))
	await _until(func() -> bool: return rootback.state == &"charge", 300)
	rootback.snare(2.5)
	await _frames(3)
	_check("roots stop a charge", rootback.velocity.length() < 1.0 and rootback.state == &"dizzy", rootback.velocity)


func _test_rootback_stubborn() -> void:
	var rootback: Rootback = await _bring(2, "Wraith", Vector3(0, 0.05, 1))
	_aim_at(rootback)
	_tap("special")
	await _frames(40)
	_check("it can't be charmed", not rootback.is_charmed(), "")


func _test_respawn() -> void:
	clearing.bring([0, 1, 2])
	await _frames(5)
	_check("all three at once", get_nodes_in_group("enemies").size() == 3, get_nodes_in_group("enemies").size())
	get_nodes_in_group("enemies")[0].take_damage(9)
	await _frames(3)
	_check("a beaten one is out of the fight", get_nodes_in_group("enemies").size() == 2, "")
	await _frames(200)
	_check("and comes back", get_nodes_in_group("enemies").size() == 3, get_nodes_in_group("enemies").size())


## Only this kind, fresh, with a mage at full health and mana standing somewhere.
func _bring(kind: int, mage_name: String, at: Vector3) -> Enemy:
	for spore in _spores():
		spore.free()
	clearing.bring([kind])
	party.switch_to(party.get_node(mage_name))
	party.active.teleport(at)
	party.active.mana.current = 100.0
	party._safe_left = 0.0
	party.restore_health()
	await _frames(5)
	return get_nodes_in_group("enemies")[0]


func _aim_at(target: Node3D) -> void:
	var offset := target.global_position - party.active.global_position
	rig.rotation.y = atan2(-offset.x, -offset.z)


func _spores() -> Array[Node]:
	return get_nodes_in_group("swattable")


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
