class_name Burnable
extends StaticBody3D
## An obstacle that fire clears. Stops blocking as soon as it catches.

signal burned

const BURNING := preload("res://combat/fire/burning.tscn")

@export var burn_time := 0.5

@onready var _collision: CollisionShape3D = $Collision
@onready var _visual: Node3D = $Visual


## Burned on an earlier visit.
func restore() -> void:
	remove_from_group("burnable")
	queue_free()


func burn() -> void:
	if not is_in_group("burnable"):
		return
	remove_from_group("burnable")
	_collision.set_deferred("disabled", true)
	burned.emit()

	var fire: Burst = BURNING.instantiate()
	fire.transform = transform * _collision.transform
	get_parent().add_child(fire)
	var box := _collision.shape as BoxShape3D
	fire.fill(box.size / 2.0 if box else Vector3.ONE * 0.5, burn_time)

	var flame := StandardMaterial3D.new()
	flame.albedo_color = Color(1.0, 0.42, 0.13)
	flame.emission_enabled = true
	flame.emission = Color(1.0, 0.35, 0.05)
	for mesh: MeshInstance3D in _visual.find_children("*", "MeshInstance3D", true, false):
		var material := mesh.get_active_material(0) as BaseMaterial3D
		if material and material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			mesh.hide() # A see-through sheet would flare up as a solid block.
		mesh.material_override = flame

	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector3.ONE * 0.01, burn_time).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
