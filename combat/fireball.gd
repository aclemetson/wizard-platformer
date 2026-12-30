class_name Fireball
extends Area3D
## Flies straight until it hits something, then damages it, burns it, or just fizzles.

@export var speed := 20.0
@export var damage := 1
## Sideways and upward speed given to whatever it hits.
@export var push := 8.0
@export var lift := 3.0
@export var lifetime := 1.5

var direction := Vector3.FORWARD

@onready var _mesh: MeshInstance3D = $Mesh
@onready var _light: OmniLight3D = $Light


func _ready() -> void:
	reset_physics_interpolation()
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if not is_physics_processing():
		return
	if body.is_in_group("damageable"):
		var away := Vector3(direction.x, 0.0, direction.z).normalized()
		body.take_damage(damage, away * push + Vector3.UP * lift)
		HitPause.play(get_tree())
	if body.is_in_group("burnable"):
		body.burn()
	_burst()


func _burst() -> void:
	set_physics_process(false)
	set_deferred("monitoring", false)
	var tween := create_tween().set_parallel()
	tween.tween_property(_mesh, "scale", Vector3.ONE * 2.5, 0.12)
	tween.tween_property(_mesh, "transparency", 1.0, 0.12)
	tween.tween_property(_light, "light_energy", 0.0, 0.12)
	tween.chain().tween_callback(queue_free)
