class_name Corruption
extends Area3D
## Tainted ground. Touching it hurts and throws the mage back out along the local +Z side,
## even right after a hit, so nobody can run through on borrowed time. The haze above it stops
## jumps, and dispels decoys. Purifying clears it all.

signal purified

@export var damage := 1
@export var push := Vector3(0.0, 6.0, 9.0)
@export var clear_time := 0.8

const CLEANSE := preload("res://combat/light/cleanse_burst.tscn")

@onready var _visual: Node3D = $Visual
@onready var _size: Vector3 = $Collision.shape.size


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body is Decoy:
			body.vanish()
			continue
		if body is Mage and body.velocity.y <= 0.1 and _reaches(body.global_position):
			var away := global_basis * push
			body.knock_back(away)
			body.take_damage(damage, away)


## The overlap list is a tick old, so it still names a mage who was just sent back to the start.
func _reaches(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) < _size.x / 2.0 + 1.0 and absf(local.z) < _size.z / 2.0 + 1.0


## Purified on an earlier visit.
func restore() -> void:
	remove_from_group("purifiable")
	queue_free()


func purify() -> void:
	if not is_in_group("purifiable"):
		return
	remove_from_group("purifiable")
	set_physics_process(false)
	purified.emit()
	add_child(CLEANSE.instantiate())
	var tween := create_tween().set_parallel()
	for mesh: MeshInstance3D in _visual.find_children("*", "MeshInstance3D", true, false):
		var material: Material = mesh.get_active_material(0).duplicate()
		mesh.material_override = material
		if material is StandardMaterial3D:
			var pale := Color(1.0, 0.95, 0.7, material.albedo_color.a)
			tween.tween_property(material, "albedo_color", pale, clear_time * 0.4)
		tween.tween_property(mesh, "scale", Vector3(1.0, 0.01, 1.0), clear_time)
		tween.tween_property(mesh, "transparency", 1.0, clear_time)
	# The sparks take longer to rise than the ground does to clear.
	tween.chain().tween_interval(2.4)
	tween.chain().tween_callback(queue_free)
