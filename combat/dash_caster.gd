class_name DashCaster
extends Node
## Ember's flame dash. Goes the way the stick points, or straight ahead. Burns and hurts what it
## passes, and nothing can hurt Ember during it. Once per jump.

@export var mage: Mage
@export var puff_scene: PackedScene
@export var mana_cost := 25.0
@export var speed := 18.0
@export var duration := 0.18
@export var cooldown := 0.5
@export var damage := 1
@export var burn_reach := 1.1

var _cooldown_left := 0.0
var _used_in_air := false
var _already_hit: Array[Node] = []


func _physics_process(delta: float) -> void:
	_cooldown_left -= delta
	if mage.is_dashing():
		_scorch()
	elif mage.is_grounded():
		_used_in_air = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ability") or not mage.is_active:
		return
	if _cooldown_left > 0.0 or _used_in_air or not mage.mana.spend(mana_cost):
		return
	_cooldown_left = cooldown
	_used_in_air = true
	_already_hit.clear()
	mage.dash(mage.move_direction(), speed, duration)
	Sound.at(mage, &"fire_dash")


func _scorch() -> void:
	# Behind and around the feet, so the flames follow Ember instead of hiding them.
	var puff: Node3D = puff_scene.instantiate()
	var side := mage.facing().cross(Vector3.UP) * randf_range(-0.3, 0.3)
	puff.position = mage.global_position - mage.facing() * 0.45 + side + Vector3.UP * randf_range(0.0, 0.35)
	mage.get_parent().add_child(puff)
	for group: StringName in [&"burnable", &"damageable"]:
		for target: Node3D in get_tree().get_nodes_in_group(group):
			if target in _already_hit or not _touches(target):
				continue
			_already_hit.append(target)
			if group == &"burnable":
				target.burn()
			else:
				target.take_damage(damage, mage.velocity.normalized() * 6.0 + Vector3.UP * 3.0)


## Nearest point of the target's shape, so wide webs count too.
func _touches(target: Node3D) -> bool:
	var collision: CollisionShape3D = target.get_node("Collision")
	var local := collision.to_local(mage.global_position + Vector3.UP * 0.8)
	var half := Vector3.ONE * 0.5
	if collision.shape is BoxShape3D:
		half = collision.shape.size / 2.0
	return local.distance_to(local.clamp(-half, half)) < burn_reach
