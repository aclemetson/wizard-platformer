extends SceneTree
## Plays the jungle level: solves every puzzle the way it is meant to be solved, and checks that
## the shortcuts don't work.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_jungle.gd

const JUNGLE := preload("res://world/jungle/jungle.tscn")

var level: Level
var party: Party
var rig: CameraRig
var ground: Ground
var is_finished := false
var failures := 0


func _initialize() -> void:
	level = JUNGLE.instantiate()
	root.add_child(level)
	_run.call_deferred()


func _run() -> void:
	party = level.party
	rig = level.camera_rig
	ground = level.get_node("Ground")
	level.finished.connect(func(_found: int, _total: int) -> void: is_finished = true)
	await _frames(10)
	_check("there are ten crystals to find", level.total == 10, level.total)
	_test_hanging()
	_send_away_enemies()
	await _test_glade()
	await _test_spider_hollow()
	await _test_gorge()
	await _test_marsh()
	_check("six crystals don't open the gate", level.found == 6 and not level.gate.is_open, level.found)
	await _test_canopy()
	_check("seven crystals open the gate", level.gate.is_open or await _until(func() -> bool: return level.gate.is_open, 90), level.found)
	await _test_crypt()
	await _test_beetle()
	await _test_twin_plates()
	_check("every crystal was found", level.found == 10, level.found)
	await _test_temple()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


## Cocoons have to be tied to wood, and the boughs that carry vines have to reach into the banks.
func _test_hanging() -> void:
	var wood: Array[MeshInstance3D] = []
	for tree in level.get_node("Scenery").get_children():
		if tree.name.begins_with("TreeDead"):
			wood.append(tree.get_node("Wood"))
	var shapes := {}
	for mesh in wood:
		shapes[mesh] = mesh.mesh.generate_triangle_mesh()
	var cocoons := 0
	var loose: Array[String] = []
	for thing: Node3D in level.get_node("Scenery").get_children():
		if thing.name.begins_with("Cocoon"):
			cocoons += 1
			var is_tied := wood.any(func(mesh: MeshInstance3D) -> bool:
				# Straight through its knot, from above to below, there has to be a branch.
				var into := mesh.global_transform.affine_inverse()
				return not shapes[mesh].intersect_segment(into * (thing.global_position + Vector3.UP * 0.2),
						into * (thing.global_position + Vector3.DOWN * 0.2)).is_empty())
			if not is_tied:
				loose.append(thing.name)
		elif thing.name.begins_with("HangingVines"):
			for end: Vector3 in [Vector3(-8.6, 0, 0), Vector3(8.6, 0, 0)]:
				var at := thing.global_transform * end
				if ground.data.height_at(at.x, at.z) < at.y + 0.3:
					loose.append(thing.name)
	_check("everything that hangs is attached to something", cocoons > 0 and loose.is_empty(), "%d cocoons, loose: %s" % [cocoons, loose])


## The puzzles are tested in peace. The beetle and the temple guards are needed, so they stay.
func _send_away_enemies() -> void:
	for spawn: EnemySpawn in level.get_node("Enemies").get_children():
		if not spawn.name.begins_with("Temple") and spawn.name != "Rootback":
			spawn.free()


func _test_glade() -> void:
	await _be("Ember", Vector3(1.5, 0, 38))
	for step: Node3D in level.get_node("Glade").get_children():
		_check("jumps up to " + step.name, await _jump_to(step.global_position), party.active.global_position)
	_check("the glade's crystal is at the top", await _take("Glade"), party.active.global_position)


func _test_spider_hollow() -> void:
	await _be("Thicket", Vector3(49, 0, 32))
	await _steer(Vector3(59.5, 0, 32), 120)
	_check("the web stops everyone", level.has_node("Crystals/Spider") and party.active.global_position.x < 54.0, party.active.global_position)
	await _be("Ember", Vector3(46, 0, 32))
	_look_at(Vector3(54, 0, 32))
	_tap("special")
	await _until(func() -> bool: return not level.has_node("Spiders/Web"), 120)
	_check("Ember burns it", await _take("Spider"), party.active.global_position)


