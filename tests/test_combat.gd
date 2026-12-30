extends SceneTree
## Checks knockback, hit pause, mana and the HUD in the real arena.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_combat.gd

const ARENA := preload("res://world/arena.tscn")

var arena: Node3D
var party: Party
var ember: Mage
var thicket: Mage
var dummy: CharacterBody3D
var bar: ProgressBar
var failures := 0


func _initialize() -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	_run.call_deferred()


func _run() -> void:
	party = arena.get_node("Party")
	ember = party.get_node("Ember")
	thicket = party.get_node("Thicket")
	dummy = arena.get_node("TrainingDummy")
	bar = arena.get_node("HUD/Panel/Rows/ManaBar")
	await _frames(20)
	await _test_hit()
	await _test_mana()
	await _test_buffer()
	await _test_switching()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_hit() -> void:
	var home := dummy.global_position
	var slowest := [1.0]
	dummy.damaged.connect(func(_amount: int) -> void:
		await process_frame
		slowest[0] = minf(slowest[0], Engine.time_scale), CONNECT_ONE_SHOT)
	_tap("special")
	await _frames(60)
	var shoved := home.z - dummy.global_position.z
	_check("hit shoves the dummy away", shoved > 0.7 and shoved < 3.0, shoved)
	_check("hit pauses the action", slowest[0] < 0.1, slowest[0])
	_check("time returns to normal", Engine.time_scale == 1.0, Engine.time_scale)
	await _frames(200)
	_check("dummy goes home", dummy.global_position.distance_to(home) < 0.1, dummy.global_position)


func _test_mana() -> void:
	var caster: AttackCaster = ember.get_node("FireballCaster")
	var refusals := [0]
	ember.mana.refused.connect(func() -> void: refusals[0] += 1)
	_check("mana starts full", ember.mana.current == ember.mana.maximum, ember.mana.current)
	_tap("special")
	await _frames(3)
	_check("fireball costs mana", ember.mana.current == 100.0 - caster.mana_cost, ember.mana.current)
	await process_frame
	_check("bar shows it", absf(bar.value - ember.mana.current) < 1.0, bar.value)
	ember.mana.current = 5.0
	await _frames(25)
	var before := _fireballs()
	_tap("special")
	await _frames(3)
	_check("no mana, no fireball", refusals[0] == 1 and _fireballs() <= before, refusals[0])
	await _frames(300)
	_check("mana refills", ember.mana.current == ember.mana.maximum, ember.mana.current)


func _test_buffer() -> void:
	arena.get_node("CameraRig").rotation.y = PI / 4.0 # Away from the dummy, so nothing pauses.
	_tap("special")
	await _frames(16)
	_tap("special")
	await _frames(2)
	_check("early press waits for the cooldown", _fireballs() == 1, _fireballs())
	await _frames(8)
	_check("then fires by itself", _fireballs() == 2, _fireballs())
	await _frames(100)


func _test_switching() -> void:
	_tap("special")
	await _frames(16)
	_tap("special")
	await _frames(1)
	_tap("switch_character")
	await _frames(100)
	_check("each mage has their own mana", thicket.mana.current == thicket.mana.maximum,
		thicket.mana.current)
	_check("HUD names the active mage",
		arena.get_node("HUD/Panel/Rows/MageName").text == "Thicket", "")
	thicket.mana.current = 0.0
	_tap("switch_previous")
	await _frames(30)
	_check("no leftover shot after switching back", _fireballs() == 0, _fireballs())
	await _frames(30)
	_check("mana refills out of play", thicket.mana.current > 5.0 and not thicket.visible,
		thicket.mana.current)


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
