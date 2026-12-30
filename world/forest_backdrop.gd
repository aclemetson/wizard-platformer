extends Node3D
## Scatters misty trunks, bushes, grass and drifting lights around a small stage.

@export var trunk_count := 46
@export var blade_count := 9000
@export var random_seed := 7
## Radius kept free of trunks.
@export var clearing := 4.8

var _random := RandomNumberGenerator.new()


func _ready() -> void:
	_random.seed = random_seed
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.14
	trunk.bottom_radius = 0.26
	trunk.height = 9.0
	trunk.radial_segments = 10
	_scatter(trunk, Color(0.045, 0.05, 0.045), trunk_count, clearing, clearing + 12.2, func(at: Vector3) -> Transform3D:
		var lean := Basis.from_euler(Vector3(_random.randf_range(-0.06, 0.06), 0, _random.randf_range(-0.08, 0.08)))
		var girth := _random.randf_range(0.7, 1.7)
		return Transform3D(lean.scaled(Vector3(girth, 1, girth)), at + Vector3.UP * 4.0))
	var bush := SphereMesh.new()
	bush.radial_segments = 16
	bush.rings = 8
	_scatter(bush, Color(0.05, 0.08, 0.03), 40, clearing - 0.8, clearing + 6.2, func(at: Vector3) -> Transform3D:
		return Transform3D(Basis.from_scale(Vector3(_random.randf_range(1, 2.4), _random.randf_range(0.5, 1.3), 1.2)), at))
	var blade := PrismMesh.new()
	blade.size = Vector3(0.012, 0.1, 0.002)
	_scatter(blade, Color(0.11, 0.16, 0.05), blade_count, 0.25, clearing + 1.2, func(at: Vector3) -> Transform3D:
		var turn := Basis.from_euler(Vector3(_random.randf_range(-0.4, 0.4), _random.randf_range(0, TAU), 0))
		return Transform3D(turn.scaled(Vector3(1, _random.randf_range(0.5, 1.3), 1)), at + Vector3.UP * 0.04))
	var spark := SphereMesh.new()
	spark.radius = 0.05
	spark.height = 0.1
	spark.radial_segments = 10
	spark.rings = 5
	_scatter(spark, Color(1.0, 0.62, 0.2), 26, clearing - 0.8, clearing + 4.2, func(at: Vector3) -> Transform3D:
		return Transform3D(Basis(), at + Vector3.UP * _random.randf_range(0.5, 3.6)), true)


func _scatter(mesh: PrimitiveMesh, color: Color, count: int, near: float, far: float,
		place: Callable, glowing := false) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	if glowing:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = color * 1.6
	mesh.material = material
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = count
	for i in count:
		var angle := _random.randf_range(0.0, TAU)
		var distance := lerpf(near, far, pow(_random.randf(), 0.7))
		many.set_instance_transform(i, place.call(Vector3(sin(angle), 0, cos(angle)) * distance))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
