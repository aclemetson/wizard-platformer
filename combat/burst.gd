class_name Burst
extends Node3D
## A short burst of particles and light. Frees itself once the last one is out.

@export var lasts := 0.8
## What it sounds like, by its name in Sound.
@export var sound: StringName

@onready var _light: OmniLight3D = get_node_or_null("Light")


func _ready() -> void:
	reset_physics_interpolation()
	Sound.at(self, sound)
	for part: Node in find_children("*", "CPUParticles3D"):
		part.emitting = true
	var tween := create_tween()
	if _light:
		create_tween().tween_property(_light, "light_energy", 0.0, 0.3)
	tween.tween_interval(lasts)
	tween.tween_callback(queue_free)


## Fills a box instead of bursting from a point, for things that catch fire. It closes in as they
## burn away.
func fill(half_size: Vector3, burn_time: float) -> void:
	for part: CPUParticles3D in find_children("*", "CPUParticles3D"):
		part.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		part.emission_box_extents = half_size
		create_tween().tween_property(part, "emission_box_extents", half_size * 0.15, burn_time)
