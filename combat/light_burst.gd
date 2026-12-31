extends Node3D
## The look of Aria's burst: a sun opens on the ground, a dome of light rolls out to its edge, and
## sparks rise round the healed mage. LightCaster does the work.

@export var radius := 4.0
@export var duration := 0.4

@onready var _dome: MeshInstance3D = $Dome
@onready var _sun: MeshInstance3D = $Sun
@onready var _light: OmniLight3D = $Light


func _ready() -> void:
	reset_physics_interpolation()
	Sound.at(self, &"light")
	_dome.scale = Vector3.ONE * 0.2
	_sun.scale = Vector3.ONE * 0.2
	var tween := create_tween().set_parallel()
	tween.tween_property(_dome, "scale", Vector3(radius, radius * 0.75, radius), duration).set_trans(
		Tween.TRANS_QUAD
	).set_ease(Tween.EASE_OUT)
	tween.tween_property(_sun, "scale", Vector3.ONE * radius, duration * 0.8).set_trans(
		Tween.TRANS_BACK
	).set_ease(Tween.EASE_OUT)
	tween.tween_property(_sun, "rotation:y", 0.5, 1.1)
	tween.tween_method(_fade.bind(_dome), 1.0, 0.0, duration * 1.3)
	tween.tween_method(_fade.bind(_sun), 1.0, 0.0, 0.6).set_delay(0.5)
	tween.tween_property(_light, "light_energy", 0.0, 0.8)
	tween.chain().tween_interval(0.5)
	tween.chain().tween_callback(queue_free)


func _fade(strength: float, part: MeshInstance3D) -> void:
	part.set_instance_shader_parameter(&"strength", strength)