func _test_gorge() -> void:
	var pillar := Vector3(45.9, 1, 12)
	await _be("Thicket", Vector3(33, 0, 12))
	await _leap(pillar, 37.0, false)
	_check("a jump doesn't reach the pillar", level.has_node("Crystals/Pillar"), party.active.global_position)
	_check("after a fall you are back in the area", await _until(func() -> bool: return party.active.global_position.y > 0.5, 150)
		and party.active.global_position.x < 30.0, party.active.global_position)
	await _be("Ember", Vector3(33, 0, 12))
	await _leap(pillar, 37.0, true)
	await _steer(pillar, 60)
	await _frames(25)
	_check("Ember's dash does", not level.has_node("Crystals/Pillar"), party.active.global_position)
	await _be("Ember", Vector3(32, 0, -7))
	await _leap(Vector3(56, 1, -7), 37.0, true)
	await _frames(20)
	_check("but not all the way across", party.active.global_position.y < 0.5 or party.active.global_position.x < 37.5, party.active.global_position)
	await _frames(120)
	await _swap_across(Vector3(36.3, 0, -7), Vector3(50, 1, -7))
	_check("Wraith's decoy does", party.active.global_position.x > 48.0 and party.active.is_on_floor(), party.active.global_position)
	_check("the far bank's crystal", await _take("FarBank"), party.active.global_position)


func _test_marsh() -> void:
	await _be("Ember", Vector3(-54, 0, -4.5))
	_jump()
	await _steer(Vector3(-71, 0, -4.5), 150)
	_check("the blight throws back who isn't Aria", party.active.global_position.x > -60.0, party.active.global_position)
	party.restore_health()
	await _be("Aria", Vector3(-55.5, 0, -4.5))
	_tap("ability")
	await _frames(60)
	await _steer(Vector3(-69.5, 0, -4.5), 200)
	_check("Aria clears the way", party.active.global_position.x < -68.0, party.active.global_position)
	var flower: SunFlower = level.get_node("MarshMagic/SunFlower")
	_check("the flower keeps its crystal", not flower.get_node("Crystal").visible, "")
	party.active.mana.current = 100.0
	_tap("special")
	await _frames(70)
	_check("her light opens it", flower.get_node("Crystal").visible, "")
	var before := level.found
	_jump()
	await _steer(flower.global_position, 60)
	_check("and the crystal can be taken", level.found == before + 1, party.active.global_position)

	await _be("Aria", Vector3(-42, 0, -3))
	_tap("ability")
	await _frames(60)
	_check("Aria cleans the soil", not level.has_node("MarshMagic/SoilBlight") or not level.get_node("MarshMagic/SoilBlight").is_in_group("purifiable"), "")
	_check("Thicket's vine leads up", await _climb(level.get_node("MarshMagic/VinePatch"), Vector3(-42, 4.5, 8)), party.active.global_position)
	_check("the ledge's crystal", await _take("Ledge"), party.active.global_position)


func _test_canopy() -> void:
	_check("the stump can be climbed on a vine", await _climb(level.get_node("CanopyMagic/VinePatch"), Vector3(-45, 5, 29)), party.active.global_position)
	await _steer(Vector3(-50, 5, 29), 90)
	_check("a web guards the treetop", level.has_node("Crystals/Treetop"), party.active.global_position)
	await _steer(Vector3(-44, 5, 29), 90)
	party.switch_to(party.get_node("Ember"))
	party.active.mana.current = 100.0
	_look_at(Vector3(-50, 5, 29))
	await _frames(3)
	_tap("special")
	await _until(func() -> bool: return not level.has_node("CanopyMagic/Web"), 120)
	_check("Ember burns it, up there", await _take("Treetop"), party.active.global_position)


func _test_crypt() -> void:
	await _be("Wraith", Vector3(45, 0, -33))
	await _steer(Vector3(54, 0, -33), 120)
	_check("the spirit wall stops the others", party.active.global_position.x < 48.0, party.active.global_position)
	await _be("Mortis", Vector3(45, 0, -33))
	await _steer(Vector3(54.5, 0, -33), 150)
	_check("Mortis walks through", party.active.global_position.x > 53.0, party.active.global_position)
	await _steer(Vector3(54.5, 0, -44), 90)
	_check("the bars stop him", party.active.global_position.z > -38.5, party.active.global_position)
	await _steer(Vector3(54.5, 0, -35), 60)
	_look_at(Vector3(54.5, 0, -44))
	party.active.mana.current = 100.0
	_tap("special")
	var door: SinkingDoor = level.get_node("Crypt/CryptDoor")
	_check("his skeleton fits under them and opens the door", await _until(func() -> bool: return door.is_open, 300), "")
	await _frames(60)
	await _steer(Vector3(54.5, 0, -33), 60)
	_check("the crypt's crystal", await _take("Crypt"), party.active.global_position)


