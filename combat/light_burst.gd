extends Node3D
## The look of Aria's burst. LightCaster does the work.

@export var radius := 4.0
@export var duration := 0.35

@onready var _shell: MeshInstance3D = $Shell
@onready var _light: OmniLight3D = $Light


func _ready() -> void:
	reset_physics_interpolation()
	_shell.scale = Vector3.ONE * 0.2
	var tween := create_tween().set_parallel()
	tween.tween_property(_shell, "scale", Vector3.ONE * radius, duration).set_trans(
		Tween.TRANS_QUAD
	).set_ease(Tween.EASE_OUT)
	tween.tween_property(_shell, "transparency", 1.0, duration)
	tween.tween_property(_light, "light_energy", 0.0, duration)
	tween.chain().tween_callback(queue_free)
