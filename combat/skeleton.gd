class_name Skeleton
extends CharacterBody3D
## Mortis's small helper. Walks to the plate it was sent to and stands on it. With no plate to
## go to, it fights the nearest enemy, or just walks ahead. Fits through gaps a mage can't.

const FALL_GRAVITY := 30.0

@export var lifetime := 8.0
@export var speed := 4.5
@export var sight := 10.0
@export var damage := 1
@export var hit_range := 1.2
@export var hit_cooldown := 1.0
@export var push := 5.0

## Set by the caster.
var plate: PressurePlate
var heading := Vector3.FORWARD

var _hit_left := 0.0
var _walk_time := 0.0

@onready var _visual: Node3D = $Visual


func _ready() -> void:
	reset_physics_interpolation()
	_visual.scale = Vector3.ONE * 0.01
	create_tween().tween_property(_visual, "scale", Vector3.ONE, 0.25).set_trans(
		Tween.TRANS_BACK
	).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	lifetime -= delta
	_hit_left -= delta
	if lifetime <= 0.0:
		_crumble()
		return
	var wanted := _direction() * speed
	velocity = Vector3(wanted.x, velocity.y - FALL_GRAVITY * delta, wanted.z)
	move_and_slide()
	if wanted.is_zero_approx():
		_walk_time = 0.0
	else:
		_walk_time += delta * 14.0
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(-wanted.x, -wanted.z), 0.25)
	_visual.rotation.z = 0.15 * sin(_walk_time)


func _direction() -> Vector3:
	if plate:
		var to_plate := _flat_offset(plate)
		return to_plate.normalized() if to_plate.length() > 0.15 else Vector3.ZERO
	var enemy := _nearest_enemy()
	if enemy == null:
		return heading
	var to_enemy := _flat_offset(enemy)
	if to_enemy.length() > hit_range * 0.9:
		return to_enemy.normalized()
	if _hit_left <= 0.0:
		_hit_left = hit_cooldown
		enemy.take_damage(damage, to_enemy.normalized() * push)
	return Vector3.ZERO


func _nearest_enemy() -> Node3D:
	var best: Node3D = null
	var within := sight
	for enemy: Node3D in get_tree().get_nodes_in_group("living"):
		var distance := global_position.distance_to(enemy.global_position)
		if distance < within and not (enemy is Blob and enemy.is_charmed()):
			within = distance
			best = enemy
	return best


func _flat_offset(node: Node3D) -> Vector3:
	var offset := node.global_position - global_position
	offset.y = 0.0
	return offset


func _crumble() -> void:
	set_physics_process(false)
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector3(1.2, 0.01, 1.2), 0.2)
	tween.tween_callback(queue_free)
