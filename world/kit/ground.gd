@tool
class_name Ground
extends StaticBody3D
## Terrain made from its GroundArea and GroundPath children. Everything they don't cover becomes a
## bank too steep to climb. After moving any of them, press Rebuild in the Inspector (or run
## bake_ground.gd) and save the scene.

@export_tool_button("Rebuild") var _rebuild_button: Callable = rebuild
@export var data: GroundData
@export var material: Material
@export var from := Vector2(-50, -50)
@export var to := Vector2(50, 50)
@export var cell := 1.0
## How high the banks rise above the ground beside them, and over what distance.
@export var bank_height := 8.0
@export var bank_width := 3.0
@export var bank_color := Color(0.06, 0.11, 0.03)
@export var random_seed := 3


func _ready() -> void:
	_show()


func rebuild() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = random_seed
	noise.frequency = 0.07
	var areas: Array[Node] = []
	var ledges: Array[GroundArea] = []
	var holes: Array[GroundArea] = []
	for child in get_children(): # Ledges come after the rest, since they depend on it.
		if child is GroundPath:
			areas.append(child)
		elif child is GroundArea:
			if child.kind == GroundArea.Kind.HOLE:
				holes.append(child)
			else:
				if child.kind == GroundArea.Kind.LEDGE:
					ledges.append(child)
				else:
					areas.append(child)

	areas.append_array(ledges)

	var fresh := GroundData.new()
	fresh.origin = from
	fresh.cell = cell
	fresh.columns = int((to.x - from.x) / cell) + 1
	fresh.rows = int((to.y - from.y) / cell) + 1
	var count := fresh.columns * fresh.rows
	var heights := PackedFloat32Array()
	heights.resize(count)
	var distances := heights.duplicate()
	var grass := heights.duplicate()
	var colors := PackedColorArray()
	colors.resize(count)
	for row in fresh.rows:
		for column in fresh.columns:
			var x := from.x + column * cell
			var z := from.y + row * cell
			var i := row * fresh.columns + column
			var nearest := INF
			var lowland := INF
			var total := 0.0001
			var floor_height := 0.0
			var color := Color(0, 0, 0)
			var lawn := 0.0
			var bump := 0.0
			var rough := noise.get_noise_2d(x * 2.6, z * 2.6)
			for area in areas:
				var distance: float = area.distance_at(x, z)
				if distance > 14.0 and lowland < 14.0:
					continue
				var weight := exp(-clampf(distance, -12.0, 40.0) / 2.2)
				if area is GroundArea and area.kind == GroundArea.Kind.LEDGE:
					# Must not lift the ground at its foot, or there would be a way up its side.
					weight *= smoothstep(0.0, 2.0, lowland)
				else:
					lowland = minf(lowland, distance)
				total += weight
				floor_height += weight * area.height_at(x, z)
				color += area.color * weight
				lawn += area.grass * weight
				bump += area.bumps * weight
				if not (area is GroundArea and (area.square or area.kind == GroundArea.Kind.LEDGE)):
					distance += rough * 0.7
				nearest = minf(nearest, distance)
			var bank := smoothstep(0.0, bank_width, nearest)
			heights[i] = floor_height / total + bump / total * rough * 1.6 * (1.0 - bank) + bank * (
				bank_height + 2.4 * noise.get_noise_2d(x, z) + minf(maxf(nearest - bank_width, 0.0) * 0.16, 2.5))
			distances[i] = nearest
			color = (color / total).lerp(bank_color, bank)
			grass[i] = lawn / total * (1.0 - bank)
			for ledge in ledges:
				if ledge.distance_at(x, z) <= 0.001:
					heights[i] = ledge.position.y
					color = ledge.color
					grass[i] = ledge.grass
			for hole in holes:
				if hole.distance_at(x, z) < -0.001:
					heights[i] = hole.position.y + rough
					distances[i] = 99.0
					grass[i] = 0.0
					color = hole.color
			color *= 1.0 + 0.35 * noise.get_noise_2d(x * 4.0 + 90.0, z * 4.0)
			color.a = 1.0
			colors[i] = color
	fresh.heights = heights
	fresh.distances = distances
	fresh.grass = grass
	fresh.mesh = _build_mesh(fresh, colors)
	if data and data.resource_path:
		fresh.take_over_path(data.resource_path)
		ResourceSaver.save(fresh, fresh.resource_path, ResourceSaver.FLAG_COMPRESS)
	data = fresh
	_show()


func _build_mesh(fresh: GroundData, colors: PackedColorArray) -> ArrayMesh:
	var across := fresh.columns
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for row in fresh.rows:
		for column in across:
			var i := row * across + column
			points.append(Vector3(from.x + column * cell, fresh.heights[i], from.y + row * cell))
			var left := fresh.heights[i - 1 if column > 0 else i]
			var right := fresh.heights[i + 1 if column < across - 1 else i]
			var back := fresh.heights[i - across if row > 0 else i]
			var front := fresh.heights[i + across if row < fresh.rows - 1 else i]
			normals.append(Vector3(left - right, 2.0 * cell, back - front).normalized())
			if row > 0 and column > 0:
				indices.append_array([i - across - 1, i - across, i, i - across - 1, i, i - 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _show() -> void:
	if not data or not data.mesh:
		return
	for old: String in ["BuiltMesh", "BuiltShape", "BuiltOccluder"]:
		if has_node(old):
			var node := get_node(old)
			remove_child(node)
			node.queue_free()
	var view := MeshInstance3D.new()
	view.name = "BuiltMesh"
	view.mesh = data.mesh
	view.material_override = material
	add_child(view)
	var shape := CollisionShape3D.new()
	shape.name = "BuiltShape"
	shape.shape = data.mesh.create_trimesh_shape()
	add_child(shape)
	var occluder := OccluderInstance3D.new()
	occluder.name = "BuiltOccluder"
	occluder.occluder = _build_occluder()
	add_child(occluder)


## A coarse copy, a little lower than the real thing. What is behind a bank isn't drawn.
func _build_occluder() -> ArrayOccluder3D:
	const STEP := 3
	var points := PackedVector3Array()
	var indices := PackedInt32Array()
	var across := (data.columns - 1) / STEP + 1
	for row in range(0, data.rows, STEP):
		for column in range(0, data.columns, STEP):
			var lowest := INF
			for near_row in range(maxi(row - STEP, 0), mini(row + STEP + 1, data.rows)):
				for near_column in range(maxi(column - STEP, 0), mini(column + STEP + 1, data.columns)):
					lowest = minf(lowest, data.heights[near_row * data.columns + near_column])
			var i := points.size()
			points.append(Vector3(data.origin.x + column * data.cell, lowest, data.origin.y + row * data.cell))
			if row > 0 and column > 0:
				indices.append_array([i - across - 1, i - across, i, i - across - 1, i, i - 1])
	var occluder := ArrayOccluder3D.new()
	occluder.set_arrays(points, indices)
	return occluder
