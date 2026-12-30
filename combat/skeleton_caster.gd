class_name SkeletonCaster
extends Node
## Raises one skeleton at a time and sends it to the pressure plate the camera points at.

@export var mage: Mage
@export var skeleton_scene: PackedScene
@export var mana_cost := 45.0
@export var plate_range := 14.0
@export_range(0.0, 90.0) var plate_angle_degrees := 35.0

var _skeleton: Skeleton


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ability") and mage.is_active and mage.mana.spend(mana_cost):
		_cast()


func _cast() -> void:
	if is_instance_valid(_skeleton):
		_skeleton.queue_free()
	_skeleton = skeleton_scene.instantiate()
	_skeleton.heading = mage.camera_forward()
	_skeleton.plate = _find_plate(_skeleton.heading)
	_skeleton.position = mage.global_position
	mage.face(_skeleton.heading)
	mage.get_parent().add_child(_skeleton)


func _find_plate(heading: Vector3) -> PressurePlate:
	var best: PressurePlate = null
	var best_angle := deg_to_rad(plate_angle_degrees)
	for plate: PressurePlate in get_tree().get_nodes_in_group("plates"):
		var offset := plate.global_position - mage.global_position
		offset.y = 0.0
		if plate.pressed or offset.length() > plate_range:
			continue
		var angle := heading.angle_to(offset)
		if angle < best_angle:
			best_angle = angle
			best = plate
	return best
