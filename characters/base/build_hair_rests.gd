extends SceneTree
## Measures what each mage's hair lies on and saves it beside their model. Run it after changing a
## model's clothes or hair:
##   godot --headless --path . --script res://characters/base/build_hair_rests.gd [-- mage ...]

## Per mage: where hair stops going with the head, where it lies on the chest, and a height
## halfway up a standing collar that hair hangs inside of, or 0. A long beard has its own two heights.
const MAGES := {
	&"ember": [1.42, 1.27, 0.0],
	&"aria": [1.50, 1.43, 0.0],
	&"wraith": [1.50, 1.37, 0.0],
	&"mortis": [1.68, 1.58, 1.60],
	&"thicket": [1.45, 1.32, 0.0, 1.50, 1.38],
	&"mentor": [1.73, 1.62, 1.58],
}
const CELL := 0.006
const FAR := 1e6


func _initialize() -> void:
	var names := OS.get_cmdline_user_args()
	for mage: StringName in MAGES:
		if names.is_empty() or String(mage) in names:
			_build(mage)
	quit()


func _build(mage: StringName) -> void:
	var folder := "res://characters/%s/model/%s" % [mage, mage]
	var model: Node3D = load(folder + ".glb").instantiate()
	var skeleton: Skeleton3D = model.find_child("Skeleton3D")
	var pivot: Node3D = model.find_child("HeadPivot")
	var head := skeleton.get_bone_global_rest(skeleton.find_bone("head")) * pivot.transform
	var box := AABB()
	for mesh: MeshInstance3D in pivot.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			if mesh.mesh.surface_get_material(i).resource_path.get_file().get_basename() in HairFollow.HAIR:
				for point: Vector3 in mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					box = box.expand(head * point) if box.has_volume() or box.size else AABB(head * point, Vector3.ONE * 0.001)
	# A head can turn, so the box is as wide as the hair reaches in any direction.
	var wide := maxf(maxf(absf(box.position.x), absf(box.end.x)), maxf(absf(box.position.z), absf(box.end.z))) + 0.08
	var low := box.position.y - 0.09
	var high: float = MAGES[mage][0] + 0.06
	var corner := Vector3(-wide, low, -wide)
	var cells := Vector3i((Vector3(wide, high, wide) - corner) / CELL) + Vector3i.ONE
	var full := PackedByteArray()
	full.resize(cells.x * cells.y * cells.z)
	_fill_clothes(model.find_child("BodyMesh"), skeleton, corner, cells, full)
	if MAGES[mage][2]:
		_keep_in(full, cells, corner, MAGES[mage][2])
	else:
		for y in cells.y:
			_fill_slice(full, cells, y)
	for i in full.size():
		full[i] = mini(full[i], 1)
	var out := _distances(full, cells, 1)
	var inside := _distances(full, cells, 0)
	var far := PackedFloat32Array()
	far.resize(full.size())
	for i in full.size():
		far[i] = clampf((sqrt(out[i]) - sqrt(inside[i])) * CELL, -0.2, 0.2)
	var rest := HairRest.new()
	rest.corner = corner - Vector3.ONE * CELL * 0.5
	rest.size = Vector3(cells) * CELL
	rest.loose = MAGES[mage][0]
	rest.rests = MAGES[mage][1]
	if MAGES[mage].size() > 3:
		rest.beard_loose = MAGES[mage][3]
		rest.beard_rests = MAGES[mage][4]
	rest.arms = _arm_thickness(model.find_child("BodyMesh"), skeleton, folder.get_base_dir())
	if MAGES[mage][2]:
		# Their hair hangs between the neck and the collar, where no arm gets.
		rest.arms.x = 0.0
	rest.cells = cells
	rest.field = _as_bytes(_smoothed(far, cells))
	ResourceSaver.save(rest, folder + "_hair_rest.res", ResourceSaver.FLAG_COMPRESS)
	print("%s: %s cells, arms %s" % [mage, cells, rest.arms])
	model.free()


