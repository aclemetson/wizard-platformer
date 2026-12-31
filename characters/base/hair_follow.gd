class_name HairFollow
extends Node
## Keeps long hair and beards out of the clothes. The roots go with the head and the ends stay on
## the chest; hair.gdshader does the bending. A mage without a HairRest beside their model has
## hair that simply goes with the head.
##
## A cloak that hangs over the arms gets a material of its own, `mantle_<material>.tres` beside the
## model, which lays it over them.

const HAIR: Array[StringName] = [&"hair", &"hairbase", &"moss"]
const ARMS: Array[StringName] = [&"arm_l1", &"arm_l2", &"arm_l3", &"arm_r1", &"arm_r2", &"arm_r3"]
## Hair this far above where it comes loose never reaches the clothes.
const ABOVE := 0.03
const SOFT := 0.014
const LEAST := 0.003

static var _dressed := {}

## The HairRest beside the model. A copy of a mage keeps it, and finds its own bones again.
@export var file := ""

var rest: HairRest
## Where the chest went, as the head sees it.
var chest := Transform3D()
var head_rest := Transform3D()

## Shoulder, elbow and wrist, left and then right, as the head sees them. How thick is in w.
var arms: Array[Vector4] = []

var _skeleton: Skeleton3D
var _arm_bones: Array[int] = []
var _pivot: Node3D
var _head_bone := -1
var _chest_bone := -1
var _chest_rest_back := Transform3D()
var _mantle: MeshInstance3D
var _meshes: Array[MeshInstance3D] = []


static func give_to(model: Node3D) -> HairFollow:
	var old := model.get_node_or_null("HairFollow")
	if old:
		return old as HairFollow
	var face: MeshInstance3D = model.find_child("FaceMesh")
	var file := face.mesh.resource_path.get_slice("::", 0).get_basename() + "_hair_rest.res"
	if not ResourceLoader.exists(file):
		return null
	var follow := HairFollow.new()
	follow.name = "HairFollow"
	follow.file = file
	model.add_child(follow)
	return follow


func _take(model: Node3D) -> void:
	rest = load(file)
	_skeleton = model.find_child("Skeleton3D")
	_pivot = model.find_child("HeadPivot")
	_head_bone = _skeleton.find_bone("head")
	_chest_bone = _skeleton.find_bone("chest")
	for side: String in ["L", "R"]:
		for bone: String in ["upper_arm_", "forearm_", "hand_"]:
			_arm_bones.append(_skeleton.find_bone(bone + side))
			arms.append(Vector4.ZERO)
	_chest_rest_back = _skeleton.get_bone_global_rest(_chest_bone).affine_inverse()
	head_rest = _skeleton.get_bone_global_rest(_head_bone) * _pivot.transform
	for mesh: MeshInstance3D in _pivot.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(i)
			if not material or not material.resource_path.get_file().get_basename() in HAIR:
				continue
			mesh.set_surface_override_material(i, _dress(material, mesh.name == &"FaceMesh"))
			if not mesh in _meshes:
				_meshes.append(mesh)
				# Hair that moved can leave the box the mesh was made with.
				mesh.extra_cull_margin = 0.2

	_dress_mantle(model.find_child("BodyMesh"), file.get_base_dir())


## Every copy of a mage shares the same few materials.
func _dress(material: ShaderMaterial, beard: bool) -> ShaderMaterial:
	var key := file + material.resource_path + str(beard)
	if not _dressed.has(key):
		var own: ShaderMaterial = material.duplicate()
		own.set_shader_parameter("follows", true)
		own.set_shader_parameter("around", rest.as_texture())
		own.set_shader_parameter("corner", rest.corner)
		own.set_shader_parameter("size", rest.size)
		own.set_shader_parameter("loose", rest.beard_loose if beard else rest.loose)
		own.set_shader_parameter("rests", rest.beard_rests if beard else rest.rests)
		own.set_shader_parameter("top", maxf(rest.loose, rest.beard_loose) + ABOVE)
		own.set_shader_parameter("head_rest", Projection(head_rest))
		own.set_shader_parameter("head_rest_back", Projection(head_rest.affine_inverse()))
		_dressed[key] = own
	return _dressed[key]


