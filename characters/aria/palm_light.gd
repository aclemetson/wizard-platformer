extends Node
## The small sun in Aria's left hand. Its rings turn slowly, and spin up when it shines.

const GLOW := 0.5

@export var mage: Mage
@export var model: Node3D

var _flare := 0.0
var _size := 1.0
var _turn := 0.0

@onready var _light: OmniLight3D = model.get_node("PalmLight")
@onready var _motes: CPUParticles3D = model.get_node("Motes")
@onready var _skeleton: Skeleton3D = model.find_child("Skeleton3D")
@onready var _palm := _skeleton.find_bone("palm")
@onready var _rings := _skeleton.find_bone("orbit")


func _ready() -> void:
	MageAnimator.hold(_light, model, "palm")
	MageAnimator.hold(_motes, model, "palm")
	mage.acted.connect(_on_acted)


func _process(delta: float) -> void:
	_flare = move_toward(_flare, 0.0, delta)
	var wanted := 1.8 if _flare > 0.0 else 1.0
	_size = lerpf(_size, wanted, 1.0 - exp((-18.0 if _flare > 0.0 else -4.0) * delta))
	_turn = wrapf(_turn + delta * (0.9 + 14.0 * (_size - 1.0)), 0.0, TAU)
	_skeleton.set_bone_pose_scale(_palm, Vector3.ONE * _size)
	_skeleton.set_bone_pose_rotation(_rings,
		_skeleton.get_bone_rest(_rings).basis.get_rotation_quaternion() * Quaternion(Vector3.UP, _turn))
	_light.light_energy = GLOW * (1.0 + 4.0 * (_size - 1.0))
	_motes.speed_scale = 1.0 + 3.0 * (_size - 1.0)


func _on_acted(move: StringName) -> void:
	if move == &"cast":
		_flare = 0.4
	elif move == &"bless":
		_flare = 0.8
