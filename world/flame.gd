class_name Flame
extends MeshInstance3D
## A flame with a flickering light. Scale the node to size it, or change `strength` while playing.
## It stands upright however its parent turns, and streams back when it is carried along.

@export var light_energy := 0.5
## Off for flames that point somewhere on purpose, like a fireball's tail.
@export var upright := true

## 0 is out, 1 is full size.
var strength := 1.0

var _drift := Vector3.ZERO
var _last := Vector3.ZERO

@onready var _size := scale
@onready var _light: OmniLight3D = get_node_or_null("Light")


func _ready() -> void:
	_last = global_position
	set_instance_shader_parameter(&"seed", randf() * TAU)


func _process(delta: float) -> void:
	if _light:
		var time := Time.get_ticks_msec() / 1000.0
		_light.light_energy = light_energy * strength * (1.0 + 0.12 * sin(time * 11.0) + 0.1 * sin(time * 17.3 + 1.0))
	if not upright or delta <= 0.0:
		return
	visible = strength > 0.02
	var velocity := (global_position - _last) / delta
	_last = global_position
	_drift = _drift.lerp(velocity.limit_length(12.0), 1.0 - exp(-9.0 * delta))
	var up := (Vector3.UP - _drift * 0.16).normalized()
	var stretch := 1.0 + 0.05 * _drift.length()
	global_basis = Basis(Quaternion(Vector3.UP, up)) * Basis.from_scale(
		_size * maxf(strength, 0.01) * Vector3(1.0, stretch, 1.0))
