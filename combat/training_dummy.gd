extends StaticBody3D
## Takes any number of hits and rocks back on its base each time.

signal damaged(amount: int)

@onready var _visual: Node3D = $Visual

var _tween: Tween


func take_damage(amount: int) -> void:
	damaged.emit(amount)
	if _tween:
		_tween.kill()
	_visual.rotation.x = -0.35
	_tween = create_tween()
	_tween.tween_property(_visual, "rotation:x", 0.0, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(
		Tween.EASE_OUT
	)
