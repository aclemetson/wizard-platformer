extends SceneTree
## Checks Ember's fire effects, and the forest scene for seeing the whole character.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_fire.gd

var arena: Node3D
var party: Party
var ember: Mage
var flame: Flame
var failures := 0


func _initialize() -> void:
	arena = load("res://world/arena.tscn").instantiate()
	root.add_child(arena)
	_run.call_deferred()


func _run() -> void:
	party = arena.get_node("Party")
	ember = party.get_node("Ember")
	flame = ember.find_child("PalmFlame", true, false)
	arena.get_node("CameraRig").rotation.y = -PI / 2.0
	await _place(Vector3(0, 0.05, 15))
	await _test_palm()
	await _test_fireball()
	await _test_dash()
	await _test_burning()
	arena.free()
	await _test_showcase()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_palm() -> void:
	var skeleton: Skeleton3D = ember.find_child("Skeleton3D", true, false)
	var hand := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("hand_L")).origin
	_check("flame burns in the hand", flame.strength > 0.95 and flame.global_position.distance_to(hand) < 0.2,
		[flame.strength, flame.global_position.distance_to(hand)])
	_check("flame stands upright", flame.global_basis.y.normalized().y > 0.99, flame.global_basis.y)
	Input.action_press("move_right")
	await _frames(30)
	Input.action_release("move_right")
	_check("flame streams back on the run", flame.global_basis.y.normalized().dot(ember.velocity.normalized()) < -0.3,
		flame.global_basis.y)
	await _frames(40)


func _test_fireball() -> void:
	await _place(Vector3(0, 0.05, 15))
	var dummy: Node3D = arena.get_node("TrainingDummy")
	dummy.take_damage(0) # Or it goes straight home, having stood idle.
	dummy.global_position = Vector3(3.4, 0.05, 15)
	await _frames(20)
	_tap("special")
	await _frames(5)
	var ball: Fireball = arena.find_children("*", "Fireball", true, false)[0]
	_check("tail points away from the flight", ball.get_node("Tail").global_basis.y.normalized().dot(ball.direction) < -0.99, "")
	await _frames(2)
	_check("casting empties the hand", flame.strength < 0.3, flame.strength)
	var burst: FireBurst = null
	for i in 20:
		await physics_frame
		if burst == null and not _bursts().is_empty():
			burst = _bursts()[0]
			_check("bursts where it hits", burst.global_position.distance_to(dummy.global_position + Vector3.UP) < 0.9,
				burst.global_position)
	_check("made a burst", burst != null, "")
	await _frames(90)
	_check("the burst cleans up", _bursts().is_empty(), "")
	_check("the hand lights again", flame.strength > 0.95, flame.strength)


func _test_dash() -> void:
	await _place(Vector3(0, 0.05, 15))
	_tap("ability")
	await _frames(8)
	var behind := 0
	var puffs := _puffs()
	for puff: Node3D in puffs:
		if (puff.global_position - ember.global_position).dot(ember.facing()) < -0.2:
			behind += 1
	_check("the dash leaves fire behind Ember", puffs.size() >= 4 and behind == puffs.size(), [puffs.size(), behind])
	await _frames(60)
	_check("the trail burns out", _puffs().is_empty(), _puffs().size())


func _test_burning() -> void:
	arena.get_node("Web").burn()
	await _frames(3)
	_check("a burning web is on fire", _bursts().size() == 1, _bursts().size())
	await _frames(120)
	_check("and the fire goes out", _bursts().is_empty() and not arena.has_node("Web"), "")


func _test_showcase() -> void:
	var show_scene: Node3D = load("res://characters/ember/showcase.tscn").instantiate()
	root.add_child(show_scene)
	await _frames(30)
	var mage: Mage = show_scene.get_node("Party").active
	_check("Ember stands in the forest", mage.is_grounded(), mage.global_position)
	mage.teleport(Vector3(30, 0.05, 0))
	await _frames(3)
	_check("can't leave the clearing", mage.global_position.x < 10.1, mage.global_position)
	show_scene.get_node("Web").burn()
	await _frames(280)
	_check("the web grows back", show_scene.find_children("*", "Burnable", true, false).size() == 1, "")
	show_scene.free()


func _bursts() -> Array[Node]:
	return arena.find_children("*", "FireBurst", true, false)


func _puffs() -> Array[Node]:
	return party.get_children().filter(func(node: Node) -> bool: return node is Flame)


func _place(at: Vector3) -> void:
	ember.teleport(at)
	await _frames(60)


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
