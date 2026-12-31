extends SceneTree
## Checks that the finished mages' models move with what the mage does.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_animation.gd

const ARENA := preload("res://world/arena.tscn")

var arena: Node3D
var party: Party
var mage: Mage
var animator: MageAnimator
var skeleton: Skeleton3D
var sole: Vector3
var failures := 0


func _initialize() -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	_run.call_deferred()


func _run() -> void:
	party = arena.get_node("Party")
	arena.get_node("CameraRig").rotation.y = 0.0
	await _become("Ember", Vector2(0.095, 0.17))
	_test_setup()
	await _test_starting_on_the_ground()
	await _test_running()
	await _test_jump()
	await _test_swing()
	await _test_fireball()
	await _test_dash()
	await _test_hurt()
	await _test_switching()
	await _become("Thicket", Vector2(0.17, 0.2))
	_test_setup()
	await _test_running()
	await _test_jump()
	await _test_swing()
	await _test_roots()
	await _test_growing()
	await _test_hurt()
	await _become("Wraith", Vector2(0.1, 0.18))
	await _test_body()
	await _test_moth()
	await _test_decoy()
	await _test_hurt()
	await _become("Mortis", Vector2(0.1, 0.23))
	await _test_body()
	await _test_lantern()
	await _test_raising()
	await _test_hurt()
	await _become("Aria", Vector2(0.09, 0.36))
	await _test_body()
	await _test_sleeves()
	await _test_light()
	await _test_blessing()
	await _test_hurt()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


## toe is where the left foot's toes touch the ground: sideways and forward.
func _become(mage_name: String, toe: Vector2) -> void:
	print("-- ", mage_name)
	mage = party.get_node(mage_name)
	party.switch_to(mage)
	animator = mage.get_node("Animator")
	skeleton = animator.model.find_child("Skeleton3D")
	sole = Vector3(toe.x, 0.0, toe.y)
	await _place()


func _test_setup() -> void:
	var wrong: Array[String] = []
	for mesh: MeshInstance3D in animator.model.find_children("*", "MeshInstance3D", true, false):
		if mesh.layers != 2:
			wrong.append(mesh.name)
	_check("model stays out of the landing shadow", wrong.is_empty(), wrong)
	_check("old body is hidden", not mage.get_node("Visual/Body").visible, "")
	_check("model faces the way the mage does", _toe().dot(mage.facing()) > 0.0, _toe())


## A slow first frame can land the mage before the animator ever looks, so it never sees a fall.
func _test_starting_on_the_ground() -> void:
	var other: Mage = load("res://characters/ember/ember.tscn").instantiate()
	other.is_active = false
	other._grounded = true
	other.set_physics_process(false)
	arena.add_child(other)
	await _frames(5)
	var playing: String = other.get_node("Animator")._tree["parameters/state/current_state"]
	_check("moves from the start without falling first", playing == "ground", playing)
	other.free()


func _test_running() -> void:
	var still := await _watch(60)
	_check("legs rest when standing", still.swing < 0.05, still.swing)
	_check("feet are on the ground when standing", absf(still.low) < 0.05, still.low)
	Input.action_press("move_right")
	await _frames(20)
	var running := await _watch(40)
	Input.action_release("move_right")
	_check("legs stride when running", running.swing > 0.5, running.swing)
	_check("feet touch the ground when running", absf(running.low) < 0.08, running.low)
	await _frames(40)
	still = await _watch(30)
	_check("legs stop when the mage stops", still.swing < 0.05, still.swing)


func _test_jump() -> void:
	await _place()
	var standing := _bone("hips").y - mage.global_position.y
	Input.action_press("jump")
	await _frames(8)
	_check("rises", animator.state == &"rise", animator.state)
	await _frames(24)
	_check("then falls", animator.state == &"fall", animator.state)
	Input.action_release("jump")
	var lowest := INF
	for i in 40:
		await process_frame
		if mage.is_grounded():
			lowest = minf(lowest, _bone("hips").y - mage.global_position.y)
	_check("bends its knees on landing", lowest < standing - 0.05, [lowest, standing])
	_check("back on the ground", animator.state == &"ground", animator.state)


func _test_swing() -> void:
	await _place()
	var rest := _staff_tip()
	_tap("attack")
	var reach := 0.0
	for i in 14:
		await process_frame
		reach = maxf(reach, (_staff_tip() - mage.global_position).dot(mage.facing()))
	_check("staff swings out in front", reach > 0.8, reach)
	await _frames(40)
	_check("staff comes back", _staff_tip().distance_to(rest) < 0.2, _staff_tip().distance_to(rest))


