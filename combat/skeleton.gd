class_name Skeleton
extends CharacterBody3D
## Mortis's small helper. Fights nearby enemies and otherwise follows the player, until it is
## sent somewhere. It has weight, so it holds down plates, and fits through gaps a mage can't.

const FALL_GRAVITY := 30.0

@export var lifetime := 15.0
@export var speed := 6.0
@export var sight := 9.0
@export var damage := 1
@export var hit_range := 1.2
@export var hit_cooldown := 0.9
@export var push := 5.0
@export var follow_distance := 2.0

## Set by the caster.
var party: Party

var _plate: PressurePlate
var _quarry: Node3D
var _spot := Vector3.ZERO
var _has_spot := false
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
	if is_on_floor() and not _ground_ahead(wanted):
		wanted = Vector3.ZERO
	velocity = Vector3(wanted.x, velocity.y - FALL_GRAVITY * delta, wanted.z)
	move_and_slide()
	if wanted.is_zero_approx():
		_walk_time = 0.0
	else:
		_walk_time += delta * 14.0
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(-wanted.x, -wanted.z), 0.25)
	_visual.rotation.z = 0.15 * sin(_walk_time)


func send_to_plate(plate: PressurePlate) -> void:
	_forget_orders()
	_plate = plate


func send_after(enemy: Node3D) -> void:
	_forget_orders()
	_quarry = enemy


## Walks there, then holds the spot, still fighting whatever comes near.
func send_to_spot(spot: Vector3) -> void:
	_forget_orders()
	_spot = spot
	_has_spot = true


func _forget_orders() -> void:
	_plate = null
	_quarry = null
	_has_spot = false


func _direction() -> Vector3:
	if _plate:
		return _toward(_plate.global_position, 0.15)
	if is_instance_valid(_quarry) and _quarry.is_in_group("living"):
		return _fight(_quarry)
	if _has_spot:
		var on_the_way := _toward(_spot, 0.4)
		if not on_the_way.is_zero_approx():
			return on_the_way
	var enemy := _nearest_enemy()
	if enemy:
		return _fight(enemy)
	return Vector3.ZERO if _has_spot else _toward(party.active.global_position, follow_distance)


func _fight(enemy: Node3D) -> Vector3:
	var approach := _toward(enemy.global_position, hit_range * 0.9)
	if approach.is_zero_approx() and _hit_left <= 0.0:
		_hit_left = hit_cooldown
		var away := enemy.global_position - global_position
		away.y = 0.0
		enemy.take_damage(damage, away.normalized() * push)
	return approach


func _toward(goal: Vector3, stop_at: float) -> Vector3:
	var offset := goal - global_position
	offset.y = 0.0
	return offset.normalized() if offset.length() > stop_at else Vector3.ZERO


func _nearest_enemy() -> Node3D:
	var best: Node3D = null
	var within := sight
	for enemy: Node3D in get_tree().get_nodes_in_group("living"):
		var distance := global_position.distance_to(enemy.global_position)
		if distance < within and not (enemy is Blob and enemy.is_charmed()):
			within = distance
			best = enemy
	return best


func _ground_ahead(wanted: Vector3) -> bool:
	if wanted.is_zero_approx():
		return true
	var from := global_position + wanted.normalized() * 0.5 + Vector3.UP * 0.5
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.5, 5, [get_rid()])
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _crumble() -> void:
	set_physics_process(false)
	remove_from_group("lures")
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector3(1.2, 0.01, 1.2), 0.2)
	tween.tween_callback(queue_free)
