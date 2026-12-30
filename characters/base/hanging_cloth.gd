class_name HangingCloth
extends Node
## Lets cloth and hanging things swing after the move that carries them: cloaks, wide sleeves, a
## lantern. The moves say where a chain of bones wants to hang; this adds the lag and the bounce.

@export var model: Node3D
## Each chain as "first bone>last bone".
@export var chains: PackedStringArray
## Higher follows the move more closely.
@export var stiffness := 5.0
## Higher swings for a shorter time.
@export_range(0.0, 1.0) var drag := 0.3
@export var weight := 0.6

var _springs := SpringBoneSimulator3D.new()


func _ready() -> void:
	var skeleton: Skeleton3D = model.find_child("Skeleton3D")
	# Named, so a copy of the mage doesn't end up with two.
	var old := skeleton.get_node_or_null("Springs")
	if old:
		skeleton.remove_child(old)
		old.queue_free()
	_springs.name = "Springs"
	_springs.setting_count = chains.size()
	for i in chains.size():
		var ends := chains[i].split(">")
		var last := skeleton.find_bone(ends[1])
		_springs.set_root_bone_name(i, ends[0])
		_springs.set_end_bone_name(i, ends[1])
		# The last bone swings too, as if one more hung below it.
		_springs.set_extend_end_bone(i, true)
		_springs.set_end_bone_direction(i, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
		_springs.set_end_bone_length(i, maxf(skeleton.get_bone_rest(last).origin.length(), 0.1))
		_springs.set_stiffness(i, stiffness)
		_springs.set_drag(i, drag)
		_springs.set_gravity(i, weight)
		_springs.set_radius(i, 0.02)
	skeleton.add_child(_springs)


func _notification(what: int) -> void:
	# Coming back in somewhere else must not whip the cloth across the level.
	if what == NOTIFICATION_ENABLED and _springs.is_inside_tree():
		_springs.reset()
