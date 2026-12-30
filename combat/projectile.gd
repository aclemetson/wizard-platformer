class_name Projectile
extends Area3D
## Flies straight until it hits something, then leaves a burst. Each kind overrides _hit().

@export var speed := 20.0
@export var lifetime := 1.5
@export var burst_scene: PackedScene

var direction := Vector3.FORWARD

@onready var _mesh: Node3D = $Mesh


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
	var burst: Node3D = burst_scene.instantiate()
	burst.position = position - direction * 0.15
	get_parent().add_child(burst)
	queue_free()