## Marks every cell the clothes go through. Lower arms and hands move too much to count.
func _fill_clothes(body: MeshInstance3D, skeleton: Skeleton3D, corner: Vector3, cells: Vector3i, full: PackedByteArray) -> void:
	for surface in body.mesh.get_surface_count():
		var arrays := body.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var each := bones.size() / points.size()
		var moves: Array[bool] = []
		for b in body.skin.get_bind_count():
			var bone := String(body.skin.get_bind_name(b))
			if bone.is_empty():
				bone = skeleton.get_bone_name(body.skin.get_bind_bone(b))
			moves.append(bone.begins_with("forearm") or bone.begins_with("hand") or bone.begins_with("sleeve"))
		for t in range(0, index.size(), 3):
			var away := 0.0
			for k in each:
				if moves[bones[index[t] * each + k]]:
					away += weights[index[t] * each + k]
			if away > 0.5:
				continue
			var a := (points[index[t]] - corner) / CELL
			var ab := (points[index[t + 1]] - corner) / CELL - a
			var ac := (points[index[t + 2]] - corner) / CELL - a
			var steps := ceili(maxf(maxf(ab.length(), ac.length()), (ac - ab).length()) * 1.5) + 1
			for i in steps + 1:
				for j in steps + 1 - i:
					var at := Vector3i((a + ab * (float(i) / steps) + ac * (float(j) / steps)).round())
					if at.x >= 0 and at.y >= 0 and at.z >= 0 and at.x < cells.x and at.y < cells.y and at.z < cells.z:
						full[at.x + cells.x * (at.y + cells.y * at.z)] = 1


## Behind a standing collar everything is full, so that the hair inside it stays there.
func _keep_in(full: PackedByteArray, cells: Vector3i, corner: Vector3, height: float) -> void:
	var level := int((height - corner.y) / CELL)
	const NECK := 0.075
	for z in cells.z:
		for x in cells.x:
			var at := Vector2(corner.x + x * CELL, corner.z + z * CELL)
			var far := at.length()
			var way := at / maxf(far, 0.001)
			var behind_collar := false
			for step in range(int(NECK / CELL), int(0.26 / CELL)):
				behind_collar = behind_collar or _is_full(full, cells, corner, way * step * CELL, level)
			if not behind_collar:
				continue
			for y in cells.y:
				for step in range(int(NECK / CELL), int(far / CELL)):
					if _is_full(full, cells, corner, way * step * CELL, y) and full[x + cells.x * (y + cells.y * z)] == 0:
						full[x + cells.x * (y + cells.y * z)] = 2
						break


func _is_full(full: PackedByteArray, cells: Vector3i, corner: Vector3, at: Vector2, y: int) -> bool:
	var x := roundi((at.x - corner.x) / CELL)
	var z := roundi((at.y - corner.z) / CELL)
	return x >= 0 and z >= 0 and x < cells.x and z < cells.z and full[x + cells.x * (y + cells.y * z)] == 1


## Nearly all of the sleeve is within this of the bone, at the shoulder, the elbow and the wrist.
func _arm_thickness(body: MeshInstance3D, skeleton: Skeleton3D, folder: String) -> Vector3:
	var joints: Array[Vector3] = []
	for bone: String in ["upper_arm_L", "forearm_L", "hand_L"]:
		joints.append(skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin)
	var found: Array[Array] = [[], [], []]
	for surface in body.mesh.get_surface_count():
		# A mantle lies on the arms and isn't part of them.
		if ResourceLoader.exists(folder.path_join("mantle_" + body.mesh.surface_get_material(surface).resource_path.get_file())):
			continue
		var arrays := body.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var each := bones.size() / points.size()
		for i in points.size():
			for k in each:
				var bone := String(body.skin.get_bind_name(bones[i * each + k]))
				if weights[i * each + k] < 0.5 or not bone in ["upper_arm_L", "forearm_L"]:
					continue
				var first := 0 if bone == "upper_arm_L" else 1
				var along := joints[first + 1] - joints[first]
				var part := (points[i] - joints[first]).dot(along) / along.length_squared()
				if part > -0.1 and part < 1.1:
					found[first + roundi(clampf(part, 0.0, 1.0))].append((points[i] - joints[first] - along * part).length())
	var thick := Vector3.ZERO
	for i in 3:
		found[i].sort()
		thick[i] = found[i][int(found[i].size() * 0.9)] + 0.004 if found[i] else 0.03
	return thick


