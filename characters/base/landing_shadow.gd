extends Decal
## Dark spot on the first surface below the mage, to show where a jump will land.

const REACH := 14.0
const START_HEIGHT := 0.3
## How far the decal reaches past the surface, so slopes are covered too.
const OVERLAP := 0.3

@onready var _mage: CollisionObject3D = get_parent()


func _physics_process(_delta: float) -> void:
	var from := _mage.global_position + Vector3.UP * START_HEIGHT
	var query := PhysicsRayQueryParameters3D.create(
		from, from + Vector3.DOWN * REACH, _mage.collision_mask, [_mage.get_rid()]
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	visible = not hit.is_empty()
	if visible:
		var depth: float = from.y - hit.position.y + OVERLAP
		size.y = depth
		position.y = START_HEIGHT - depth / 2.0
