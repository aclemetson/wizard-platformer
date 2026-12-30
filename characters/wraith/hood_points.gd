extends Node
## Makes the two points of Wraith's hood bob after her head.

## Wobbles per second squared, and how fast they settle.
const PULL := 160.0
const SETTLE := 7.0
## How strongly the head's own speed throws them about.
const THROW := 0.35

@export var model: Node3D

var _offset := Vector3.ZERO
var _speed := Vector3.ZERO
var _last := Vector3.ZERO
var _last_velocity := Vector3.ZERO

@onready var _points: MeshInstance3D = model.find_child("TailMesh")


func _ready() -> void:
	_last = _points.global_position


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var at := _points.global_transform * Vector3(0, 0.35, 0)
	var velocity := ((at - _last) / delta).limit_length(14.0)
	var push := (velocity - _last_velocity).limit_length(6.0)
	_last = at
	_last_velocity = velocity
	_speed -= _points.global_basis.orthonormalized().inverse() * push * THROW * 3.0
	_speed += (-_offset * PULL - _speed * SETTLE) * minf(delta, 0.03)
	_offset = (_offset + _speed * minf(delta, 0.03)).limit_length(1.4)
	_points.set("blend_shapes/sway_side", _offset.x)
	_points.set("blend_shapes/sway_up", _offset.y)
	_points.set("blend_shapes/sway_front", _offset.z)
