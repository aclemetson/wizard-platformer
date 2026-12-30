class_name Projectile
extends Area3D
## Flies straight until it hits something, then bursts. Each kind overrides _hit().

@export var speed := 20.0
@export var lifetime := 1.5

var direction := Vector3.FORWARD
## The mage who threw it.
var caster: Mage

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


func _hit(_body: Node3D) -> void:
	pass


func _on_body_entered(body: Node3D) -> void:
	if not is_physics_processing():
		return
	_hit(body)
	_burst()


func _burst() -> void:
	set_physics_process(false)
	set_deferred("monitoring", false)
	var tween := create_tween().set_parallel()
	tween.tween_property(_mesh, "scale", Vector3.ONE * 2.5, 0.12)
	tween.tween_property(_mesh, "transparency", 1.0, 0.12)
	tween.tween_property(_light, "light_energy", 0.0, 0.12)
	tween.chain().tween_callback(queue_free)
