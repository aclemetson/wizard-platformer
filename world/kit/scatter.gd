@tool
class_name Scatter
extends Node3D
## Strews one kit piece over a Ground: grass on the lawns, ferns along the edges, trees on the
## banks. It is only for looks, nothing here can be bumped into.

@export var ground: Ground
@export var piece: PackedScene:
	set(value):
		piece = value
		_restart()
## How many per square metre.
@export var density := 0.1:
	set(value):
		density = value
		_restart()
## Where it grows, by distance to the walkable ground's edge. Negative is on it.
@export var nearest := -2.0
@export var farthest := 1.0
## Only where there is grass, and thinner where there is less.
@export var follows_grass := false
@export var min_scale := 0.8
@export var max_scale := 1.3
@export var sink := 0.0
## Metres from the camera where it stops being drawn. 0 is never.
@export var visible_to := 0.0
@export var shadows := false
@export var random_seed := 1
## Areas (x, z, radius) to leave empty.
@export var keep_clear: Array[Vector3] = []

const CHUNK := 22.0


func _ready() -> void:
	add_to_group("scatter")
	_grow()


func _restart() -> void:
	if is_node_ready() and Engine.is_editor_hint():
		_grow()


func _grow() -> void:
	for child in get_children():
		child.queue_free()
	if not ground or not ground.data or not piece:
		return
	var chunks := _place(ground.data)
	var source: Node3D = piece.instantiate()
	for mesh: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
		for spot: Vector2i in chunks:
			var places: Array = chunks[spot]
			var height: float = places[0].origin.y
			places = _mixed(places) # So leaving out the last ones thins them evenly.
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = mesh.mesh
			many.instance_count = places.size()
			var middle := Vector3((spot.x + 0.5) * CHUNK, height, (spot.y + 0.5) * CHUNK)
			for i in places.size():
				many.set_instance_transform(i, Transform3D(places[i].basis, places[i].origin - middle) * mesh.transform)
			var node := MultiMeshInstance3D.new()
			node.multimesh = many
			node.position = middle
			node.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			node.visibility_range_end = visible_to + CHUNK * 0.5 if visible_to > 0.0 else 0.0
			add_child(node)
	source.free()
	thin_out()


## Draws fewer small plants, and not as far, on lower graphics settings. Trees always stay.
func thin_out() -> void:
	if visible_to <= 0.0 or Engine.is_editor_hint():
		return
	var chosen := Settings.quality()
	for node: MultiMeshInstance3D in find_children("*", "MultiMeshInstance3D", false, false):
		node.visibility_range_end = visible_to * chosen.plants_reach + CHUNK * 0.5
		node.multimesh.visible_instance_count = ceili(node.multimesh.instance_count * chosen.plants)


func _mixed(places: Array) -> Array:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var order := places.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var other := random.randi_range(0, i)
		var held: Transform3D = order[i]
		order[i] = order[other]
		order[other] = held
	return order


func _place(data: GroundData) -> Dictionary[Vector2i, Array]:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var chunks: Dictionary[Vector2i, Array] = {}
	var wanted := density * data.cell * data.cell
	for i in data.distances.size():
		var distance := data.distances[i]
		if distance < nearest or distance > farthest:
			continue
		var here := wanted * (data.grass[i] if follows_grass else 1.0)
		var number := int(here) + int(random.randf() < fmod(here, 1.0))
		for n in number:
			var x := data.origin.x + (i % data.columns + random.randf() - 0.5) * data.cell
			var z := data.origin.y + (i / data.columns + random.randf() - 0.5) * data.cell
			if keep_clear.any(func(spot: Vector3) -> bool:
					return Vector2(x - spot.x, z - spot.y).length_squared() < spot.z * spot.z):
				continue
			var grown := random.randf_range(min_scale, max_scale)
			var turn := Basis.from_euler(Vector3(random.randf_range(-0.06, 0.06), random.randf_range(0.0, TAU), 0.0))
			var at := Vector3(x, data.height_at(x, z) - sink, z)
			var chunk := Vector2i(floori(x / CHUNK), floori(z / CHUNK))
			chunks.get_or_add(chunk, []).append(Transform3D(turn.scaled(Vector3.ONE * grown), at))
	return chunks
