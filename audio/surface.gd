class_name Surface
## Says what is underfoot, for footsteps: "grass", "stone", "wood" or "water".

## Pieces that sound like wood, by the name of their file. Everything else is stone, except a Ground.
const WOOD: Array[String] = [
	"log", "root_arch", "great_tree", "hollow_stump", "lily_pads", "tree_a", "tree_b", "tree_dead", "palm", "sprout",
	"vine_patch", "vine", "pub", "barrel", "bench", "cart", "crate", "stool", "table_long", "table_round", "fence",
]


static func below(body: CollisionObject3D) -> StringName:
	var feet := body.global_position
	for water: MeshInstance3D in body.get_tree().get_nodes_in_group("water"):
		var box := water.global_transform * water.get_aabb()
		if feet.y < box.end.y + 0.05 and feet.y > box.end.y - 3.0 \
				and absf(feet.x - box.get_center().x) < box.size.x / 2.0 \
				and absf(feet.z - box.get_center().z) < box.size.z / 2.0:
			return &"water"
	var query := PhysicsRayQueryParameters3D.create(
		feet + Vector3.UP * 0.3, feet + Vector3.DOWN * 0.7, body.collision_mask, [body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	var node: Node = hit.collider if hit else null
	if node is Ground:
		return &"grass"
	while node:
		if node.scene_file_path:
			return &"wood" if node.scene_file_path.get_file().get_basename() in WOOD else &"stone"
		node = node.get_parent()
	return &"stone"
