class_name SnareCaster
extends AttackCaster
## Makes roots burst from the ground at the target, or a short way ahead if there is none.

@export var snare_scene: PackedScene
@export var untargeted_distance := 3.5


func _cast() -> void:
	var target := _find_target(mage.global_position)
	var spot := mage.global_position + mage.camera_forward() * untargeted_distance
	if target:
		spot = target.global_position
	mage.face(spot - mage.global_position)

	var snare: RootSnare = snare_scene.instantiate()
	snare.position = _ground_below(spot)
	mage.get_parent().add_child(snare)


func _ground_below(spot: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(
		spot + Vector3.UP * 1.5, spot + Vector3.DOWN * 4.0, 1
	)
	var hit := mage.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if hit else spot
