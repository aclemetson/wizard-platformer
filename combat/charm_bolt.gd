class_name CharmBolt
extends Projectile
## Turns a small enemy into an ally for a while.

@export var duration := 8.0


func _hit(body: Node3D) -> void:
	if body.is_in_group("charmable"):
		body.charm(duration)
		HitPause.play(get_tree())
