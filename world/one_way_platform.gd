class_name OneWayPlatform
extends StaticBody3D
## Solid from above only: mages jump up through it and land on top. The origin is the top surface.

const TOLERANCE := 0.05


func _ready() -> void:
	process_physics_priority = -1 # Decide before the mages move.


func _physics_process(_delta: float) -> void:
	for mage: Mage in get_tree().get_nodes_in_group("mages"):
		if mage.global_position.y < global_position.y - TOLERANCE:
			mage.add_collision_exception_with(self)
		else:
			mage.remove_collision_exception_with(self)
