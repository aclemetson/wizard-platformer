class_name Puffcap
extends Enemy
## A grumpy mushroom that keeps its distance and lobs spores. Fire makes it go off on the spot,
## hurting whoever is next to it.

@export var spore_scene: PackedScene
@export var pop_scene: PackedScene
## Backs away from anyone nearer than this.
@export var too_close := 4.0
@export var lob_range := 9.0
@export var windup_time := 0.85
@export var rest_time := 0.6
@export var lob_every := 2.6
@export var pop_radius := 2.4
@export var pop_damage := 2


func _act(delta: float) -> Vector3:
	var target := _target()
	match state:
		&"windup":
			if not target:
				_enter(&"move")
				return Vector3.ZERO
			_turn_to(_offset_to(target.global_position), delta)
			if state_time > windup_time:
				_lob(target)
				_wait_left = lob_every
				_enter(&"rest")
			return Vector3.ZERO
		&"rest":
			if state_time > rest_time:
				_enter(&"move")
			return Vector3.ZERO
	if not target:
		var heading := _wander()
		_turn_to(heading, delta)
		return heading * speed
	var offset := _offset_to(target.global_position)
	_turn_to(offset, delta)
	if _wait_left <= 0.0 and offset.length() < lob_range:
		_enter(&"windup")
		return Vector3.ZERO
	var away := -offset.normalized()
	if offset.length() < too_close:
		return away * speed if _ground_ahead(away) else Vector3.ZERO
	return -away * speed if offset.length() > lob_range * 0.85 else Vector3.ZERO


func _lob(target: Node3D) -> void:
	var spore: Spore = spore_scene.instantiate()
	spore.from = global_position + Vector3.UP * 0.95
	spore.to = target.global_position
	spore.damage = damage
	spore.hits_enemies = is_charmed()
	get_parent().add_child(spore)
	_cry("_lob")


## Goes off at once. It doesn't care whose side anybody is on.
func burn() -> void:
	if _dead:
		return
	health = 0
	_visual.pop()
	_burst(pop_scene, 0.6)
	_die()
	for group: StringName in [&"damageable", &"mages"]:
		for other: Node3D in get_tree().get_nodes_in_group(group):
			var offset := other.global_position - global_position
			if offset.length() < pop_radius and other.can_process():
				offset.y = 0.0
				# A mage has five health in all, so they lose one, like from any other hit.
				other.take_damage(damage if other is Mage else pop_damage, offset.normalized() * push + Vector3.UP * 4.0)
