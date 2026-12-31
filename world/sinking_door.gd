class_name SinkingDoor
extends AnimatableBody3D
## A slab that sinks into the ground and stays open. Each kind decides when to call open().

signal opened

@export var drop := 4.2
@export var open_time := 0.8

var is_open := false


## Opened on an earlier visit.
func restore() -> void:
	is_open = true
	position.y -= drop
	hide()


func open() -> void:
	if is_open:
		return
	is_open = true
	opened.emit()
	Sound.at(self, &"door")
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "position:y", position.y - drop, open_time).set_trans(
		Tween.TRANS_QUAD
	).set_ease(Tween.EASE_IN)
	tween.tween_callback(hide)
