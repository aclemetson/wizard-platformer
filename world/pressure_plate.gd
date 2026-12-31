class_name PressurePlate
extends Area3D
## Down while a mage or a skeleton stands on it.

var pressed := false

@onready var _button: MeshInstance3D = find_child("Button", true, false)
@onready var _up_height := _button.position.y
@onready var _material: StandardMaterial3D = _button.get_active_material(0).duplicate()


func _ready() -> void:
	_button.material_override = _material


func _physics_process(_delta: float) -> void:
	var now := has_overlapping_bodies()
	if now == pressed:
		return
	pressed = now
	Sound.at(self, &"plate", 0.0 if pressed else -6.0, 1.0 if pressed else 1.25)
	_button.position.y = _up_height - (0.08 if pressed else 0.0)
	_material.emission_enabled = pressed
