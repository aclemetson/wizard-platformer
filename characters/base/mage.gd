class_name Mage
extends CharacterBody3D
## Movement shared by every mage. Each mage's scene inherits mage.tscn and adds its own abilities.

## Something hurt this mage. The party decides whether it counts.
signal hit(amount: int, knockback: Vector3)
signal healed(amount: int)

@export_group("Run")
@export var run_speed := 7.0
@export var ground_acceleration := 60.0
@export var ground_deceleration := 70.0
@export var air_acceleration := 50.0
@export var turn_speed := 14.0

@export_group("Jump")
## Peak height of a full jump, in metres.
@export var jump_height := 2.4
## Seconds from takeoff to the peak.
@export var time_to_peak := 0.4
## Seconds to fall back down from the peak. Shorter than the rise, so landings feel snappy.
@export var time_to_fall := 0.32
@export var max_fall_speed := 25.0
## Upward speed kept when jump is released early. Lower means shorter hops.
@export_range(0.0, 1.0) var jump_cut := 0.45
## Seconds after leaving a ledge when a jump still works.
@export var coyote_time := 0.12
## Seconds a jump press is remembered before landing.
@export var jump_buffer_time := 0.12

## Seconds without control after being knocked back.
@export var stagger_time := 0.25

## Only the active mage reads player input.
@export var is_active := true
## Used for this mage's name on screen.
@export var theme_color := Color.WHITE

var _coyote_left := 0.0
var _buffer_left := 0.0
var _can_cut_jump := false
var _stagger_left := 0.0
# Kept here rather than read from is_on_floor(), which goes stale while a mage is out of play.
var _grounded := false

@onready var visual: Node3D = $Visual
@onready var mana: Mana = $Mana


func _physics_process(delta: float) -> void:
	_update_vertical(delta)
	_update_horizontal(delta)
	move_and_slide()
	_grounded = is_on_floor()


## Puts the mage at a position with no leftover momentum.
func teleport(to: Vector3) -> void:
	global_position = to
	velocity = Vector3.ZERO
	_coyote_left = 0.0
	_buffer_left = 0.0
	_can_cut_jump = false
	_stagger_left = 0.0
	_grounded = false
	reset_physics_interpolation()


func enter_play() -> void:
	process_mode = Node.PROCESS_MODE_INHERIT
	show()


## Hides the mage and stops it entirely. Disabling processing also removes its collision.
func leave_play() -> void:
	hide()
	process_mode = Node.PROCESS_MODE_DISABLED


## Carries on from another mage's exact movement state, so a switch works mid-jump.
func copy_motion(from: Mage) -> void:
	global_position = from.global_position
	velocity = from.velocity
	visual.rotation = from.visual.rotation
	_coyote_left = from._coyote_left
	_buffer_left = from._buffer_left
	_can_cut_jump = from._can_cut_jump
	_stagger_left = from._stagger_left
	_grounded = from._grounded
	reset_physics_interpolation()


func take_damage(amount: int, knockback := Vector3.ZERO) -> void:
	hit.emit(amount, knockback)


func heal(amount: int) -> void:
	healed.emit(amount)


func knock_back(push: Vector3) -> void:
	velocity = push
	_stagger_left = stagger_time
	_buffer_left = 0.0
	_coyote_left = 0.0
	_can_cut_jump = false
	_grounded = false


## Horizontal direction the camera is looking.
func camera_forward() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, _camera_yaw())


## Turns the body at once, for aiming.
func face(direction: Vector3) -> void:
	visual.rotation.y = atan2(-direction.x, -direction.z)


func _update_vertical(delta: float) -> void:
	_coyote_left = coyote_time if _grounded else _coyote_left - delta
	if is_active and Input.is_action_just_pressed("jump"):
		_buffer_left = jump_buffer_time
	else:
		_buffer_left -= delta

	if _buffer_left > 0.0 and _coyote_left > 0.0:
		velocity.y = 2.0 * jump_height / time_to_peak
		_buffer_left = 0.0
		_coyote_left = 0.0
		_can_cut_jump = true
		return

	if _grounded:
		return
	if _can_cut_jump and velocity.y > 0.0 and not (is_active and Input.is_action_pressed("jump")):
		velocity.y *= jump_cut
		_can_cut_jump = false
	var arc_time := time_to_peak if velocity.y > 0.0 else time_to_fall
	var gravity := 2.0 * jump_height / (arc_time * arc_time)
	velocity.y = maxf(velocity.y - gravity * delta, -max_fall_speed)


func _update_horizontal(delta: float) -> void:
	_stagger_left -= delta
	if _stagger_left > 0.0:
		return
	var direction := _input_direction()
	var rate := air_acceleration
	if _grounded:
		rate = ground_deceleration if direction.is_zero_approx() else ground_acceleration
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(direction * run_speed, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if not direction.is_zero_approx():
		var heading := atan2(-direction.x, -direction.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, heading, 1.0 - exp(-turn_speed * delta))


## Stick or key input turned to match the camera. Length is 0 to 1.
func _input_direction() -> Vector3:
	if not is_active:
		return Vector3.ZERO
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, _camera_yaw())


func _camera_yaw() -> float:
	var camera := get_viewport().get_camera_3d()
	return camera.global_rotation.y if camera else 0.0
