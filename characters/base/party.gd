class_name Party
extends Node3D
## Holds the playable mages as children. One is in the world at a time; switching swaps in
## the next one on the spot, in child order.

signal switched(mage: Mage)

@export var camera_rig: CameraRig

var active: Mage
var mages: Array[Mage] = []


func _ready() -> void:
	for child in get_children():
		if child is Mage:
			mages.append(child)
			child.leave_play()
	active = mages[0]
	active.enter_play()
	camera_rig.target = active


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("switch_character"):
		switch_to(mages[(mages.find(active) + 1) % mages.size()])
	elif event.is_action_pressed("switch_previous"):
		switch_to(mages[mages.find(active) - 1])
	else:
		for i in mages.size():
			if event.is_action_pressed("mage_%d" % (i + 1)):
				switch_to(mages[i])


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
