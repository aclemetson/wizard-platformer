extends SceneTree
## Checks the guardian's fight in its test court: what opens it in each phase, what can be dodged,
## and what a defeat puts back.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_guardian.gd

const ARENA := preload("res://enemies/guardian/guardian_arena.tscn")

var arena: Node3D
var party: Party
var rig: CameraRig
var fight: BossFight
var failures := 0


func _initialize() -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	_run.call_deferred()


func _run() -> void:
	party = arena.get_node("Party")
	rig = arena.get_node("CameraRig")
	fight = arena.get_node("Fight")
	await _frames(10)
	await _test_waking()
	await _test_callouts()
	await _test_closed()
	await _test_knots()
	await _test_fireball()
	await _test_near_attacks()
	await _test_leap()
	await _test_lure()
	await _test_helper()
	await _test_phase_end()
	await _test_charge()
	await _test_roots()
	await _test_blight()
	await _test_heart()
	await _test_defeat()
	await _test_end()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_waking() -> void:
	fight.start(1, true)
	await _frames(5)
	var guardian: Guardian = fight.boss
	_check("it sleeps when the fight begins", guardian.state == &"wake", guardian.state)
	guardian.burn()
	_check("and can't be burned yet", guardian.knots == [true, true, true], guardian.knots)
	await _until(func() -> bool: return guardian.state != &"wake", 240)
	_check("then it wakes", guardian.state == &"move", guardian.state)
	_check("with its own music", Sound.current_music() == fight.music, "")


func _test_callouts() -> void:
	var callout: Callout = arena.get_node("Callout")
	var words: Label = callout.get_node("Line/Words")
	var who: Label = callout.get_node("Line/Who")
	for phase in [1, 2, 3]:
		var guardian := await _bring(phase, "Wraith", Vector3(0, 0.05, 9))
		words.text = ""
		await _until(func() -> bool: return words.text != "", 260)
		var expert: String = ["Ember", "Thicket", "Aria"][phase - 1]
		_check("%s speaks up in phase %d" % [expert, phase], who.text == expert and callout.is_showing(), words.text)
		guardian._open_up()


func _test_closed() -> void:
	var guardian := await _bring(1, "Wraith", Vector3(0, 0.05, 2.2))
	guardian.process_mode = Node.PROCESS_MODE_DISABLED
	_aim_at(guardian)
	_tap("attack")
	await _frames(20)
	_check("a closed guardian can't be hurt", guardian.health == guardian.full_health(), guardian.health)
	guardian.state = &"open"
	_tap("attack")
	await _frames(20)
	_check("a staff reaches an open one", guardian.health < guardian.full_health(), guardian.health)
	guardian.charm(5.0)
	_check("it can't be charmed", not guardian.is_charmed(), "")


func _test_knots() -> void:
	var guardian := await _bring(1, "Ember", Vector3(0, 0.05, -5))
	_check("it starts with three knots", guardian.knots == [true, true, true], guardian.knots)
	guardian.set_physics_process(false)
	guardian._visual.rotation.y = 0.0
	guardian.burn()
	guardian.burn()
	_check("fire from the front burns only the front one", guardian.knots == [false, true, true], guardian.knots)
	party.active.teleport(Vector3(-5, 0.05, 2.5))
	guardian.burn()
	_check("from behind its left, that one", guardian.knots == [false, false, true] and not guardian.is_open(), guardian.knots)
	party.active.teleport(Vector3(5, 0.05, 2.5))
	guardian.burn()
	_check("the last one opens it", guardian.is_open(), guardian.state)
	guardian.set_physics_process(true)
	await _until(func() -> bool: return guardian.state == &"move", 480)
	_check("it gets up with new knots", guardian.knots == [true, true, true], guardian.knots)
	_check("getting up hurts nobody", party.health == 5, party.health)


func _test_fireball() -> void:
	var guardian := await _bring(1, "Ember", Vector3(0, 0.05, 8))
	await _until(func() -> bool: return guardian.facing().z > 0.95, 200)
	_aim_at(guardian)
	_tap("special")
	await _frames(40)
	_check("a fireball burns a knot", guardian.knots == [false, true, true], guardian.knots)
	_check("but doesn't hurt it yet", guardian.health == guardian.full_health(), guardian.health)


