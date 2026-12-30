extends CharacterBody3D
## Takes any number of hits. Each one shoves it back; left alone, it glides home.

signal damaged(amount: int)

const FALL_GRAVITY := 30.0

@export var friction := 18.0
@export var return_delay := 1.5
@export var return_speed := 3.0

var _tilt: Tween
var _idle_time := 0.0

@onready var _home := global_position
@onready var _visual: Node3D = $Visual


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
	HitFlash.play(_visual)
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
