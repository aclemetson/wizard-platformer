class_name ClothOnTable
extends SkeletonModifier3D
## Lays wide sleeves down on the table their mage sits at, where they would otherwise hang through it.
## HandLanguage adds it. It comes after the springs, which know nothing about tables.

## How far above the table a sleeve's bones lie: half as thick as the folded cloth.
const DEPTH := 0.05

var hands: HandLanguage

## Pairs of [bone, how long it is].
var _bones: Array = []


static func give_to(skeleton: Skeleton3D, to: HandLanguage) -> void:
	var cloth := ClothOnTable.new()
	cloth.name = "ClothOnTable"
	cloth.hands = to
	for named in to.hanging:
		var bone := skeleton.find_bone(named)
		if bone >= 0:
			var next := skeleton.get_bone_children(bone)
			var length := skeleton.get_bone_rest(next[0]).origin.length() if next else 0.12
			cloth._bones.append([bone, length])
	if cloth._bones.is_empty():
		cloth.free()
	else:
		skeleton.add_child(cloth)


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	for entry: Array in _bones:
		var bone: int = entry[0]
		var length: float = entry[1]
		var pose := skeleton.get_bone_global_pose(bone)
		var down := pose.basis.y.normalized()
		var clear := maxf(hands.floor_under(pose.origin + down * length), hands.floor_under(pose.origin)) + DEPTH
		if clear == -INF or pose.origin.y + down.y * length >= clear:
			continue
		# It slides out to the side it already leans to, and back towards the elbow.
		var aside := Vector3(down.x, 0.0, down.z - 0.25).normalized()
		var climb := clampf((clear - pose.origin.y) / length, -1.0, 0.6)
		var lying := aside * sqrt(1.0 - climb * climb) + Vector3.UP * climb
		pose.basis = Basis(Quaternion(down, lying)) * pose.basis
		skeleton.set_bone_global_pose(bone, pose)