func _test_near_attacks() -> void:
	var guardian := await _bring(1, "Ember", Vector3(0, 0.05, 3))
	await _until(func() -> bool: return guardian.state == &"windup", 300)
	_check("it slams first", guardian.attack == &"slam" and party.health == 5, guardian.attack)
	await _until(func() -> bool: return guardian.state == &"rest", 90)
	_check("standing under a slam hurts", party.health == 4, party.health)

	guardian = await _bring(1, "Ember", Vector3(0, 0.05, 3))
	await _until(func() -> bool: return guardian.state == &"windup" and guardian.state_time > 0.65, 300)
	party.active.teleport(Vector3(4.5, 0.05, 0))
	await _until(func() -> bool: return guardian.state == &"rest", 90)
	_check("stepping aside late doesn't", party.health == 5, party.health)

	guardian._near_count = 1
	await _until(func() -> bool: return guardian.state == &"windup", 300)
	_check("then it sweeps", guardian.attack == &"sweep", guardian.attack)
	await _until(func() -> bool: return guardian.state_time > 0.6, 90)
	Input.action_press("jump")
	await _until(func() -> bool: return guardian.state == &"rest", 90)
	Input.action_release("jump")
	_check("a jump clears the sweep", party.health == 5, party.health)


func _test_leap() -> void:
	var guardian := await _bring(1, "Ember", Vector3(0, 0.05, 13))
	# Held back, or it would be close before it lost its patience.
	guardian.speed = 0.01
	await _until(func() -> bool: return guardian.state == &"leap", 400)
	_check("it leaps at someone far away", guardian.state == &"leap", guardian.state)
	await _until(func() -> bool: return guardian.state == &"rest", 120)
	_check("and lands on them", guardian.global_position.z > 10.0 and party.health == 4, guardian.global_position)


func _test_lure() -> void:
	var guardian := await _bring(1, "Wraith", Vector3(0, 0.05, 8))
	var decoy: Decoy = load("res://combat/decoy.tscn").instantiate()
	decoy.position = Vector3(-6, 0.1, 0)
	arena.add_child(decoy)
	await _frames(90)
	_check("it turns to a decoy", guardian.facing().x < -0.9, guardian.facing())
	decoy.queue_free()


func _test_helper() -> void:
	var guardian := await _bring(1, "Mortis", Vector3(0, 0.05, 9))
	guardian.set_physics_process(false)
	guardian.state = &"open"
	_aim_at(guardian)
	_tap("special")
	await _until(func() -> bool: return guardian.health < guardian.full_health(), 300)
	_check("a skeleton can reach it", guardian.health < guardian.full_health(), guardian.health)
	for lure in get_nodes_in_group("lures"):
		lure.queue_free()


func _test_phase_end() -> void:
	var guardian := await _bring(1, "Ember", Vector3(0, 0.05, 9))
	guardian._open_up()
	guardian.take_damage(500)
	_check("one opening can't end two phases", guardian.phase == 2 and guardian.health == guardian.phase_health * 2, guardian.health)
	guardian.take_damage(5)
	_check("it is safe while it changes", guardian.health == guardian.phase_health * 2, guardian.health)
	await _until(func() -> bool: return guardian.state == &"move", 240)
	_check("and goes on from the middle", guardian.global_position.length() < 0.5, guardian.global_position)


func _test_charge() -> void:
	var guardian := await _bring(2, "Ember", Vector3(0, 0.05, 8))
	await _until(func() -> bool: return guardian.state == &"charge", 300)
	_check("it charges in the second phase", guardian.state == &"charge" and party.health == 5, guardian.state)
	party.active.teleport(Vector3(6, 0.05, 0))
	await _until(func() -> bool: return guardian.state == &"rest", 150)
	_check("out of its way nothing happens", party.health == 5, party.health)
	_check("the wall stops it, still closed", guardian.global_position.length() < 15.0 and not guardian.is_open(), guardian.global_position)
	guardian = await _bring(2, "Ember", Vector3(0, 0.05, 8))
	await _until(func() -> bool: return guardian.state == &"rest", 400)
	_check("in its way hurts once", party.health == 4, party.health)


