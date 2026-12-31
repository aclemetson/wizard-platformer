class_name SkeletonCaster
extends AttackCaster
## Special raises a skeleton, one at a time, and tells it where to go: the plate or the enemy the
## camera points at. With one already near, special only sends it, for free, or to a spot ahead.
## A new one with nothing to go for stays with the party.

@export var skeleton_scene: PackedScene
@export var send_range := 14.0
@export_range(0.0, 90.0) var send_angle_degrees := 35.0
@export var spot_distance := 8.0
@export var send_cooldown := 0.35
## One left further behind than this can't hear him, so another is raised.
@export var hearing := 22.0

var _skeleton: Skeleton


func _price() -> float:
	return 0.0 if _is_near() else mana_cost


func _cast() -> void:
	var heading := mage.camera_forward()
	mage.face(heading)
	var raising := not _is_near()
	if raising:
		_raise()
	else:
		_cooldown_left = send_cooldown
	move = &"cast" if raising else &"send"

	var free_plates := get_tree().get_nodes_in_group("plates").filter(
		func(plate: PressurePlate) -> bool: return not plate.pressed)
	var plate := _best_aligned(free_plates, heading)
	var enemy := _best_aligned(get_tree().get_nodes_in_group("living"), heading)
	if plate:
		_skeleton.send_to_plate(plate)
	elif enemy:
		_skeleton.send_after(enemy)
	elif not raising:
		_skeleton.send_to_spot(mage.global_position + heading * spot_distance)


func _raise() -> void:
	if _is_out():
		_skeleton.queue_free()
	_skeleton = skeleton_scene.instantiate()
	_skeleton.party = mage.get_parent()
	_skeleton.position = mage.global_position
	mage.get_parent().add_child(_skeleton)


func _is_out() -> bool:
	return is_instance_valid(_skeleton) and _skeleton.is_physics_processing()


func _is_near() -> bool:
	return _is_out() and _skeleton.global_position.distance_to(mage.global_position) < hearing


func _best_aligned(candidates: Array[Node], heading: Vector3) -> Node3D:
	var best: Node3D = null
	var best_angle := deg_to_rad(send_angle_degrees)
	for node: Node3D in candidates:
		var offset := node.global_position - mage.global_position
		offset.y = 0.0
		if offset.is_zero_approx() or offset.length() > send_range:
			continue
		var angle := heading.angle_to(offset)
		if angle < best_angle:
			best_angle = angle
			best = node
	return best
