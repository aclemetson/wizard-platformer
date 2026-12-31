class_name PlateDoor
extends SinkingDoor
## Opens once all its plates are down at the same moment.

@export var plates: Array[PressurePlate] = []


func _physics_process(_delta: float) -> void:
	if not is_open and plates.all(func(plate: PressurePlate) -> bool: return plate.pressed):
		open()