## The mantle is part of the body's mesh.
func _dress_mantle(body: MeshInstance3D, folder: String) -> void:
	for i in body.mesh.get_surface_count():
		var material := body.mesh.surface_get_material(i)
		if not material:
			continue
		var file := folder.path_join("mantle_" + material.resource_path.get_file())
		if ResourceLoader.exists(file):
			body.set_surface_override_material(i, load(file))
			_mantle = body


func _ready() -> void:
	_take(get_parent())
	_skeleton.skeleton_updated.connect(_follow)
	_follow()


func _process(_delta: float) -> void:
	# The face turns the head even while the body keeps still.
	_follow()


func _follow() -> void:
	var head := _skeleton.get_bone_global_pose(_head_bone) * _pivot.transform
	chest = head.affine_inverse() * _skeleton.get_bone_global_pose(_chest_bone) * _chest_rest_back * head_rest
	var turn := chest.basis.get_rotation_quaternion()
	var to_head := head.affine_inverse()
	for i in arms.size():
		var joint := _skeleton.get_bone_global_pose(_arm_bones[i]).origin
		if _mantle:
			_mantle.set_instance_shader_parameter(ARMS[i], Vector4(joint.x, joint.y, joint.z, rest.arms[i % 3]))
		joint = to_head * joint
		arms[i] = Vector4(joint.x, joint.y, joint.z, rest.arms[i % 3])
	for mesh in _meshes:
		for i in arms.size():
			mesh.set_instance_shader_parameter(ARMS[i], arms[i])
		mesh.set_instance_shader_parameter("chest_turn", Vector4(turn.x, turn.y, turn.z, turn.w))
		mesh.set_instance_shader_parameter("chest_shift", chest.origin)


func _off_arm(at: Vector3, from: Vector4, to: Vector4) -> Vector3:
	var start := Vector3(from.x, from.y, from.z)
	var along := Vector3(to.x, to.y, to.z) - start
	var part := clampf((at - start).dot(along) / maxf(along.length_squared(), 0.0001), 0.0, 1.0)
	var away := at - start - along * part
	var far := maxf(away.length(), 0.0001)
	var thick := lerpf(from.w, to.w, part)
	return at + away / far * (thick - far) * (1.0 - 0.15 * (1.0 - far / thick)) if far < thick else at


## Where a point of the hair ends up, seen from the head. The same sums as in hair.gdshader.
func bend(point: Vector3, beard := false) -> Vector3:
	var height := (head_rest * point).y
	if height > maxf(rest.loose, rest.beard_loose) + ABOVE:
		return point
	var part := smoothstep(rest.loose, rest.rests, height)
	if beard:
		part = smoothstep(rest.beard_loose, rest.beard_rests, height) if rest.beard_loose else 0.0
	var turn := Quaternion.IDENTITY.slerp(chest.basis.get_rotation_quaternion(), part)
	var at := turn * point + chest.origin * part
	for i: int in [0, 1, 3, 4]:
		at = _off_arm(at, arms[i], arms[i + 1])
	var to_rest := head_rest * chest.affine_inverse()
	var lies := to_rest * at
	if not AABB(rest.corner, rest.size).has_point(lies):
		return at
	var near := rest.clothes(lies)
	if near >= SOFT:
		return at
	var goal := LEAST + (SOFT - LEAST) * exp((near - SOFT) / (SOFT - LEAST))
	for i in 4:
		if near > goal - 0.0005:
			break
		lies += rest.way_out(lies) * (goal - near)
		near = rest.clothes(lies)
	return to_rest.affine_inverse() * lies
