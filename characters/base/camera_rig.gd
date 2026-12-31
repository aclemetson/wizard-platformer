class_name CameraRig
extends Node3D
## Third-person camera. It lives beside the mages, not inside one, so switching mage
## only changes `target` and the view carries over.

@export var target: Node3D
## Height above the target's feet that the camera looks at.
@export var look_height := 1.4
@export var follow_speed := 18.0
## Radians per pixel of mouse movement.
@export var mouse_sensitivity := 0.003
## Radians per second at full stick.
@export var stick_speed := 3.0
@export_range(-89.0, 0.0) var min_pitch_degrees := -70.0
@export_range(0.0, 89.0) var max_pitch_degrees := 35.0

## Off while the mage wheel uses the mouse and right stick.
var look_enabled := true

## Metres the view is shaken by. Dies away on its own.
var _shaking := 0.0

@onready var arm: SpringArm3D = $Arm
@onready var _camera: Camera3D = $Arm/Camera


func _ready() -> void:
	add_to_group("camera_rigs")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	snap_to_target()


func _process(delta: float) -> void:
	var stick := Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
	if look_enabled and not PauseMenu.is_any_open:
		_turn(_pushed(stick * stick_speed * Settings.read(&"stick_speed") * delta))
	if target:
		global_position = global_position.lerp(_goal(), 1.0 - exp(-follow_speed * delta))
	_shaking = move_toward(_shaking, 0.0, delta * maxf(_shaking * 5.0, 0.1))
	_camera.h_offset = _shaking * randf_range(-1.0, 1.0)
	_camera.v_offset = _shaking * randf_range(-1.0, 1.0)


## Something heavy came down there. Felt less from further away.
func shake(amount: float, from: Vector3) -> void:
	_shaking = maxf(_shaking, amount * clampf(1.0 - global_position.distance_to(from) / 30.0, 0.0, 1.0))


func _unhandled_input(event: InputEvent) -> void:
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and captured:
		_turn(_pushed(event.screen_relative * mouse_sensitivity * Settings.read(&"mouse_speed")))
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and not captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


## Jumps straight to the target, for spawns and respawns.
func snap_to_target() -> void:
	if target:
		global_position = _goal()


func _goal() -> Vector3:
	return target.get_global_transform_interpolated().origin + Vector3.UP * look_height


func _pushed(amount: Vector2) -> Vector2:
	return amount * Vector2(1.0, -1.0) if Settings.read(&"invert_y") else amount


func _turn(amount: Vector2) -> void:
	rotation.y = wrapf(rotation.y - amount.x, -PI, PI)
	arm.rotation.x = clampf(
		arm.rotation.x - amount.y, deg_to_rad(min_pitch_degrees), deg_to_rad(max_pitch_degrees)
	)
