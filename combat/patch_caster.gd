class_name PatchCaster
extends Node
## Ability that works on the nearest patch of a given kind: Thicket grows, Aria purifies.

@export var mage: Mage
@export var reach := 5.0
@export var mana_cost := 40.0
## The kind of patch it looks for, and what it calls on it.
@export var group: StringName
@export var method: StringName
## The animation it plays.
@export var move: StringName = &"grow"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ability") and mage.is_active:
		_cast()


func _cast() -> void:
	var nearest: Node3D = null
	var nearest_distance := reach
	for patch: Node3D in get_tree().get_nodes_in_group(group):
		var distance := mage.global_position.distance_to(patch.global_position)
		if distance <= nearest_distance:
			nearest = patch
			nearest_distance = distance
	if nearest == null or not mage.mana.spend(mana_cost):
		return
	var offset := nearest.global_position - mage.global_position
	if Vector2(offset.x, offset.z).length() > 0.1:
		mage.face(offset)
	nearest.call(method)
	mage.acted.emit(move)