func _test_roots() -> void:
	var guardian := await _bring(2, "Thicket", Vector3(0, 0.05, 7))
	guardian.snare(2.5)
	_check("roots do nothing while it walks", not guardian.is_open(), guardian.state)
	await _until(func() -> bool: return guardian.state == &"windup" and guardian.state_time > 0.3, 300)
	_aim_at(guardian)
	_tap("special")
	await _frames(20)
	_check("Thicket's roots topple a charge", guardian.is_open(), guardian.state)


func _test_blight() -> void:
	var guardian := await _bring(3, "Ember", Vector3(0, 0.05, 11))
	await _frames(90)
	_check("a ring of blight grows", guardian._patches.size() == 6, guardian._patches.size())
	guardian.process_mode = Node.PROCESS_MODE_DISABLED
	var closest := INF
	for angle in [0.0, 0.26, PI / 6.0]:
		party._safe_left = 0.0
		party.active.teleport(Vector3(0, 0.05, 11).rotated(Vector3.UP, angle))
		rig.rotation.y = angle
		Input.action_press("move_forward")
		for i in 90:
			await physics_frame
			closest = minf(closest, party.active.global_position.length())
		Input.action_release("move_forward")
	_check("nobody walks through it, not between two patches either", closest > 5.5, closest)


func _test_heart() -> void:
	var guardian := await _bring(3, "Aria", Vector3(0, 0.05, 9.5))
	await _until(func() -> bool: return guardian.state == &"lob", 300)
	_check("it lobs spores at someone outside", guardian.state == &"lob", guardian.state)
	_tap("ability")
	await _frames(10)
	var left := guardian._patches.filter(func(patch: Variant) -> bool:
		return is_instance_valid(patch) and patch.is_in_group("purifiable")).size()
	_check("Aria clears one patch", left == 5 and not guardian.is_open(), left)
	await _until(func() -> bool: return guardian.state == &"tired", 300)
	party.restore_health()
	party.active.mana.current = 100.0
	rig.rotation.y = 0.0
	Input.action_press("move_forward")
	await _until(func() -> bool: return party.active.global_position.z < 3.5, 120)
	Input.action_release("move_forward")
	_check("the way in is safe", party.active.global_position.z < 3.6 and party.health == 5, party.active.global_position)
	_tap("ability")
	await _frames(5)
	_check("and she purifies its heart", guardian.is_open(), guardian.state)
	await _until(func() -> bool: return guardian.state == &"move", 480)
	_check("the ring grows back", guardian._patches.size() == 6, guardian._patches.size())


func _test_defeat() -> void:
	await _bring(2, "Ember", Vector3(0, 0.05, 9))
	party.active.take_damage(5)
	await _frames(3)
	_check("the court goes on with the same phase", fight.boss.phase == 2 and party.health == 5, fight.boss.phase)
	fight.keeps_phase = false
	party._safe_left = 0.0
	party.active.take_damage(5)
	await _frames(3)
	_check("the game starts the fight over", fight.boss.phase == 1 and fight.boss.health == fight.boss.full_health(), fight.boss.phase)
	fight.keeps_phase = true
	_check("only one guardian is left", get_nodes_in_group("enemies").size() == 1, get_nodes_in_group("enemies").size())


func _test_end() -> void:
	var guardian := await _bring(3, "Ember", Vector3(0, 0.05, 11))
	var wins := [0]
	fight.won.connect(func() -> void: wins[0] += 1)
	guardian._open_up()
	guardian.take_damage(500)
	await _frames(240)
	_check("the last blow destroys it", wins[0] == 1 and not guardian.is_in_group("enemies"), wins[0])
	_check("and its blight goes too", get_nodes_in_group("purifiable").is_empty(), "")


## A fresh guardian in this phase, and a mage at full health and mana standing somewhere.
func _bring(phase: int, mage_name: String, at: Vector3) -> Guardian:
	party.switch_to(party.get_node(mage_name))
	party.active.teleport(at)
	party.active.mana.current = 100.0
	party._safe_left = 0.0
	party.restore_health()
	fight.start(phase)
	await _frames(5)
	return fight.boss


func _aim_at(target: Node3D) -> void:
	var offset := target.global_position - party.active.global_position
	rig.rotation.y = atan2(-offset.x, -offset.z)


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