func _test_fireball() -> void:
	mage.mana.current = 100.0
	_tap("special")
	var reach := 0.0
	for i in 10:
		await process_frame
		reach = maxf(reach, (_bone("hand_L") - mage.global_position).dot(mage.facing()))
	_check("hand throws the fireball", reach > 0.3, reach)
	await _frames(50)


func _test_dash() -> void:
	await _place()
	_tap("ability")
	await _frames(5)
	_check("dashes", animator.state == &"dash", animator.state)
	await _frames(40)


func _test_roots() -> void:
	await _place()
	mage.mana.current = 100.0
	var standing := _bone("hips").y
	_tap("special")
	var lowest := INF
	var flare := 0.0
	for i in 20:
		await process_frame
		lowest = minf(lowest, _bone("hips").y)
		flare = maxf(flare, skeleton.get_bone_pose_scale(skeleton.find_bone("sprout")).y)
	_check("drops its weight onto the staff", lowest < standing - 0.05, [lowest, standing])
	_check("seedling flares up", flare > 1.3, flare)
	var snares := arena.find_children("*", "RootSnare", true, false)
	_check("roots come up", snares.size() == 1 and snares[0].get_node("Roots").get_child_count() > 5, snares)
	await _frames(190)
	_check("roots go away", arena.find_children("*", "RootSnare", true, false).is_empty(), "")
	var size := skeleton.get_bone_pose_scale(skeleton.find_bone("sprout")).y
	_check("seedling settles", absf(size - 1.0) < 0.05, size)


func _test_growing() -> void:
	await _place()
	var patch: Growable = arena.get_node("VinePatch")
	mage.teleport(patch.global_position + Vector3(2.5, 0.1, 2.5))
	await _frames(30)
	mage.mana.current = 100.0
	var rest := _bone("hand_L").y
	_tap("ability")
	await _frames(45)
	_check("raises a hand to lift the vine", _bone("hand_L").y > rest + 0.2, _bone("hand_L").y - rest)
	await _frames(60)


func _test_body() -> void:
	_test_setup()
	await _test_running()
	await _test_jump()
	await _test_swing()


func _test_moth() -> void:
	await _place()
	mage.mana.current = 100.0
	_tap("special")
	await _frames(4)
	_check("a moth flies off", arena.find_children("*", "CharmBolt", true, false).size() == 1, "")
	await _frames(4)
	var palm := skeleton.find_bone("palm")
	_check("the one in the hand is gone", skeleton.get_bone_pose_scale(palm).x < 0.2, skeleton.get_bone_pose_scale(palm))
	await _frames(90)
	_check("another one comes", skeleton.get_bone_pose_scale(palm).x > 0.9, skeleton.get_bone_pose_scale(palm))


func _test_decoy() -> void:
	await _place()
	arena.get_node("CameraRig").rotation.y = PI / 2.0
	mage.mana.current = 100.0
	var upright := _lean()
	_tap("ability")
	await _frames(2)
	Input.action_press("move_forward")
	await _frames(20)
	var decoys := arena.find_children("*", "Decoy", true, false)
	var moves: AnimationPlayer = decoys[0].find_child("Moves", true, false)
	_check("the decoy runs", moves.current_animation == "run", moves.current_animation)
	var copy: Skeleton3D = decoys[0].find_child("Skeleton3D", true, false)
	var before := copy.get_bone_pose_rotation(copy.find_bone("thigh_L"))
	await _frames(8)
	_check("on its own legs", before.angle_to(copy.get_bone_pose_rotation(copy.find_bone("thigh_L"))) > 0.1, "")
	Input.action_release("move_forward")
	await _frames(20)
	_check("then stands", moves.current_animation == "idle", moves.current_animation)
	_tap("ability")
	await _frames(24)
	_check("Wraith takes a bow when it stands", _lean() > upright + 0.3, [_lean(), upright])
	decoys[0].vanish()
	arena.get_node("CameraRig").rotation.y = 0.0
	await _frames(60)


func _test_lantern() -> void:
	Input.action_press("move_right")
	var least := 1.0
	for i in 50:
		await process_frame
		least = minf(least, -_direction("lantern").y)
	Input.action_release("move_right")
	_check("the lantern hangs down on the run", least > 0.5, least)
	await _frames(60)
	_check("and settles", -_direction("lantern").y > 0.95, _direction("lantern"))


