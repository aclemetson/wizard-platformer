class_name Party
extends Node3D
## Holds the playable mages as children. One is in the world at a time; switching swaps in
## the next one on the spot, in child order.

signal switched(mage: Mage)

@export var camera_rig: CameraRig

var active: Mage

var _mages: Array[Mage] = []


func _ready() -> void:
	for child in get_children():
		if child is Mage:
			_mages.append(child)
			child.leave_play()
	active = _mages[0]
	active.enter_play()
	camera_rig.target = active


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("switch_character"):
		switch_to(_mages[(_mages.find(active) + 1) % _mages.size()])


func switch_to(mage: Mage) -> void:
	if mage == active:
		return
	var previous := active
	active = mage
	active.enter_play()
	active.copy_motion(previous)
	previous.leave_play()
	camera_rig.target = active
	switched.emit(active)
