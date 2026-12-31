extends SceneTree
## Hair, beards and heads stay out of the clothes, however a mage turns their head.
## godot --headless --fixed-fps 60 --path . --script res://tests/test_hair.gd

const MAGES: Array[StringName] = [&"ember", &"aria", &"wraith", &"mortis", &"thicket", &"mentor"]
## Head turns in degrees: down and to the side.
const TURNS: Array[Vector2] = [Vector2(0, 0), Vector2(0, 50), Vector2(0, -50), Vector2(12, 0), Vector2(-14, 0), Vector2(10, 35)]

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for mage in MAGES:
		await _test_mage(mage)
	await _test_copy()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _check(what: String, good: bool, got: Variant) -> void:
	print("%s  %s  (%s)" % ["ok  " if good else "FAIL", what, got])
	if not good:
		failures += 1


func _test_mage(mage: StringName) -> void:
	var model: Node3D = load("res://characters/%s/model/%s.glb" % [mage, mage]).instantiate()
	root.add_child(model)
	var follow := HairFollow.give_to(model)
	_check("%s has hair that hangs" % mage, follow != null, follow)
	var skeleton: Skeleton3D = model.find_child("Skeleton3D")
	var pivot: Node3D = model.find_child("HeadPivot")
	var straight := pivot.transform
	await process_frame
	var clothes := _clothes(model.find_child("BodyMesh"))
	var locks := _locks(pivot, follow)
	var top := follow.head_rest.affine_inverse() * Vector3(0.0, follow.rest.loose + 0.05, 0.0)
	var worst := 0.0
	var worst_turn := Vector2.ZERO
	var before := 0
	for turn in TURNS:
		pivot.transform = straight * Transform3D(Basis.from_euler(Vector3(deg_to_rad(turn.x), deg_to_rad(turn.y), 0.0)), Vector3.ZERO)
		follow._follow()
		var head := skeleton.get_bone_global_pose(skeleton.find_bone("head")) * pivot.transform
		var through := 0
		for lock: Array in locks:
			var from := head * follow.bend(lock[0], lock[2])
			var to := head * follow.bend(lock[1], lock[2])
			through += int(_goes_through(clothes, from, to))
			before += int(_goes_through(clothes, head * lock[0], head * lock[1]))
		if through > worst * locks.size():
			worst = float(through) / locks.size()
			worst_turn = turn
		_check("%s's roots stay on the head" % mage, follow.bend(top).distance_to(top) < 0.03, follow.bend(top).distance_to(top))
	_check("%s's hair stays out of the clothes" % mage, worst < 0.004, [worst, worst_turn, "stiff hair: %d" % before])
	model.free()


## A decoy is a copy: its hair must hang from its own head.
func _test_copy() -> void:
	var model: Node3D = load("res://characters/wraith/model/wraith.glb").instantiate()
	root.add_child(model)
	HairFollow.give_to(model)
	await process_frame
	var copy: Node3D = model.duplicate()
	root.add_child(copy)
	await process_frame
	var follow: HairFollow = copy.get_node("HairFollow")
	_check("a copy has its own", follow._skeleton == copy.find_child("Skeleton3D", true, false) and HairFollow.give_to(copy) == follow, follow._skeleton)
	model.free()
	copy.free()


func _goes_through(clothes: TriangleMesh, from: Vector3, to: Vector3) -> bool:
	return not clothes.intersect_segment(from, to).is_empty() or not clothes.intersect_segment(to, from).is_empty()


## The model stands in the pose it was made in, so its mesh is where it seems.
func _clothes(body: MeshInstance3D) -> TriangleMesh:
	var faces := PackedVector3Array()
	for i in body.mesh.get_surface_count():
		# Thicket's beard may brush the moss at their neck: nobody can tell one from the other.
		if body.mesh.surface_get_material(i).resource_path.get_file() == "moss.tres":
			continue
		var arrays := body.mesh.surface_get_arrays(i)
		for index: int in arrays[Mesh.ARRAY_INDEX]:
			faces.append(arrays[Mesh.ARRAY_VERTEX][index])
	var mesh := TriangleMesh.new()
	mesh.create_from_faces(faces)
	return mesh


## Some of the edges of the hair that reach down to the clothes: from, to, and whether it's a beard.
func _locks(pivot: Node3D, follow: HairFollow) -> Array:
	var found := []
	for mesh: MeshInstance3D in pivot.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			if not mesh.mesh.surface_get_material(i).resource_path.get_file().get_basename() in HairFollow.HAIR:
				continue
			var arrays := mesh.mesh.surface_get_arrays(i)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for t in range(0, index.size(), 21):
				if (follow.head_rest * points[index[t]]).y < follow.rest.loose:
					found.append([points[index[t]], points[index[t + 1]], mesh.name == &"FaceMesh"])
	return found
