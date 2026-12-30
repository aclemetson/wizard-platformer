class_name Crystal
extends Area3D
## A collectible. Any mage picks it up by touching it.

signal collected

@export var spin_speed := 2.0

@onready var _mesh: Node3D = $Mesh


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_mesh.rotate_y(spin_speed * delta)


func _on_body_entered(body: Node3D) -> void:
	if not monitoring or body is not Mage:
		return
	set_deferred("monitoring", false)
	collected.emit()
	var tween := create_tween().set_parallel()
	tween.tween_property(_mesh, "position:y", 1.5, 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(_mesh, "scale", Vector3.ONE * 0.01, 0.3).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
