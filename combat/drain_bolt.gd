class_name DrainBolt
extends Projectile
## Hurts what it hits and, if that was alive, hands the life to the party.

@export var damage := 1
@export var healing := 1
@export var push := 3.0


func _hit(body: Node3D) -> void:
	if not body.is_in_group("damageable"):
		return
	if body.is_in_group("living"):
		caster.heal(healing)
	body.take_damage(damage, Vector3(direction.x, 0.0, direction.z).normalized() * push)
	HitPause.play(get_tree())