## Whatever can't be reached from the edge of a slice is inside the mage.
func _fill_slice(full: PackedByteArray, cells: Vector3i, y: int) -> void:
	var seen := PackedByteArray()
	seen.resize(cells.x * cells.z)
	var open: Array[Vector2i] = []
	for x in cells.x:
		open.append_array([Vector2i(x, 0), Vector2i(x, cells.z - 1)])
	for z in cells.z:
		open.append_array([Vector2i(0, z), Vector2i(cells.x - 1, z)])
	while open:
		var at: Vector2i = open.pop_back()
		if at.x < 0 or at.y < 0 or at.x >= cells.x or at.y >= cells.z or seen[at.x + cells.x * at.y]:
			continue
		if full[at.x + cells.x * (y + cells.y * at.y)]:
			continue
		seen[at.x + cells.x * at.y] = 1
		open.append_array([at + Vector2i.LEFT, at + Vector2i.RIGHT, at + Vector2i.UP, at + Vector2i.DOWN])
	for z in cells.z:
		for x in cells.x:
			if not seen[x + cells.x * z]:
				full[x + cells.x * (y + cells.y * z)] = 1


## Squared distance from every cell to the nearest one that is `kind`, one direction at a time.
func _distances(full: PackedByteArray, cells: Vector3i, kind: int) -> PackedFloat32Array:
	var far := PackedFloat32Array()
	far.resize(full.size())
	for i in full.size():
		far[i] = 0.0 if full[i] == kind else FAR
	var strides := [1, cells.x, cells.x * cells.y]
	for axis in 3:
		var count: int = cells[axis]
		var step: int = strides[axis]
		var line := PackedFloat32Array()
		line.resize(count)
		var hull := PackedInt32Array()
		hull.resize(count)
		var from := PackedFloat32Array()
		from.resize(count + 1)
		for start in full.size():
			if (start / step) % count:
				continue
			for i in count:
				line[i] = far[start + i * step]
			var k := 0
			hull[0] = 0
			from[0] = -FAR
			from[1] = FAR
			for q in range(1, count):
				var s := 0.0
				while true:
					var v := hull[k]
					s = ((line[q] + q * q) - (line[v] + v * v)) / (2.0 * (q - v))
					if s > from[k] or k == 0:
						break
					k -= 1
				if s > from[k]:
					k += 1
				hull[k] = q
				from[k] = s if k else -FAR
				from[k + 1] = FAR
			k = 0
			for q in count:
				while from[k + 1] < q:
					k += 1
				far[start + q * step] = (q - hull[k]) * (q - hull[k]) + line[hull[k]]
	return far


## Without the steps between the cells.
func _smoothed(far: PackedFloat32Array, cells: Vector3i) -> PackedFloat32Array:
	for step: int in [1, cells.x, cells.x * cells.y]:
		var old := far.duplicate()
		for i in range(step, far.size() - step):
			far[i] = (old[i - step] + old[i] * 2.0 + old[i + step]) * 0.25
	return far


func _as_bytes(far: PackedFloat32Array) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(far.size())
	for i in far.size():
		bytes[i] = roundi((clampf(far[i] / HairRest.REACH, -1.0, 1.0) + 1.0) * 127.5)
	return bytes.compress(FileAccess.COMPRESSION_ZSTD)
