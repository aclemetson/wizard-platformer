class_name Crystal
extends Area3D
## A collectible. Any mage picks it up by touching it.

signal collected

@export var spin_speed := 2.0

## Shown where it was, if set.
@export var burst_scene: PackedScene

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
	Sound.at(self, &"crystal")
	if burst_scene:
		var burst: Node3D = burst_scene.instantiate()
		burst.position = position
		get_parent().add_child(burst)
	var tween := create_tween().set_parallel()
	tween.tween_property(_mesh, "position:y", 1.5, 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(_mesh, "scale", Vector3.ONE * 0.01, 0.3).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)


## Found on an earlier visit.
func restore() -> void:
	set_deferred("monitoring", false)
	hide()
	queue_free()


## Out of sight and out of reach until something reveals it.
func set_hidden(away: bool) -> void:
	set_deferred("monitoring", not away)
	visible = not away
	if not away:
		create_tween().tween_property(_mesh, "scale", Vector3.ONE, 0.5).from(Vector3.ONE * 0.01).set_trans(
			Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
