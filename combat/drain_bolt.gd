class_name DrainBolt
extends Projectile
## Hurts what it hits and, if that was alive, sends the life to the party as a wisp.

@export var wisp_scene: PackedScene
@export var damage := 1
@export var healing := 1
@export var push := 3.0


func _hit(body: Node3D) -> void:
	if not body.is_in_group("damageable"):
		return
	if body.is_in_group("living"):
		var wisp: HealWisp = wisp_scene.instantiate()
		wisp.party = caster.get_parent()
		wisp.healing = healing
		wisp.position = body.global_position + Vector3.UP * 0.5
		get_parent().add_child(wisp)
	body.take_damage(damage, Vector3(direction.x, 0.0, direction.z).normalized() * push)
	HitPause.play(get_tree())
