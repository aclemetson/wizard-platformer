extends Flame
## One tongue of the fire the flame dash leaves behind. Flares up, then dies down.


func _ready() -> void:
	super()
	_size *= randf_range(0.7, 1.15)
	strength = 0.3
	var tween := create_tween()
	tween.tween_property(self, "strength", 1.0, 0.07)
	tween.tween_property(self, "strength", 0.0, randf_range(0.25, 0.42)).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
