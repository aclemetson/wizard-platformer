class_name GrowCaster
extends Node
## Makes the nearest growable patch within reach sprout.

@export var mage: Mage
@export var reach := 5.0
@export var mana_cost := 40.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ability") and mage.is_active:
		_cast()


func _cast() -> void:
	var nearest: Node3D = null
	var nearest_distance := reach
	for patch: Node3D in get_tree().get_nodes_in_group("growable"):
		var distance := mage.global_position.distance_to(patch.global_position)
		if distance <= nearest_distance:
			nearest = patch
			nearest_distance = distance
	if nearest == null or not mage.mana.spend(mana_cost):
		return
	var offset := nearest.global_position - mage.global_position
	if Vector2(offset.x, offset.z).length() > 0.1:
		mage.face(offset)
	nearest.grow()
