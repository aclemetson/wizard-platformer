class_name Fireball
extends Projectile
## Damages and shoves what can be hurt, burns what can burn.

@export var damage := 2
## Sideways and upward speed given to whatever it hits.
@export var push := 8.0
@export var lift := 3.0
@export var burst_scene: PackedScene


func _ready() -> void:
	# Before super(), which settles the pose, or the tail would swing round from upright.
	$Tail.quaternion = Quaternion(Vector3.UP, -direction)
	$Licks.direction = -direction
	super()


func _physics_process(delta: float) -> void:
	super(delta)
	# Dies down at the end of its reach instead of blinking out.
	scale = Vector3.ONE * clampf(lifetime / 0.15, 0.05, 1.0)


func _hit(body: Node3D) -> void:
	if body.is_in_group("damageable"):
		var away := Vector3(direction.x, 0.0, direction.z).normalized()
		body.take_damage(damage, away * push + Vector3.UP * lift)
		HitPause.play(get_tree())
	if body.is_in_group("burnable"):
		body.burn()


func _burst() -> void:
	set_physics_process(false)
	var burst: Node3D = burst_scene.instantiate()
	burst.position = position - direction * 0.15
	get_parent().add_child(burst)
	queue_free()
