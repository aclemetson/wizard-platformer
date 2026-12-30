class_name Fireball
extends Projectile
## Damages and shoves what can be hurt, burns what can burn.

@export var damage := 2
## Sideways and upward speed given to whatever it hits.
@export var push := 8.0
@export var lift := 3.0


func _hit(body: Node3D) -> void:
	if body.is_in_group("damageable"):
		var away := Vector3(direction.x, 0.0, direction.z).normalized()
		body.take_damage(damage, away * push + Vector3.UP * lift)
		HitPause.play(get_tree())
	if body.is_in_group("burnable"):
		body.burn()
