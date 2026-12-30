class_name Blob
extends CharacterBody3D
## Small enemy. Chases whoever comes near its home and shoves them on touch. Prefers a decoy to
## the real mage. Can be snared in place, or charmed into fighting other blobs.

signal died

const FALL_GRAVITY := 30.0
const CHARMED_COLOR := Color(0.65, 0.4, 0.95)
const MOTHS := preload("res://combat/illusion/circling_moths.tscn")

@export var health := 3
@export var speed := 3.8
@export var acceleration := 20.0
@export var sight := 9.0
## It gives up on anything further than this from its home.
@export var territory := 11.0
@export var touch_damage := 1
@export var touch_push := 9.0
@export var touch_cooldown := 1.0
@export var stun_time := 0.35

var _snare_left := 0.0
var _charm_left := 0.0
var _stun_left := 0.0
var _touch_left := 0.0
var _hop_time := 0.0
var _dead := false
var _skin: StandardMaterial3D
var _wild_color: Color
var _moths: Node3D

@onready var _home := global_position
@onready var _visual: Node3D = $Visual
@onready var _body_mesh: MeshInstance3D = $Visual/Body
@onready var _reach: Area3D = $Reach


func _ready() -> void:
	reset_physics_interpolation()
	_skin = _body_mesh.get_active_material(0).duplicate()
	_body_mesh.material_override = _skin
	_wild_color = _skin.albedo_color


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_snare_left -= delta
	_stun_left -= delta
	_touch_left -= delta
	if is_charmed():
		_charm_left -= delta
		if not is_charmed():
			_end_charm()

	var wanted := Vector3.ZERO
	if _snare_left <= 0.0 and _stun_left <= 0.0:
		wanted = _heading() * speed
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(wanted, acceleration * delta)
	velocity = Vector3(flat.x, velocity.y - FALL_GRAVITY * delta, flat.z)
	move_and_slide()
	_animate(flat, delta)
	if _touch_left <= 0.0:
		_touch()
	if global_position.y < _home.y - 12.0:
		_die()


func is_charmed() -> bool:
	return _charm_left > 0.0


func take_damage(amount: int, knockback := Vector3.ZERO) -> void:
	if _dead:
		return
	health -= amount
	HitFlash.play(_visual)
	if _snare_left <= 0.0:
		velocity = knockback
		_stun_left = stun_time
	if health <= 0:
		_die()


func snare(duration: float) -> void:
	_snare_left = duration
	velocity = Vector3.ZERO


func charm(duration: float) -> void:
	if _dead:
		return
	_charm_left = duration
	_touch_left = 0.0
	_skin.albedo_color = CHARMED_COLOR
	add_to_group("lures") # Other blobs now go for it.
	if not _moths:
		_moths = MOTHS.instantiate()
		add_child(_moths)


func _end_charm() -> void:
	_skin.albedo_color = _wild_color
	remove_from_group("lures")
	_drop_moths()


func _drop_moths() -> void:
	if _moths:
		_moths.queue_free()
		_moths = null


## Which way to go, or zero to stay put.
func _heading() -> Vector3:
	var goal := _home
	var stop_at := 0.3
	var target := _rival() if is_charmed() else _prey()
	if target:
		goal = target.global_position
	elif is_charmed():
		# Nobody to fight, so keep the player company.
		var friend := _nearest(_mages_in_play(), INF)
		if friend:
			goal = friend.global_position
			stop_at = 2.5
	var offset := goal - global_position
	offset.y = 0.0
	return offset.normalized() if offset.length() > stop_at else Vector3.ZERO


func _rival() -> Node3D:
	return _nearest(get_tree().get_nodes_in_group("blobs").filter(
		func(blob: Blob) -> bool: return blob != self and not blob.is_charmed()), sight)


func _prey() -> Node3D:
	var lure := _nearest(get_tree().get_nodes_in_group("lures").filter(_in_territory), sight)
	return lure if lure else _nearest(_mages_in_play().filter(_in_territory), sight)


func _mages_in_play() -> Array[Node]:
	return get_tree().get_nodes_in_group("mages").filter(
		func(mage: Node) -> bool: return mage.can_process())


func _in_territory(node: Node3D) -> bool:
	return node.global_position.distance_to(_home) < territory


func _nearest(candidates: Array[Node], within: float) -> Node3D:
	var best: Node3D = null
	for node: Node3D in candidates:
		var distance := global_position.distance_to(node.global_position)
		if distance < within:
			within = distance
			best = node
	return best


func _touch() -> void:
	for body in _reach.get_overlapping_bodies():
		var is_rival: bool = body is Blob and body != self and body.is_charmed() != is_charmed()
		if not is_rival and (body is not Mage or is_charmed()):
			continue
		var away: Vector3 = body.global_position - global_position
		away.y = 0.0
		body.take_damage(touch_damage, away.normalized() * touch_push + Vector3.UP * 4.0)
		_touch_left = touch_cooldown
		_stun_left = stun_time # Stop a moment instead of pushing on through.
		return


func _animate(flat: Vector3, delta: float) -> void:
	if flat.length() > 0.5 and _stun_left <= 0.0:
		var turn := atan2(-flat.x, -flat.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, turn, 1.0 - exp(-10.0 * delta))
		_hop_time += delta * 9.0
	else:
		_hop_time = 0.0
	var squash := 0.12 * sin(_hop_time)
	_visual.scale = Vector3(1.0 - squash, 1.0 + squash, 1.0 - squash)


func _die() -> void:
	_dead = true
	_drop_moths()
	for group in get_groups():
		remove_from_group(group)
	$Collision.set_deferred("disabled", true)
	died.emit()
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector3(1.5, 0.05, 1.5), 0.15)
	tween.tween_property(_visual, "scale", Vector3.ONE * 0.01, 0.1)
	tween.tween_callback(queue_free)
