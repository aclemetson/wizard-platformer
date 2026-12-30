extends CharacterBody3D
## Takes any number of hits. Each one shoves it back; left alone, it glides home.

signal damaged(amount: int)

const FALL_GRAVITY := 30.0

@export var friction := 18.0
@export var return_delay := 1.5
@export var return_speed := 3.0

var _tilt: Tween
var _flash: Tween
var _idle_time := 0.0
var _flash_material := StandardMaterial3D.new()

@onready var _home := global_position
@onready var _visual: Node3D = $Visual


func _ready() -> void:
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func _physics_process(delta: float) -> void:
	_idle_time += delta
	var slide := Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, friction * delta)
	var to_home := _home - global_position
	to_home.y = 0.0
	if _idle_time > return_delay and to_home.length() > 0.05:
		slide = to_home.limit_length(1.0) * return_speed
	velocity = Vector3(slide.x, velocity.y - FALL_GRAVITY * delta, slide.z)
	move_and_slide()


func take_damage(amount: int, knockback := Vector3.ZERO) -> void:
	_idle_time = 0.0
	velocity = knockback
	_lean_away(knockback)
	_flash_white()
	damaged.emit(amount)


func _lean_away(push: Vector3) -> void:
	var flat := Vector3(push.x, 0.0, push.z)
	if flat.is_zero_approx():
		return
	if _tilt:
		_tilt.kill()
	_visual.quaternion = Quaternion(Vector3.UP.cross(flat).normalized(), 0.45)
	_tilt = create_tween()
	_tilt.tween_property(_visual, "quaternion", Quaternion.IDENTITY, 0.7).set_trans(
		Tween.TRANS_ELASTIC
	).set_ease(Tween.EASE_OUT)


func _flash_white() -> void:
	if _flash:
		_flash.kill()
	_set_overlay(_flash_material)
	_flash = create_tween()
	_flash.tween_callback(_set_overlay.bind(null)).set_delay(0.08)


func _set_overlay(material: Material) -> void:
	for mesh: MeshInstance3D in _visual.get_children():
		mesh.material_overlay = material
