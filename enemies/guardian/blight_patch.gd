class_name BlightPatch
extends Corruption
## Corruption that creeps up while a fight goes on. Harmless until it has grown, so there is time
## to step out of it.

@export var grow_time := 1.2


func _ready() -> void:
	set_physics_process(false)
	_visual.scale = Vector3(1.0, 0.02, 1.0)
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector3.ONE, grow_time).set_ease(Tween.EASE_IN)
	tween.tween_callback(_wake)


func _wake() -> void:
	# It may have been purified before it was grown.
	set_physics_process(is_in_group("purifiable"))
