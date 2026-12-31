class_name BoneShard
extends Projectile
## A bone flung from Mortis's shield.

@export var damage := 1
@export var push := 6.0


func show_bone(bone: Node3D) -> void:
	bone.reparent(_mesh, false)
	bone.transform = Transform3D.IDENTITY


func _physics_process(delta: float) -> void:
	super(delta)
	_mesh.rotate_object_local(Vector3.RIGHT, 16.0 * delta)


func _hit(body: Node3D) -> void:
	if body.is_in_group("damageable"):
		body.take_damage(damage, Vector3(direction.x, 0.0, direction.z).normalized() * push + Vector3.UP * 2.0)
