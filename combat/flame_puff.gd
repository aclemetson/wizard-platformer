extends MeshInstance3D
## One piece of the flame dash's trail.


func _ready() -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * 0.05, 0.3)
	tween.tween_callback(queue_free)
