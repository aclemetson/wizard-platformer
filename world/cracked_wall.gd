class_name CrackedWall
extends StaticBody3D
## A wall only something heavy can break: a charging Rootback. Its loose stones fly apart.

signal smashed

const GRAVITY := 18.0
const DUST := preload("res://enemies/effects/crash_burst.tscn")

var _flying: Array[Dictionary] = []

@onready var _visual: Node3D = $Visual


func _ready() -> void:
	set_process(false)


## Smashed on an earlier visit.
func restore() -> void:
	remove_from_group("breakable")
	queue_free()


## `heading` is the way the blow went.
func smash(heading: Vector3) -> void:
	if not is_in_group("breakable"):
		return
	remove_from_group("breakable")
	$Collision.set_deferred("disabled", true)
	smashed.emit()
	Sound.at(self, &"smash")
	for at: Vector3 in [Vector3(-1, 0.6, 0), Vector3(1, 0.6, 0), Vector3(0, 2.4, 0)]:
		var dust: Node3D = DUST.instantiate()
		dust.position = at
		add_child(dust)
	var push := global_basis.inverse() * heading
	for chunk: Node3D in _visual.find_children("*", "MeshInstance3D", true, false):
		if chunk.name.begins_with("Cracks"):
			chunk.hide()
			continue
		_flying.append({
			node = chunk,
			speed = push * randf_range(3.0, 8.0) + Vector3(chunk.position.x * randf_range(1.0, 2.5), randf_range(1.0, 5.0), 0.0),
			spin = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)),
		})
	set_process(true)
	var tween := create_tween()
	tween.tween_interval(1.3)
	tween.tween_property(_visual, "position:y", -1.2, 0.8)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	for piece in _flying:
		var node: Node3D = piece.node
		piece.speed.y -= GRAVITY * delta
		node.position += piece.speed * delta
		if node.position.y < 0.35:
			node.position.y = 0.35
			piece.speed = Vector3(piece.speed.x * 0.6, absf(piece.speed.y) * 0.25, piece.speed.z * 0.6)
			piece.spin *= 0.5
		node.rotation += piece.spin * delta
