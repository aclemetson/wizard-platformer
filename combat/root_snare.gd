class_name RootSnare
extends Area3D
## Roots that hurt everything in reach once and hold enemies in place.

@export var damage := 1
@export var duration := 2.5
@export var burst_scene: PackedScene

const MODELS := preload("res://combat/nature/roots.glb")
const COUNT := 8
const RING := 1.1
## Scale of a root that is still underground.
const BURIED := Vector3(0.5, 0.01, 0.5)

var _time := 0.0

@onready var _roots: Node3D = $Roots


func _ready() -> void:
	reset_physics_interpolation()
	add_child(burst_scene.instantiate())
	_plant()
	for root: Node3D in _roots.get_children():
		var full := root.scale
		root.scale = full * BURIED
		var tween := create_tween()
		tween.tween_property(root, "scale", full, 0.18).set_delay(randf() * 0.05).set_trans(
			Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(duration, false, true).timeout.connect(_wither)
	# An area knows what is inside it only after the physics has run.
	await get_tree().physics_frame
	await get_tree().physics_frame
	_grab()


func _process(delta: float) -> void:
	# They keep squeezing while they hold.
	_time += delta
	for i in _roots.get_child_count():
		_roots.get_child(i).rotation.z = 0.06 * sin(_time * 5.0 + i * 2.4) - 0.05


## A ring of roots, tall and short in turn, all curling inwards.
func _plant() -> void:
	var models := MODELS.instantiate()
	for i in COUNT:
		var root: Node3D = models.get_child([0, 2, 1, 2][i % 4]).duplicate()
		var angle := TAU * (i + randf_range(-0.2, 0.2)) / COUNT
		root.position = Vector3(cos(angle), 0.0, sin(angle)) * RING * randf_range(0.92, 1.08)
		root.rotation.y = PI - angle + randf_range(-0.3, 0.3)
		root.scale = Vector3.ONE * randf_range(0.9, 1.1)
		_roots.add_child(root)
	models.free()


func _wither() -> void:
	var tween := create_tween().set_parallel()
	for root: Node3D in _roots.get_children():
		tween.tween_property(root, "scale", root.scale * BURIED, 0.25).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)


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
