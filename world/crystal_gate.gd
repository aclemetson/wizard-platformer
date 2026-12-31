class_name CrystalGate
extends SinkingDoor
## The way out of a level's main part. A socket lights up for each crystal found, and once all
## of them are lit it sinks.

const GEM := preload("res://world/kit/socket_gem.glb")
const SOCKETS: Array[Vector3] = [
	Vector3(0, 2, 0), Vector3(0, 3.05, 0), Vector3(0.91, 2.52, 0), Vector3(0.91, 1.47, 0),
	Vector3(0, 0.95, 0), Vector3(-0.91, 1.47, 0), Vector3(-0.91, 2.52, 0),
]

## One for each socket at most.
@export_range(1, 7) var needed := 7

var _lit := 0


func show_found(found: int) -> void:
	while _lit < mini(found, needed):
		var gem: Node3D = GEM.instantiate()
		gem.position = SOCKETS[_lit]
		add_child(gem)
		create_tween().tween_property(gem, "scale", Vector3.ONE, 0.5).from(Vector3.ONE * 0.01).set_trans(
			Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_lit += 1
	if _lit == needed and not is_open:
		create_tween().tween_callback(open).set_delay(0.8)
