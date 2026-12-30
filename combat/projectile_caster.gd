class_name ProjectileCaster
extends AttackCaster
## Throws a projectile where the camera points, bending toward a target near that line.

@export var projectile_scene: PackedScene
## Where the projectile appears: height above the feet and distance in front.
@export var muzzle_height := 1.0
@export var muzzle_distance := 0.6


func _cast() -> void:
	var chest := mage.global_position + Vector3.UP * muzzle_height
	var target := _find_target(chest)
	var direction := mage.camera_forward()
	if target:
		direction = chest.direction_to(_aim_point(target))
	mage.face(direction)

	var projectile: Projectile = projectile_scene.instantiate()
	projectile.direction = direction
	projectile.caster = mage
	projectile.position = chest + direction * muzzle_distance
	mage.get_parent().add_child(projectile)