func _test_raising() -> void:
	await _place()
	mage.mana.current = 100.0
	_tap("special")
	await _frames(5)
	var low := _bone("hand_L").y
	await _frames(20)
	_check("draws the skeleton up by hand", _bone("hand_L").y > low + 0.4, [low, _bone("hand_L").y])
	await _frames(50)
	var rest := _staff_tip()
	_tap("special")
	await _frames(14)
	_check("points where it should go", (_staff_tip() - rest).dot(mage.facing()) > 0.3, _staff_tip() - rest)
	for skeleton_out in arena.find_children("*", "Skeleton", true, false):
		skeleton_out.queue_free()
	await _frames(40)


func _test_sleeves() -> void:
	await _place()
	_check("sleeves hang", -_direction("sleeve_L").y > 0.95, _direction("sleeve_L"))
	mage.mana.current = 100.0
	_tap("special")
	await _frames(24)
	_check("and still do with the arms up", _bone("hand_L").y - mage.global_position.y > 1.3 \
		and -_direction("sleeve_L").y > 0.7, [_bone("hand_L").y, _direction("sleeve_L")])
	await _frames(80)


func _test_light() -> void:
	await _place()
	mage.mana.current = 100.0
	_tap("special")
	await _frames(12)
	var palm := skeleton.find_bone("palm")
	_check("the light in the hand flares", skeleton.get_bone_pose_scale(palm).x > 1.3, skeleton.get_bone_pose_scale(palm))
	await _frames(110)
	_check("and settles", absf(skeleton.get_bone_pose_scale(palm).x - 1.0) < 0.05, skeleton.get_bone_pose_scale(palm))


func _test_blessing() -> void:
	var taint: Corruption = arena.get_node("Corruption")
	mage.teleport(taint.global_position + taint.global_basis.z * 5.0 + Vector3.UP * 0.1)
	await _frames(30)
	mage.mana.current = 100.0
	var rest := (_bone("hand_L") - mage.global_position).dot(mage.facing())
	_tap("ability")
	await _frames(38)
	var reach := (_bone("hand_L") - mage.global_position).dot(mage.facing())
	_check("holds a hand out over the ground", reach > rest + 0.1, [reach, rest])
	await _frames(60)


func _test_hurt() -> void:
	await _place()
	var upright := _lean()
	mage.take_damage(1, Vector3(0, 3, 3))
	await _frames(8)
	_check("rocks back when hit", _lean() < upright - 0.1, [_lean(), upright])
	await _frames(150)


func _test_switching() -> void:
	await _place()
	var rest := _staff_tip()
	_tap("attack")
	await _frames(4)
	party.switch_to(party.get_node("Thicket"))
	await _frames(10)
	party.switch_to(mage)
	await _frames(3)
	_check("an old swing doesn't carry on after switching", _staff_tip().distance_to(rest) < 0.2,
		_staff_tip().distance_to(rest))


## How far the left thigh turns, in radians, and the lowest either sole gets.
func _watch(frames: int) -> Dictionary:
	var least := INF
	var most := -INF
	var low := INF
	for i in frames:
		await process_frame
		var thigh := _bone("shin_L") - _bone("thigh_L")
		var angle := atan2(thigh.dot(mage.facing()), -thigh.y)
		least = minf(least, angle)
		most = maxf(most, angle)
		for side: String in ["L", "R"]:
			var bone := skeleton.find_bone("foot_" + side)
			var toe := skeleton.get_bone_global_rest(bone).affine_inverse() * (sole * Vector3(1 if side == "L" else -1, 1, 1))
			var point := skeleton.global_transform * skeleton.get_bone_global_pose(bone) * toe
			low = minf(low, point.y - mage.global_position.y)
	return {swing = most - least, low = low}


func _bone(bone_name: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone_name)).origin


## Which way a bone points.
func _direction(bone_name: String) -> Vector3:
	return (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone_name))).basis.y.normalized()


func _toe() -> Vector3:
	var foot := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("foot_L"))
	return foot.basis.y


func _lean() -> float:
	return (_bone("head") - _bone("hips")).normalized().dot(mage.facing())


func _staff_tip() -> Vector3:
	var staff := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("staff"))
	return staff * Vector3(0, 0.6, 0)


func _place() -> void:
	mage.teleport(Vector3(0, 0.05, 15))
	mage.visual.rotation.y = 0.0
	await _frames(40)


func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(what: String, ok: bool, got: Variant) -> void:
	print(("ok    " if ok else "FAIL  ") + what + ("" if ok else "  got: %s" % str(got)))
	if not ok:
		failures += 1