func _test_beetle() -> void:
	var wall: CrackedWall = level.get_node("Beetles/CrackedWall")
	await _be("Wraith", Vector3(-36, 0, -25))
	var beetle: Enemy = level.get_node("Enemies/Rootback").get_child(0)
	await _until(func() -> bool: return beetle.can_process(), 30)
	party.active.teleport(_on_ground(Vector3(-46.5, 0, -33)))
	_look_at(Vector3(-60, 0, -33))
	await _frames(3)
	await _project()
	await _frames(30)
	party.active.teleport(_on_ground(Vector3(-28, 0, -27)))
	var smashed := await _until(func() -> bool: return not is_instance_valid(wall) or not wall.is_in_group("breakable"), 480)
	_check("the beetle charges the decoy and breaks the wall", smashed, beetle.global_position)
	level.get_node("Enemies/Rootback").free()
	await _frames(20)
	await _be("Wraith", Vector3(-51, 0, -33))
	_check("the crystal behind it", await _take("Cracked"), party.active.global_position)


func _test_twin_plates() -> void:
	var door: SinkingDoor = level.get_node("Crypt/TwinDoor")
	await _be("Mortis", Vector3(33, 0, -30))
	_look_at(level.get_node("Crypt/TwinPlateNear").global_position)
	_tap("special")
	await _until(func() -> bool: return level.get_node("Crypt/TwinPlateNear").pressed, 200)
	_check("the skeleton holds one plate, which isn't enough", level.get_node("Crypt/TwinPlateNear").pressed and not door.is_open, "")
	party.switch_to(party.get_node("Wraith"))
	await _steer(Vector3(32.5, 0, -37.3), 120)
	party.active.mana.current = 100.0
	_look_at(Vector3(32.5, 0, -54))
	await _project()
	await _frames(25)
	_tap("ability")
	await _frames(30)
	await _steer(Vector3(32.5, 0, -54), 60)
	_check("Wraith gets to the other in time", door.is_open, party.active.global_position)
	await _be("Wraith", Vector3(20, 0, -33))
	_check("the crystal behind the door", await _take("Twin"), party.active.global_position)


func _test_temple() -> void:
	var guards: SinkingDoor = level.get_node("Temple/GuardDoor")
	await _be("Ember", Vector3(0, 0, -44))
	_check("the guards' door is shut", not guards.is_open, "")
	for spawn_name: String in ["TempleGloop", "TemplePuffcap", "TempleRootback"]:
		var enemy: Enemy = level.get_node("Enemies/" + spawn_name).get_child(0)
		enemy.take_damage(20, enemy.facing() * 2.0)
	_check("beating them opens it", await _until(func() -> bool: return guards.is_open, 60), "")
	await _frames(60)
	party.restore_health()
	await _be("Aria", Vector3(0, 0, -61))
	await _steer(Vector3(0, 0, -64.4), 60)
	party.active.mana.current = 100.0
	_tap("ability")
	await _frames(60)
	await _steer(Vector3(0, 0, -76), 160)
	_check("Aria clears the temple's path", party.active.global_position.z < -75.0, party.active.global_position)
	party.switch_to(party.get_node("Mortis"))
	await _steer(Vector3(-2, 0, -77), 60)
	await _steer(Vector3(-11, 0, -77), 120)
	_check("Mortis opens the door from behind the spirit wall", level.get_node("Temple/GhostDoor").is_open, party.active.global_position)
	await _frames(60)
	await _be("Wraith", Vector3(0, 0, -80))
	await _steer(Vector3(0, 0, -91.3), 140)
	_check("the door leads on", party.active.global_position.z < -90.0, party.active.global_position)
	await _swap_across(Vector3(0, 0, -91.3), Vector3(0, 0, -106))
	_check("Wraith crosses the chasm", party.active.global_position.z < -103.0 and party.active.is_on_floor(), party.active.global_position)
	_check("Thicket's vine leads to the top", await _climb(level.get_node("Temple/VinePatch"), Vector3(0, 7, -115)), party.active.global_position)
	party.switch_to(party.get_node("Ember"))
	party.active.mana.current = 100.0
	_look_at(Vector3(0, 7, -130))
	await _frames(3)
	_tap("special")
	await _until(func() -> bool: return not level.has_node("Temple/Web"), 120)
	await _steer(Vector3(0, 7, -132), 240)
	if not is_finished:
		_jump()
		await _frames(50)
	_check("Ember burns the last web, and the big crystal ends the level", is_finished, party.active.global_position)


