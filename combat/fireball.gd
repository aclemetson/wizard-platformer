class_name Fireball
extends Projectile
## Damages and shoves what can be hurt, burns what can burn.

@export var damage := 2
## Sideways and upward speed given to whatever it hits.
@export var push := 8.0
@export var lift := 3.0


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
	# Burning first: some things go off instead of being hurt.
	if body.is_in_group("burnable"):
		body.burn()
	if body.is_in_group("damageable"):
		var away := Vector3(direction.x, 0.0, direction.z).normalized()
		body.take_damage(damage, away * push + Vector3.UP * lift)
		HitPause.play(get_tree())
