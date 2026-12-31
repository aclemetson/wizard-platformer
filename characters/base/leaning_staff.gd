@tool
class_name LeaningStaff
extends Node3D
## A mage's staff put down in a scene, taken from their model. It stands on this node and leans the
## way the node's +Z points. A lantern on it still hangs straight down.

@export var model: PackedScene:
	set(value):
		model = value
		if is_inside_tree():
			_build()
@export_range(0.0, 40.0) var lean_degrees := 10.0:
	set(value):
		lean_degrees = value
		if is_inside_tree():
			_build()


func _ready() -> void:
	_build()


func _build() -> void:
	for old in get_children(true):
		if old.has_meta(&"staff_part"):
			old.free()
	if not model:
		return
	var mage := model.instantiate()
	var skeleton: Skeleton3D = mage.find_child("Skeleton3D")
	var stick: Mesh = (mage.find_child("StaffMesh") as MeshInstance3D).mesh
	var grip := skeleton.get_bone_global_rest(skeleton.find_bone("staff")).origin
	var foot := Vector3(grip.x, stick.get_aabb().position.y, grip.z)
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(lean_degrees))
	_put(_part(stick), Transform3D(tilt, tilt * -foot))
	var lantern: MeshInstance3D = mage.find_child("LanternMesh")
	if lantern:
		var hook := skeleton.get_bone_global_rest(skeleton.find_bone("lantern")).origin
		var hang := Transform3D(Basis(), tilt * (hook - foot))
		_put(_part(lantern.mesh), hang * Transform3D(Basis(), -hook))
		var flame: Node3D = mage.get_node("LanternFlame")
		var at := flame.transform
		mage.remove_child(flame)
		flame.owner = null
		_put(flame, hang * Transform3D(Basis(), -hook) * at)
	mage.free()


func _part(mesh: Mesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	return part


func _put(part: Node3D, at: Transform3D) -> void:
	part.set_meta(&"staff_part", true)
	part.transform = at
	add_child(part, false, Node.INTERNAL_MODE_BACK)
