class_name Enemy
extends CharacterBody3D
## What every small enemy shares: health, being hurt, held and charmed, and picking who to go for.
## It prefers a decoy or skeleton to the real mage. Each kind overrides _act() and says what it is
## doing in `state`, which its look (Visual) turns into animation.

signal died

const FALL_GRAVITY := 30.0
## What can be heard when it starts doing something, if its voice has that sound.
const CRIES: Dictionary[StringName, String] = {
	&"windup": "_ready", &"leap": "_leap", &"charge": "_charge", &"dizzy": "_dizzy",
}
const MOTHS := preload("res://combat/illusion/circling_moths.tscn")
const STRAY_BURST := preload("res://enemies/effects/stray_burst.tscn")

@export var health := 3
@export var speed := 3.8
@export var acceleration := 20.0
## Radians per second, roughly.
@export var turn_speed := 10.0
@export var sight := 9.0
## It gives up on anything further than this from its home.
@export var territory := 11.0
@export var damage := 1
@export var push := 9.0
## Knocked out of whatever it was doing for this long after a hit.
@export var stun_time := 0.35
## Its sounds are called <voice>_hurt and <voice>_<what CRIES says>.
@export var voice: StringName
## From its middle to its side, for one so big that nobody gets near its middle.
@export var girth := 0.0

var state := &"move"
var state_time := 0.0

var _snare_left := 0.0
var _charm_left := 0.0
var _stun_left := 0.0
## No new attack until this runs out.
var _wait_left := 0.0
var _dead := false
var _moths: Node3D

@onready var _home := global_position
@onready var _visual: EnemyLook = $Visual


func _ready() -> void:
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_snare_left -= delta
	_stun_left -= delta
	_wait_left -= delta
	state_time += delta
	if is_charmed():
		_charm_left -= delta
		if not is_charmed():
			_end_charm()

	var wanted := Vector3.ZERO
	if not is_held() and _stun_left <= 0.0:
		wanted = _act(delta)
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(wanted, acceleration * delta)
	velocity = Vector3(flat.x, velocity.y - FALL_GRAVITY * delta, flat.z)
	move_and_slide()
	if global_position.y < _home.y - 12.0:
		_die()


## Decides what to do this tick and returns the velocity it wants.
func _act(_delta: float) -> Vector3:
	return Vector3.ZERO


## A hit made it lose its place.
func _interrupt() -> void:
	_enter(&"move")


func _enter(next: StringName) -> void:
	if next != state and next in CRIES:
		_cry(CRIES[next])
	state = next
	state_time = 0.0


func _cry(what: String) -> void:
	if StringName(voice + what) in Sound.BANK:
		Sound.at(self, voice + what)


## How much nearer something's side is than its middle.
static func girth_of(target: Node3D) -> float:
	return target.girth if target is Enemy else 0.0


func is_charmed() -> bool:
	return _charm_left > 0.0


## Rooted to the spot.
func is_held() -> bool:
	return _snare_left > 0.0


func take_damage(amount: int, knockback := Vector3.ZERO) -> void:
	if _dead:
		return
	health -= amount
	if amount > 0:
		_cry("_hurt")
	HitFlash.play(_visual)
	_visual.hurt()
	if not is_held():
		velocity = knockback
		_stun_left = stun_time
		if stun_time > 0.0:
			_interrupt()
	if health <= 0:
		_die()


func snare(duration: float) -> void:
	_snare_left = duration
	velocity = Vector3.ZERO
	_interrupt()


func charm(duration: float) -> void:
	if _dead:
		return
	_charm_left = duration
	_wait_left = 0.0
	_visual.charmed(true)
	add_to_group("lures") # Other enemies now go for it.
	if not _moths:
		_moths = MOTHS.instantiate()
		add_child(_moths)


func _end_charm() -> void:
	_visual.charmed(false)
	remove_from_group("lures")
	_drop_moths()


func _drop_moths() -> void:
	if _moths:
		_moths.queue_free()
		_moths = null


## Which way it faces. The look turns with it.
func facing() -> Vector3:
	return -_visual.global_basis.z


func _turn_to(direction: Vector3, delta: float, rate := turn_speed) -> void:
	if not direction.is_zero_approx():
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-rate * delta))


## Flat offset to something.
func _offset_to(point: Vector3) -> Vector3:
	var offset := point - global_position
	offset.y = 0.0
	return offset


## Who to fight, or null.
func _target() -> Node3D:
	return _rival() if is_charmed() else _prey()


## The way back when there is nobody to fight, or towards the player for a charmed one.
func _wander() -> Vector3:
	var goal := _home
	var stop_at := 0.3
	if is_charmed():
		var friend := _nearest(_mages_in_play(), INF)
		if friend:
			goal = friend.global_position
			stop_at = 2.5
	var offset := _offset_to(goal)
	return offset.normalized() if offset.length() > stop_at else Vector3.ZERO


func _rival() -> Node3D:
	return _nearest(get_tree().get_nodes_in_group("enemies").filter(
		func(enemy: Enemy) -> bool: return enemy != self and not enemy.is_charmed()), sight)


func _prey() -> Node3D:
	var lure := _nearest(get_tree().get_nodes_in_group("lures").filter(_in_territory), sight)
	return lure if lure else _nearest(_mages_in_play().filter(_in_territory), sight)


func _mages_in_play() -> Array[Node]:
	return get_tree().get_nodes_in_group("mages").filter(
		func(mage: Node) -> bool: return mage.can_process() and not mage.is_unseen)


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


## Whether something in reach is on the other side: mages for a wild one, wild ones for a charmed one.
func _is_foe(body: Node3D) -> bool:
	if body is Enemy:
		return body != self and body.is_charmed() != is_charmed()
	return body is Mage and not is_charmed()


## Hurts the first foe in reach, and says whether there was one.
func _strike(reach: Area3D) -> bool:
	for body in reach.get_overlapping_bodies():
		if _is_foe(body):
			body.take_damage(damage, _offset_to(body.global_position).normalized() * push + Vector3.UP * 4.0)
			return true
	return false


func _ground_ahead(direction: Vector3, distance := 0.8) -> bool:
	var from := global_position + direction.normalized() * distance + Vector3.UP * 0.5
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.0, 5, [get_rid()])
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _burst(scene: PackedScene, height := 0.0) -> void:
	var burst: Node3D = scene.instantiate()
	burst.position = position + Vector3.UP * height
	get_parent().add_child(burst)


func _die() -> void:
	_dead = true
	for group in get_groups():
		remove_from_group(group)
	$Collision.set_deferred("disabled", true)
	_drop_moths()
	_burst(STRAY_BURST, 0.4)
	died.emit()
	create_tween().tween_callback(queue_free).set_delay(_visual.die())
