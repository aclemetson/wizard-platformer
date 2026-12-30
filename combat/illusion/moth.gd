class_name Moth
extends Node3D
## A moth of light, beating its wings. Flies along its own -Z.

@export var beats_per_second := 7.0

var _time := randf()

@onready var _left: Node3D = $Model/WingL
@onready var _right: Node3D = $Model/WingR


func _process(delta: float) -> void:
	_time += delta
	var lift := 0.35 + 0.85 * sin(_time * TAU * beats_per_second)
	# The model faces the other way, so its left is this node's right.
	_left.rotation.z = lift
	_right.rotation.z = -lift
