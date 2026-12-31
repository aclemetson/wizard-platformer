class_name Boss
extends Enemy
## An enemy fought in phases. It can only be hurt while it is open, and a phase ends when its share
## of the health is gone. Each boss says what opens it, and overrides _start_phase().
## Too big to be pushed, held or charmed.

signal health_changed(health: int)
signal phase_changed(phase: int)
## A hit did nothing.
signal bounced

@export var phases := 3
@export var phase_health := 24
## The phase it starts in, from 1.
@export var phase := 1
@export var clang_scene: PackedScene
## Starts asleep, and wakes with the fight. Not every boss does anything with it.
@export var asleep := false


func _ready() -> void:
	super()
	health = full_health() - phase_health * (phase - 1)


func full_health() -> int:
	return phase_health * phases


func is_open() -> bool:
	return state == &"open"


func take_damage(amount: int, knockback := Vector3.ZERO) -> void:
	if _dead or amount <= 0:
		return
	if not is_open():
		_ring_off(knockback)
		return
	var phase_end := phase_health * (phases - phase)
	health = maxi(health - amount, phase_end)
	health_changed.emit(health)
	_cry("_hurt")
	HitFlash.play(_visual)
	_visual.hurt()
	if health == 0:
		_die()
	elif health == phase_end:
		phase += 1
		phase_changed.emit(phase)
		_start_phase()


func snare(_duration: float) -> void:
	pass


func charm(_duration: float) -> void:
	pass


func _start_phase() -> void:
	pass


## A hit that did nothing, seen and heard on the side it came from.
func _ring_off(knockback: Vector3) -> void:
	bounced.emit()
	_visual.clang()
	var burst: Node3D = clang_scene.instantiate()
	var side := Vector3(knockback.x, 0.0, knockback.z).normalized() * girth
	burst.position = global_position - side + Vector3.UP * 1.4
	get_parent().add_child(burst)


## Hurts every mage standing in a circle whose feet are lower than `height` above its middle.
func _hit_circle(middle: Vector3, radius: float, height: float) -> bool:
	var hit := false
	for mage: Mage in get_tree().get_nodes_in_group("mages"):
		var offset := mage.global_position - middle
		if not mage.can_process() or absf(offset.y) > height:
			continue
		offset.y = 0.0
		if offset.length() < radius:
			mage.take_damage(damage, _offset_to(mage.global_position).normalized() * push + Vector3.UP * 4.0)
			hit = true
	return hit
