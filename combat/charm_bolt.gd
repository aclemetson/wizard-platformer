class_name CharmBolt
extends Projectile
## A moth of light that turns a small enemy into an ally for a while.

@export var duration := 8.0


func _ready() -> void:
	_mesh.basis = Basis.looking_at(direction) * _mesh.basis
	$Smoke.direction = -direction
	super()


func _physics_process(delta: float) -> void:
	super(delta)
	# Flutters about its path. Only the moth moves: what it hits is decided by the straight line.
	_mesh.position = Vector3.UP * 0.1 * sin(lifetime * 23.0)
	_mesh.scale = Vector3.ONE * 1.5 * clampf(lifetime / 0.15, 0.05, 1.0)


func _hit(body: Node3D) -> void:
	if body.is_in_group("charmable"):
		body.charm(duration)
		HitPause.play(get_tree())
