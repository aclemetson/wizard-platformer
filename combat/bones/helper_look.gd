extends Node3D
## Moves the skeleton's bones: it climbs out of the ground, scurries, swings and falls apart.

const CRUMBLE := preload("res://combat/bones/crumble_burst.tscn")
const GRAVE := preload("res://combat/bones/grave_burst.tscn")
const CLIMB_TIME := 0.45

var walking := false

var _time := 0.0
var _stride := 0.0
var _swing := 0.0

@onready var _model: Node3D = $Model
@onready var _skull: Node3D = $Model/Skull
@onready var _torso: Node3D = $Model/Torso
@onready var _arms: Array[Node3D] = [$Model/ArmL, $Model/ArmR]
@onready var _legs: Array[Node3D] = [$Model/LegL, $Model/LegR]
@onready var _rest := _skull.position


func _ready() -> void:
	add_child(GRAVE.instantiate())
	_model.position.y = -1.0
	create_tween().tween_property(_model, "position:y", 0.0, CLIMB_TIME).set_trans(
		Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	_stride = move_toward(_stride, 1.0 if walking else 0.0, delta * 7.0)
	_swing = move_toward(_swing, 0.0, delta * 3.2)
	var step := sin(_time * 15.0)
	# The skull is only resting on top, so it rattles along behind.
	_skull.position = _rest + Vector3(0, 0.02 * absf(step) * _stride + 0.006 * sin(_time * 3.0), 0)
	_skull.rotation = Vector3(0.1 * _stride + 0.5 * _swing, 0.12 * sin(_time * 1.3) * (1.0 - _stride),
		0.16 * sin(_time * 15.0 - 0.7) * _stride + 0.06 * sin(_time * 2.1))
	_torso.rotation = Vector3(0.18 * _stride + 0.4 * _swing, 0.2 * step * _stride, 0)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = -0.85 * step * side * _stride
		_arms[i].rotation = Vector3(0.7 * step * side * _stride - 1.3 * _stride * 0.5 + 0.06 * sin(_time * 2.0 + i), 0,
			0.12 * side)
	_arms[1].rotation.x -= 2.6 * sin(_swing * PI)


func strike() -> void:
	_swing = 1.0


func crumble() -> void:
	add_child(CRUMBLE.instantiate())
	_model.hide()