func _on_ground(at: Vector3) -> Vector3:
	return Vector3(at.x, maxf(at.y, ground.data.height_at(at.x, at.z)) + 0.08, at.z)


func _be(mage_name: String, at: Vector3) -> void:
	_release()
	# Nobody could get here before an old decoy fades, so it mustn't pull Wraith back.
	for decoy: Decoy in get_nodes_in_group("lures").filter(func(lure: Node) -> bool: return lure is Decoy):
		decoy.free()
	party.switch_to(party.get_node(mage_name))
	party.active.teleport(_on_ground(at))
	party.active.mana.current = 100.0
	await _frames(20)


func _look_at(target: Vector3) -> void:
	var offset := target - party.active.global_position
	rig.rotation.y = atan2(-offset.x, -offset.z)


## Walks to a crystal and says whether that picked it up.
func _take(crystal: String) -> bool:
	if not level.has_node("Crystals/" + crystal):
		return true
	var at: Vector3 = level.get_node("Crystals/" + crystal).global_position
	await _steer(at, 200)
	await _frames(25) # It flies up before it is gone.
	return not level.has_node("Crystals/" + crystal)


func _swap_across(from: Vector3, to: Vector3) -> void:
	await _be("Wraith", from)
	_look_at(to)
	await _project()
	await _frames(25)
	_tap("ability")
	await _frames(40)


## Runs up, jumps at the edge (an x), and dashes at the top of the jump if told to.
func _leap(target: Vector3, edge: float, dash: bool) -> void:
	_look_at(target)
	Input.action_press("move_forward")
	await _until(func() -> bool: return party.active.global_position.x > edge - 0.3, 90)
	Input.action_press("jump")
	await _frames(22)
	if dash:
		_tap("ability")
	for i in 40:
		_look_at(target)
		var offset := target - party.active.global_position
		if Vector2(offset.x, offset.z).length() < 0.5:
			Input.action_release("move_forward")
		await physics_frame
	_release()


func _climb(patch: Growable, top: Vector3) -> bool:
	var first: Node3D = patch.get_node("Leaves/Leaf1")
	var out := (first.global_position - patch.global_position) * Vector3(1, 0, 1)
	var side := patch.global_basis.z * 2.4
	await _be("Thicket", patch.global_position + out * 0.9 + side)
	_tap("ability")
	await _frames(80)
	for leaf: Node3D in patch.get_node("Leaves").get_children():
		if not await _jump_to(leaf.global_position):
			print("      missed ", leaf.name, " at ", party.active.global_position, ", wanted ", leaf.global_position)
			return false
	return await _jump_to(top)


func _jump() -> void:
	Input.action_press("jump")


## Full stick towards the target from the moment of the jump, let go over it.
func _jump_to(target: Vector3) -> bool:
	var mage := party.active
	Input.action_press("jump")
	for i in 90:
		var offset := target - mage.global_position
		_look_at(target)
		if Vector2(offset.x, offset.z).length() > 0.6:
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		await physics_frame
		if i > 3 and mage.is_on_floor():
			break
	_release()
	await _frames(12)
	return mage.is_on_floor() and absf(mage.global_position.y - target.y) < 0.15


func _steer(target: Vector3, frames: int) -> void:
	for i in frames:
		var offset := target - party.active.global_position
		_look_at(target)
		if Vector2(offset.x, offset.z).length() < 0.25:
			break
		Input.action_press("move_forward")
		await physics_frame
	_release()
	await _frames(10)


func _release() -> void:
	Input.action_release("move_forward")
	Input.action_release("jump")


func _until(condition: Callable, limit: int) -> bool:
	for i in limit:
		if condition.call():
			return true
		await physics_frame
	return condition.call()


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

## Walks Wraith's decoy forwards until its steps run out, or for so many ticks.
func _project(ticks := 200, leave := true) -> void:
	var caster: DecoyCaster = party.active.get_node("DecoyCaster")
	_tap("ability")
	await _frames(2)
	Input.action_press("move_forward")
	for i in ticks:
		if not caster.is_walking:
			break
		await physics_frame
	Input.action_release("move_forward")
	if leave and caster.is_walking:
		_tap("ability")
	await _frames(2)
