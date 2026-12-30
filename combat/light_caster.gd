class_name LightCaster
extends AttackCaster
## A burst of light around the mage: heals the party and throws enemies back, without hurting
## them, and knocks spores out of the air.

@export var burst_scene: PackedScene
@export var healing := 1
@export var radius := 4.0
@export var push := 11.0
@export var lift := 4.0


func _cast() -> void:
	mage.heal(healing)
	var burst: Node3D = burst_scene.instantiate()
	burst.position = mage.global_position
	mage.get_parent().add_child(burst)
	for spore: Node3D in get_tree().get_nodes_in_group("swattable"):
		if spore.global_position.distance_to(mage.global_position) < radius:
			spore.swat()
	for target: Node3D in get_tree().get_nodes_in_group("damageable"):
		var offset := target.global_position - mage.global_position
		if offset.length() > radius or (target is Enemy and target.is_charmed()):
			continue
		offset.y = 0.0
		target.take_damage(0, offset.normalized() * push + Vector3.UP * lift)
