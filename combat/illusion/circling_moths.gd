extends Node3D
## Two moths circling whatever has been charmed.

const SPEED := 3.2


func _process(delta: float) -> void:
	rotation.y += SPEED * delta
	for i in get_child_count():
		get_child(i).position.y = 0.12 * sin(rotation.y * 1.7 + i * PI)
