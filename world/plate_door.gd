class_name PlateDoor
extends AnimatableBody3D
## Sinks into the ground once all its plates are down at the same moment, then stays open.

signal opened

@export var plates: Array[PressurePlate] = []
@export var drop := 4.2
@export var open_time := 0.8

var is_open := false


func _physics_process(_delta: float) -> void:
	if not is_open and plates.all(func(plate: PressurePlate) -> bool: return plate.pressed):
		_open()


func _open() -> void:
	is_open = true
	opened.emit()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "position:y", position.y - drop, open_time).set_trans(
		Tween.TRANS_QUAD
	).set_ease(Tween.EASE_IN)
	tween.tween_callback(hide)
