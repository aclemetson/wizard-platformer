class_name RootSnare
extends Area3D
## Roots that hurt everything in reach once and hold enemies in place.

@export var damage := 1
@export var duration := 2.5

@onready var _roots: Node3D = $Roots


func _ready() -> void:
	reset_physics_interpolation()
	_roots.scale = Vector3(1.0, 0.01, 1.0)
	var tween := create_tween()
	tween.tween_property(_roots, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	tween.tween_property(_roots, "scale", Vector3(1.0, 0.01, 1.0), 0.25).set_delay(duration - 0.15)
	tween.tween_callback(queue_free)
	# An area knows what is inside it only after the physics has run.
	await get_tree().physics_frame
	await get_tree().physics_frame
	_grab()


func _grab() -> void:
	var caught := false
	for body in get_overlapping_bodies():
		if body.is_in_group("damageable"):
			body.take_damage(damage)
			caught = true
		if body.is_in_group("snareable"):
			body.snare(duration)
	if caught:
		HitPause.play(get_tree())
