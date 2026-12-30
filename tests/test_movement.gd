extends SceneTree
## Drives the real arena with simulated input and checks how the mage moves.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_movement.gd

const ARENA := preload("res://world/arena.tscn")
const FLAT := Vector3(-12, 0.05, 14)
const ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right", &"jump"
]

var arena: Node3D
var mage: Mage
var rig: CameraRig
var failures := 0


func _initialize() -> void:
	arena = ARENA.instantiate()
	root.add_child(arena)
	_run.call_deferred()


func _run() -> void:
	mage = arena.get_node("Party/Ember")
	rig = arena.get_node("CameraRig")
	await _test_run()
	await _test_camera_relative()
	await _test_jump_heights()
	await _test_coyote_time()
	await _test_jump_buffer()
	await _test_platforms()
	await _test_inactive()
	await _test_respawn()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_run() -> void:
	await _place(FLAT)
	Input.action_press("move_forward")
	await _frames(30)
	_check("reaches run speed", is_equal_approx(-mage.velocity.z, mage.run_speed), mage.velocity)
	Input.action_release("move_forward")
	await _frames(15)
	_check("stops when released", mage.velocity.length() < 0.01, mage.velocity)


func _test_camera_relative() -> void:
	await _place(FLAT)
	rig.rotation.y = -PI / 2.0
	Input.action_press("move_forward")
	await _frames(20)
	_check("forward follows the camera", mage.velocity.x > 6.9, mage.velocity)
	_check("faces where it runs", absf(angle_difference(mage.visual.rotation.y, -PI / 2.0)) < 0.1,
		mage.visual.rotation.y)
	rig.rotation.y = 0.0


func _test_jump_heights() -> void:
	await _place(FLAT)
	var full: float = await _jump_peak(60)
	_check("full jump height", absf(full - mage.jump_height) < 0.25, full)
	await _place(FLAT)
	var short: float = await _jump_peak(3)
	_check("tapping gives a shorter jump", short < full * 0.6 and short > 0.3, short)


func _test_coyote_time() -> void:
	_check("jump just after a ledge works", await _jump_after_ledge(4), "4 frames late")
	_check("jump long after a ledge fails", not await _jump_after_ledge(12), "12 frames late")


func _test_jump_buffer() -> void:
	_check("jump just before landing works", await _jump_before_landing(0.6), "0.6 m up")
	_check("jump long before landing fails", not await _jump_before_landing(3.5), "3.5 m up")


func _test_platforms() -> void:
	_check("step 1 to step 2", await _hop(Vector3(6, 1.05, -4), 3.0), mage.global_position)
	_check("across the gap", await _hop(Vector3(-8, 2.05, -5), 2.0, 4), mage.global_position)
	_check("high ledge is out of reach", mage.jump_height < 3.0, mage.jump_height)
	await _place(Vector3(12, 0.05, 10.5))
	Input.action_press("move_forward")
	await _frames(70)
	_check("walks up the ramp", mage.global_position.y > 1.5, mage.global_position)


func _test_inactive() -> void:
	await _place(FLAT)
	mage.is_active = false
	Input.action_press("move_forward")
	Input.action_press("jump")
	await _frames(20)
	_check("inactive mage ignores input", mage.velocity.length() < 0.01, mage.velocity)
	mage.is_active = true


func _test_respawn() -> void:
	await _place(Vector3(30, 0, 0))
	await _frames(90)
	var spawn: Vector3 = arena.get_node("Spawn").global_position
	_check("falling off returns to spawn", mage.global_position.distance_to(spawn) < 0.3,
		mage.global_position)


func _jump_peak(hold_frames: int) -> float:
	var start := mage.global_position.y
	var peak := start
	Input.action_press("jump")
	for i in 60:
		if i == hold_frames:
			Input.action_release("jump")
		await physics_frame
		peak = maxf(peak, mage.global_position.y)
	return peak - start


## Runs off GapLeft's near edge, then presses jump some frames after leaving it.
func _jump_after_ledge(late_frames: int) -> bool:
	await _place(Vector3(-8, 2.05, -4))
	Input.action_press("move_back")
	while mage.is_on_floor():
		await physics_frame
	await _frames(late_frames)
	Input.action_press("jump")
	await _frames(2)
	return mage.velocity.y > 0.0


## Falls to the floor, pressing jump at the given height, and reports whether it bounced.
func _jump_before_landing(press_height: float) -> bool:
	await _place(FLAT + Vector3.UP * 5.0, 1)
	while mage.global_position.y > press_height:
		await physics_frame
	Input.action_press("jump")
	for i in 40:
		await physics_frame
		if mage.velocity.y > 0.0:
			return true
	return false


## Jumps forward from a platform and reports whether it lands at the given height.
func _hop(from: Vector3, landing_height: float, run_up := 0) -> bool:
	await _place(from)
	Input.action_press("move_forward")
	await _frames(run_up)
	Input.action_press("jump")
	await _frames(3)
	for i in 60:
		await physics_frame
		if mage.is_on_floor():
			break
	return mage.is_on_floor() and absf(mage.global_position.y - landing_height) < 0.1


func _place(at: Vector3, settle_frames := 10) -> void:
	for action in ACTIONS:
		Input.action_release(action)
	mage.teleport(at)
	await _frames(settle_frames)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(label: String, passed: bool, got: Variant) -> void:
	if not passed:
		failures += 1
	print("%s  %s (%s)" % ["ok  " if passed else "FAIL", label, got])
