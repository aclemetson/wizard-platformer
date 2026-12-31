class_name Mage
extends CharacterBody3D
## Movement shared by every mage. Each mage's scene inherits mage.tscn and adds its own abilities.

## Something hurt this mage. The party decides whether it counts.
signal hit(amount: int, knockback: Vector3)
signal healed(amount: int)
## Made an attack, for animation: "swing" or "cast".
signal acted(move: StringName)
## Whirls round once in this many seconds, for animation. 0 stops it.
signal whirled(seconds: float)
## A foot came down while running.
signal stepped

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

## Out of sight: enemies can't pick this mage as a target.
var is_unseen := false
## Something that takes hits for this mage, with absorb() saying whether it did.
var guard: Node

var _coyote_left := 0.0
var _buffer_left := 0.0
var _can_cut_jump := false
var _stagger_left := 0.0
var _dash_left := 0.0
var _dash_velocity := Vector3.ZERO
var _dodge_left := 0.0
var _dodge_time := 1.0
var _dodge_velocity := Vector3.ZERO
var _safe_left := 0.0
# Kept here rather than read from is_on_floor(), which goes stale while a mage is out of play.
var _grounded := false
var _waits_for_release := false

@onready var visual: Node3D = $Visual
@onready var mana: Mana = $Mana
## The end of the staff. A rigged model puts its own here.
var staff_tip: Node3D


func _ready() -> void:
	var gem: MeshInstance3D = $Visual/Staff/Gem
	if not staff_tip: # The animator is ready first, and may have set the real one.
		staff_tip = gem
	var glow: StandardMaterial3D = gem.get_active_material(0).duplicate()
	glow.albedo_color = theme_color
	glow.emission = theme_color * 0.5
	gem.material_override = glow


func _physics_process(delta: float) -> void:
	_safe_left -= delta
	if _dash_left > 0.0:
		_update_dash(delta)
	elif _dodge_left > 0.0:
		_update_dodge(delta)
	else:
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
	_dash_left = 0.0
	_dodge_left = 0.0
	_grounded = false
	reset_physics_interpolation()


func enter_play() -> void:
	process_mode = Node.PROCESS_MODE_INHERIT
	show()


## Hides the mage and stops it entirely. Disabling processing also removes its collision.
func leave_play() -> void:
	hide()
	_dash_left = 0.0
	_dodge_left = 0.0
	_safe_left = 0.0
	process_mode = Node.PROCESS_MODE_DISABLED


## Carries on from another mage's exact movement state, so a switch works mid-jump.
func copy_motion(from: Mage) -> void:
	global_position = from.global_position
	velocity = from.velocity.limit_length(run_speed) if from.is_dashing() or from.is_dodging() else from.velocity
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
	_dash_left = 0.0
	_dodge_left = 0.0
	_stagger_left = stagger_time
	_buffer_left = 0.0
	_coyote_left = 0.0
	_can_cut_jump = false
	_grounded = false


## Horizontal direction the camera is looking.
func camera_forward() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, _camera_yaw())


## Horizontal direction the body is facing.
func facing() -> Vector3:
	return -visual.global_basis.z


## Where the stick points, or the way the body faces if it is let go.
func move_direction() -> Vector3:
	var direction := input_direction()
	return facing() if direction.is_zero_approx() else direction.normalized()


func is_grounded() -> bool:
	return _grounded


func is_dashing() -> bool:
	return _dash_left > 0.0


func is_dodging() -> bool:
	return _dodge_left > 0.0


## Nothing can hurt a mage during a dash or the first part of a dodge.
func is_untouchable() -> bool:
	return is_dashing() or (is_dodging() and _safe_left > 0.0)


func is_staggered() -> bool:
	return _stagger_left > 0.0


## Moves level at a set speed for a moment, ignoring gravity.
func dash(direction: Vector3, speed: float, seconds: float) -> void:
	face(direction)
	_dash_velocity = direction * speed
	_dash_left = seconds
	_dodge_left = 0.0
	_can_cut_jump = false
	_coyote_left = 0.0


## A quick move along the ground, fast at first. Unlike a dash it falls off ledges.
func dodge(direction: Vector3, distance: float, seconds: float, safe_seconds: float) -> void:
	_dodge_velocity = direction * distance / seconds
	_dodge_time = seconds
	_dodge_left = seconds
	_safe_left = safe_seconds
	_can_cut_jump = false
	_coyote_left = 0.0


func whirl(seconds: float) -> void:
	whirled.emit(seconds)


## Turns the body at once, for aiming.
func face(direction: Vector3) -> void:
	visual.rotation.y = atan2(-direction.x, -direction.z)


func _update_dash(delta: float) -> void:
	velocity = _dash_velocity
	_dash_left -= delta
	if _dash_left <= 0.0:
		velocity = _dash_velocity.limit_length(run_speed)


func _update_dodge(delta: float) -> void:
	# From 1.4 times the average speed down to 0.6 times.
	var pace := 0.6 + 0.8 * _dodge_left / _dodge_time
	velocity = Vector3(_dodge_velocity.x * pace, velocity.y, _dodge_velocity.z * pace)
	if not _grounded:
		velocity.y = maxf(velocity.y - 2.0 * jump_height / (time_to_fall * time_to_fall) * delta, -max_fall_speed)
	# A jump pressed now waits for the end, or it would carry the dodge's speed over a gap.
	if is_active and Input.is_action_just_pressed("jump"):
		_buffer_left = jump_buffer_time + _dodge_left
	else:
		_buffer_left -= delta
	_dodge_left -= delta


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
	var direction := input_direction()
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


## The stick or keys moved something else until now. They have to be let go before they count again.
func wait_for_release() -> void:
	_waits_for_release = true


## Stick or key input turned to match the camera. Length is 0 to 1.
func input_direction() -> Vector3:
	if not is_active:
		return Vector3.ZERO
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input.is_zero_approx():
		_waits_for_release = false
	elif _waits_for_release:
		return Vector3.ZERO
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, _camera_yaw())


func _camera_yaw() -> float:
	var camera := get_viewport().get_camera_3d()
	return camera.global_rotation.y if camera else 0.0
