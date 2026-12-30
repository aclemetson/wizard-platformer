extends Node
## The seedling in Thicket's left hand. It shares their magic: it shoots up and glows with every
## spell, then settles again.

const SEED_LIGHT := 0.35

@export var mage: Mage
@export var model: Node3D

var _flare := 0.0
var _size := 1.0

@onready var _motes: CPUParticles3D = model.get_node("Motes")
@onready var _light: OmniLight3D = model.get_node("SeedLight")
@onready var _skeleton: Skeleton3D = model.find_child("Skeleton3D")
@onready var _bone := _skeleton.find_bone("sprout")


func _ready() -> void:
	MageAnimator.hold(_motes, model, "hand_L")
	MageAnimator.hold(_light, model, "sprout")
	mage.acted.connect(_on_acted)


func _process(delta: float) -> void:
	_flare = move_toward(_flare, 0.0, delta)
	var wanted := 1.7 if _flare > 0.0 else 1.0
	_size = lerpf(_size, wanted, 1.0 - exp((-18.0 if _flare > 0.0 else -5.0) * delta))
	# The moves never touch a bone's size, so it is free to use here.
	_skeleton.set_bone_pose_scale(_bone, Vector3.ONE * _size)
	_light.light_energy = SEED_LIGHT * (1.0 + 3.0 * (_size - 1.0))
	_motes.speed_scale = 1.0 + 3.0 * (_size - 1.0)


func _on_acted(move: StringName) -> void:
	if move == &"grow":
		_flare = 0.8
	elif move == &"cast":
		_flare = 0.25
