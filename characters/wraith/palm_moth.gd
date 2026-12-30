extends Node
## The moth of light in Wraith's left hand. It flutters while she waits, beats hard when she moves,
## and is what gets thrown: a cast sends it off, and another one unfolds in its place.

const GLOW := 0.45

@export var mage: Mage
@export var model: Node3D

var _gone := 0.0
var _size := 1.0
var _beat := 0.0

@onready var _light: OmniLight3D = model.get_node("PalmLight")
@onready var _motes: CPUParticles3D = model.get_node("Motes")
@onready var _skeleton: Skeleton3D = model.find_child("Skeleton3D")
@onready var _palm := _skeleton.find_bone("palm")
@onready var _wings: Array[int] = [_skeleton.find_bone("wing_L"), _skeleton.find_bone("wing_R")]


func _ready() -> void:
	MageAnimator.hold(_light, model, "palm")
	MageAnimator.hold(_motes, model, "palm")
	mage.acted.connect(_on_acted)


func _process(delta: float) -> void:
	_gone -= delta
	var wanted := 0.0 if _gone > 0.0 else 1.0
	_size = lerpf(_size, wanted, 1.0 - exp((-30.0 if wanted == 0.0 else -7.0) * delta))
	var busy := Vector2(mage.velocity.x, mage.velocity.z).length() > 1.0 or not mage.is_grounded()
	_beat += delta * (26.0 if busy else 9.0)
	var time := _beat * 0.31
	_skeleton.set_bone_pose_scale(_palm, Vector3.ONE * maxf(_size, 0.01))
	_skeleton.set_bone_pose_position(_palm,
		_skeleton.get_bone_rest(_palm).origin + Vector3(sin(time), 1.4 * sin(time * 1.7), cos(time * 1.3)) * 0.008)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var frame := _skeleton.get_bone_global_rest(_wings[i]).basis.orthonormalized()
		var turn := Basis(Vector3.UP, -side * (0.35 + 0.55 * sin(_beat)))
		var rest := _skeleton.get_bone_rest(_wings[i]).basis
		_skeleton.set_bone_pose_rotation(_wings[i], (rest * frame.inverse() * turn * frame).get_rotation_quaternion())
	_light.light_energy = GLOW * _size


func _on_acted(move: StringName) -> void:
	if move == &"cast":
		_gone = 0.4
