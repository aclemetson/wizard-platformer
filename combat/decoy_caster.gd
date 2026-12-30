class_name DecoyCaster
extends Node
## Leaves a decoy where the mage stands. Only one exists at a time; a new one replaces it.

@export var mage: Mage
@export var decoy_scene: PackedScene
@export var mana_cost := 30.0

var _decoy: Decoy


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ability") and mage.is_active and mage.mana.spend(mana_cost):
		_cast()


func _cast() -> void:
	if is_instance_valid(_decoy):
		_decoy.queue_free()
	_decoy = decoy_scene.instantiate()
	_decoy.copy_look(mage.visual)
	_decoy.position = mage.global_position
	mage.get_parent().add_child(_decoy)
