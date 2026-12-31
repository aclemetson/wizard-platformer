class_name DecoyCaster
extends Node
## First press sends a decoy gliding ahead. Second press swaps places with it, for free.

@export var mage: Mage
@export var decoy_scene: PackedScene
@export var mana_cost := 30.0
## How long the decoy lingers where the mage was after a swap.
@export var stand_in_time := 3.0

var _decoy: Decoy


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ability") or not mage.is_active:
		return
	if is_instance_valid(_decoy) and not _decoy.is_queued_for_deletion():
		_swap()
	# Only from the ground, or chained swaps would cross any distance.
	elif mage.is_grounded() and mage.mana.spend(mana_cost):
		_send()


func _send() -> void:
	var heading := mage.camera_forward()
	mage.face(heading)
	_decoy = decoy_scene.instantiate()
	_decoy.heading = heading
	_decoy.copy_look(mage.visual)
	_decoy.position = mage.global_position + Vector3.UP * 0.05
	mage.get_parent().add_child(_decoy)
	mage.acted.emit(&"trick")
	Sound.at(mage, &"smoke", 0.0, 1.2)


func _swap() -> void:
	var left_behind := mage.global_position
	mage.teleport(_decoy.global_position)
	_decoy.stand_in_at(left_behind, stand_in_time)
	_decoy = null
	var smoke: Node3D = Decoy.SMOKE.instantiate()
	smoke.position = mage.position
	mage.get_parent().add_child(smoke)
	mage.acted.emit(&"snap")
