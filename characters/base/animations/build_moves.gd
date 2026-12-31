extends SceneTree
## Writes mage_moves.res, the moves every rigged mage starts from. Edit the poses below, then run:
## godot --headless --path . --script res://characters/base/animations/build_moves.gd
##
## A pose gives turns in degrees around the model's own axes: the model faces +Z, its left is +X.
## Positive X leans forward (or swings an arm or leg back), Y turns left, Z leans right.
## A bone name ending in "!" is turned relative to the world instead of to its parent.
## "feet" is how high the lowest foot is, so the hips always sit at the right height.
## "hip_height" sets the hips instead, for a mage who isn't on their feet: 1 is standing.
## "seat" sets them in metres above the ground, for sitting.
##
## A mage with a different build extends this script, points it at their own model and overrides
## the poses that should differ. See characters/thicket/build_thicket_moves.gd.

var model_path := "res://characters/ember/model/ember.glb"
var output_path := "res://characters/base/animations/mage_moves.res"
## Where the left sole touches the ground: sideways, heel and toe.
var sole := Vector3(0.095, -0.07, 0.17)
## How high the hips are when sitting on a stool.
var seat := 0.62
## Bones the moves leave alone, because a script moves them.
var free_bones: Array[String] = []

var _skeleton: Skeleton3D


func _initialize() -> void:
	var model: Node = load(model_path).instantiate()
	_skeleton = model.find_child("Skeleton3D")
	var library := AnimationLibrary.new()
	_add_moves(library)
	var resting := _idle_palm if library.has_animation(&"idle_palm") else _idle
	library.add_animation(&"sit", _make(library.get_animation(&"idle").length, true, 16, _sit.bind(resting)))
	for move in library.get_animation_list():
		for bone in free_bones:
			var animation := library.get_animation(move)
			animation.remove_track(animation.find_track("Skeleton3D:" + bone, Animation.TYPE_ROTATION_3D))
	print("save: ", ResourceSaver.save(library, output_path, ResourceSaver.FLAG_COMPRESS))
	model.free()
	quit()


func _add_moves(library: AnimationLibrary) -> void:
	library.add_animation(&"idle", _make(2.8, true, 14, _idle))
	library.add_animation(&"idle_palm", _make(2.8, true, 14, _idle_palm))
	library.add_animation(&"run", _make(0.52, true, 20, _run))
	library.add_animation(&"rise", _make(0.5, true, 6, _rise))
	library.add_animation(&"fall", _make(0.4, true, 8, _fall))
	library.add_animation(&"dash", _make(0.3, true, 6, _dash))
	library.add_animation(&"dodge", _make(0.42, false, 22, _dodge))
	library.add_animation(&"backstep", _make(0.42, false, 12, _backstep))
	library.add_animation(&"land", _from_keys(0.28, {0.0: _crouch(1.0), 0.07: _crouch(0.85), 0.28: _stand()}))
	library.add_animation(&"swing_1", _swing(0.08, 0.3, _right_side(), _across(0.0), _left_side()))
	library.add_animation(&"swing_2", _swing(0.08, 0.3, _left_side(), _across(1.0), _far_right()))
	library.add_animation(&"swing_3", _swing(0.16, 0.5, _overhead(), _slam(0.0), _slam(1.0)))
	library.add_animation(&"cast", _from_keys(0.4, {0.0: _gather(), 0.05: _throw(), 0.2: _throw(), 0.4: _stand()}))
	library.add_animation(&"hurt", _from_keys(0.35, {0.0: _recoil(), 0.12: _recoil(), 0.35: _stand()}))


# ---- poses


func _stand() -> Dictionary:
	return {
		"feet": 0.0, "hips": Vector3(0, -6, 0), "chest": Vector3(2, 4, 0), "head!": Vector3.ZERO,
		"upper_arm_L": Vector3(6, 0, -17), "forearm_L": Vector3(58, -10, 55), "hand_L": Vector3(8, 0, 0),
		"upper_arm_R": Vector3(2, 0, 3), "hand_R!": Vector3(4, 0, 3),
		"thigh_L": Vector3(-6, 6, 4), "shin_L": Vector3(8, 0, 0), "foot_L!": Vector3(0, 14, 0),
		"thigh_R": Vector3(3, 0, -4), "shin_R": Vector3(4, 0, 0), "foot_R!": Vector3(0, -14, 0),
	}


func _idle(t: float) -> Dictionary:
	var breath := sin(t * TAU)
	var sway := sin(t * TAU + 1.2)
	return _add(_stand(), {
		"spine": Vector3(0.8 * breath, 0, 0.8 * sway), "chest": Vector3(-1.8 * breath, 0, 0.5 * sway),
		"upper_arm_L": Vector3(1.5 * sway, 0, 1.6 * breath), "forearm_L": Vector3(-3 * breath, 0, 0),
		"upper_arm_R": Vector3(0, 0, -1.0 * breath),
		"scarf_1": Vector3(-1.5 * breath, 0, 2 * sway), "scarf_2": Vector3(-2 * breath, 0, 3 * sway),
	})


## Standing with the left palm held out, for a mage with something burning in it.
func _idle_palm(t: float) -> Dictionary:
	var breath := sin(t * TAU)
	var pose := _idle(t)
	pose["upper_arm_L"] = Vector3(-2, 0, 1.4 * breath)
	pose["forearm_L"] = Vector3(-2 - 1.5 * breath, 0, 0)
	pose["hand_L!"] = Vector3.ZERO
	pose.erase("hand_L")
	return pose


## The standing pose from the waist up, sitting on a stool.
func _sit(t: float, resting: Callable) -> Dictionary:
	var pose: Dictionary = resting.call(t)
	for bone: String in ["feet", "thigh_L", "thigh_R", "shin_L", "shin_R", "foot_L", "foot_R"]:
		pose.erase(bone)
	pose["seat"] = seat
	pose["hips"] = Vector3(-2, 0, 0)
	for side: String in ["L", "R"]:
		var out := 1.0 if side == "L" else -1.0
		pose["thigh_%s!" % side] = Vector3(-80, 10 * out, 0)
		pose["shin_%s!" % side] = Vector3(4, 0, 0)
		pose["foot_%s!" % side] = Vector3(6, 10 * out, 0)
	return pose


func _run(t: float) -> Dictionary:
	var a := t * TAU
	var step := sin(a)
	var bounce := cos(2.0 * a - 1.9)
	var pose := {
		"feet": 0.10 * maxf(-cos(2.0 * a), 0.0),
		"hips": Vector3(8, -9 * step, 3 * cos(a)), "spine": Vector3(7, 4 * step, 0),
		"chest": Vector3(5 + 2 * bounce, 15 * step, 0), "head!": Vector3(4 - 2 * bounce, 0, 1.5 * cos(a)),
		"upper_arm_L": Vector3(8 + 46 * step, 0, -12), "forearm_L": Vector3(6 + 16 * step, -24, 60),
		"upper_arm_R": Vector3(20 - 22 * step, 0, 14), "forearm_R": Vector3(38 - 6 * step, 0, 0),
		"hand_R!": Vector3(66 - 5 * step, -4 + 5 * step, 0),
		"scarf_1": Vector3(-20 + 9 * sin(2.0 * a), 0, 8 * step), "scarf_2": Vector3(-8 + 15 * sin(2.0 * a - 1.4), 0, 12 * step),
	}
	for side: String in ["L", "R"]:
		var b := a if side == "L" else a + PI
		var swing := exp(-pow(_wrapped(b + 0.35) / 1.05, 2.0))
		var push := exp(-pow(_wrapped(b + 1.75) / 0.6, 2.0))
		pose["thigh_" + side] = Vector3(-18 - 38 * sin(b), 0, 0)
		pose["shin_" + side] = Vector3(20 + 88 * swing, 0, 0)
		pose["foot_" + side] = Vector3(-6 + 34 * push - 14 * maxf(sin(b), 0.0) + 12 * swing, 0, 0)
	return pose


func _rise(t: float) -> Dictionary:
	var flap := sin(t * TAU)
	return {
		"hips": Vector3(4, 0, 0), "spine": Vector3(-2, 0, 0), "chest": Vector3(-7, 6, 0), "head!": Vector3(-8, 0, 0),
		"upper_arm_L": Vector3(-46, 0, 24), "forearm_L": Vector3(14, 0, 60),
		"upper_arm_R": Vector3(-34, 0, -20), "forearm_R": Vector3(4, 0, 0), "hand_R!": Vector3(18, 0, 16),
		"thigh_L": Vector3(-66, 0, 3), "shin_L": Vector3(82, 0, 0), "foot_L": Vector3(18, 0, 0),
		"thigh_R": Vector3(12, 0, -3), "shin_R": Vector3(22, 0, 0), "foot_R": Vector3(38, 0, 0),
		"scarf_1": Vector3(-4 + 3 * flap, 0, 0), "scarf_2": Vector3(2 + 5 * flap, 0, 0),
	}


func _fall(t: float) -> Dictionary:
	var flap := sin(t * TAU)
	return {
		"hips": Vector3(8, 0, 0), "spine": Vector3(5, 0, 0), "chest": Vector3(3, 0, 0), "head!": Vector3(12, 0, 0),
		"upper_arm_L": Vector3(-10, 0, 62 + 4 * flap), "forearm_L": Vector3(-14, 30, 60),
		"upper_arm_R": Vector3(-10, 0, -56 - 4 * flap), "forearm_R": Vector3(-6, -20, 0), "hand_R!": Vector3(10, 0, 30 + 3 * flap),
		"thigh_L": Vector3(-34, 0, 7), "shin_L": Vector3(46, 0, 0), "foot_L": Vector3(8, 0, 0),
		"thigh_R": Vector3(-12, 0, -7), "shin_R": Vector3(40, 0, 0), "foot_R": Vector3(16, 0, 0),
		"scarf_1": Vector3(-42 + 8 * flap, 0, 10 * flap), "scarf_2": Vector3(-34 + 18 * flap, 0, 14 * flap),
	}


func _dash(t: float) -> Dictionary:
	var flap := sin(t * TAU)
	return {
		"hips": Vector3(26, 0, 0), "spine": Vector3(16, 0, 0), "chest": Vector3(10, 0, 0), "head!": Vector3(12, 0, 0),
		"upper_arm_L": Vector3(52, 0, 22), "forearm_L": Vector3(46, 0, 60),
		"upper_arm_R": Vector3(40, 0, -14), "forearm_R": Vector3(44, 0, 0), "hand_R!": Vector3(96, 0, 0),
		"thigh_L": Vector3(-78, 0, 0), "shin_L": Vector3(68, 0, 0), "foot_L": Vector3(14, 0, 0),
		"thigh_R": Vector3(18, 0, 0), "shin_R": Vector3(26, 0, 0), "foot_R": Vector3(44, 0, 0),
		"scarf_1": Vector3(-24 + 8 * flap, 0, 0), "scarf_2": Vector3(-10 + 16 * flap, 0, 0),
	}


## A shoulder roll, tucked tight.
func _dodge(t: float) -> Dictionary:
	return _roll(t, 0.4)


## Head over heels once. Low is how high the hips are in the middle of it.
func _roll(t: float, low: float) -> Dictionary:
	var tuck := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.6, 0.92, t))
	# The hips stay down until the feet are back under them.
	var down := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.74, 1.0, t))
	return {
		"hip_height": lerpf(0.92, low, down),
		"hips": Vector3(360.0 * smoothstep(-0.1, 0.86, t), 0, -14 * tuck),
		"spine": Vector3(8 + 34 * tuck, 0, 0), "chest": Vector3(4 + 30 * tuck, 0, 0), "head": Vector3(38 * tuck, 0, 0),
		"upper_arm_L": Vector3(-62 * tuck, 0, 8), "forearm_L": Vector3(-46 * tuck, 0, 0),
		"upper_arm_R": Vector3(-58 * tuck, 0, -10), "forearm_R": Vector3(-30 * tuck, 0, 0), "hand_R!": Vector3(90, -90, 0),
		"thigh_L": Vector3(-20 - 60 * down - 38 * tuck, 0, 4), "shin_L": Vector3(24 + 80 * down + 20 * tuck, 0, 0),
		"thigh_R": Vector3(8 - 70 * down - 42 * tuck, 0, -4), "shin_R": Vector3(20 + 72 * down + 20 * tuck, 0, 0),
	}


## A quick hop back, eyes still front.
func _backstep(t: float) -> Dictionary:
	var up := sin(PI * minf(t * 1.15, 1.0))
	return _add(_stand(), {
		"feet": 0.3 * up, "hips": Vector3(12, 0, 0) * up, "spine": Vector3(8, 0, 0) * up, "chest": Vector3(4, 0, 0) * up,
		"upper_arm_L": Vector3(-34, 0, 30) * up, "upper_arm_R": Vector3(-26, 0, -26) * up, "hand_R!": Vector3(14, 0, 14) * up,
		"thigh_L": Vector3(-46, 0, 4) * up, "shin_L": Vector3(34, 0, 0) * up,
		"thigh_R": Vector3(-8, 0, -4) * up, "shin_R": Vector3(46, 0, 0) * up,
	})


func _crouch(depth: float) -> Dictionary:
	return _add(_stand(), {
		"hips": Vector3(16, 0, 0) * depth, "spine": Vector3(14, 0, 0) * depth, "head!": Vector3(10, 0, 0) * depth,
		"thigh_L": Vector3(-58, 0, 10) * depth, "shin_L": Vector3(78, 0, 0) * depth,
		"thigh_R": Vector3(-50, 0, -10) * depth, "shin_R": Vector3(72, 0, 0) * depth,
		"upper_arm_L": Vector3(16, 0, 46) * depth, "upper_arm_R": Vector3(-24, 0, -20) * depth,
	})


## A swing eases into its windup, snaps through the hit, then holds long enough for the next one.
func _swing(hit: float, hold: float, from: Dictionary, through: Dictionary, to: Dictionary) -> Animation:
	return _from_keys(hold + 0.28, {0.0: from, hit * 0.5: from, hit: through, hit + 0.045: to,
		hold: to, hold + 0.28: _stand()})


# The combo: across to the left, back to the right, then down from overhead.
# In "hand_R!", X 90 levels the staff and Y then turns it: 90 points left, -90 right.


func _right_side() -> Dictionary:
	return _add(_lunge(0.3), {
		"hips": Vector3(0, -14, 0), "spine": Vector3(0, -16, 0), "chest": Vector3(-2, -26, 0),
		"upper_arm_R": Vector3(-30, -10, -44), "forearm_R": Vector3(20, 0, 0), "hand_R!": Vector3(66, -115, 0),
		"upper_arm_L": Vector3(-30, 0, 10), "forearm_L": Vector3(-20, 0, 0),
	})


func _across(back: float) -> Dictionary:
	return _add(_lunge(0.8), {
		"hips": Vector3(4, 4, 0), "spine": Vector3(8, 4, 0), "chest": Vector3(4, 6, 0),
		"upper_arm_R": Vector3(-58, 4, 0), "forearm_R": Vector3(42, 0, 0), "hand_R!": Vector3(86, 6 - 12 * back, 0),
		"upper_arm_L": Vector3(20, 0, 24), "forearm_L": Vector3(-10, 0, 0),
	})


func _left_side() -> Dictionary:
	return _add(_lunge(1.0), {
		"hips": Vector3(4, 20, 0), "spine": Vector3(8, 18, 0), "chest": Vector3(4, 26, 0),
		"upper_arm_R": Vector3(-56, 26, 0), "forearm_R": Vector3(30, 20, 0), "hand_R!": Vector3(84, 98, 0),
		"upper_arm_L": Vector3(38, 0, 26), "forearm_L": Vector3(-10, 0, 0),
	})


func _far_right() -> Dictionary:
	return _add(_lunge(0.9), {
		"hips": Vector3(2, -20, 0), "spine": Vector3(4, -18, 0), "chest": Vector3(2, -28, 0),
		"upper_arm_R": Vector3(-44, -14, -40), "forearm_R": Vector3(36, 0, 0), "hand_R!": Vector3(80, -104, 0),
		"upper_arm_L": Vector3(-26, 0, 20), "forearm_L": Vector3(-24, 0, 0),
	})


func _overhead() -> Dictionary:
	return _add(_lunge(0.2), {
		"hips": Vector3(-6, 0, 0), "spine": Vector3(-10, -6, 0), "chest": Vector3(-14, -10, 0), "head!": Vector3(-6, 0, 0),
		"upper_arm_R": Vector3(-150, 0, 10), "forearm_R": Vector3(30, 0, 0), "hand_R!": Vector3(-48, 0, 0),
		"upper_arm_L": Vector3(-44, 0, 34), "forearm_L": Vector3(-4, 0, 0),
	})


func _slam(done: float) -> Dictionary:
	return _add(_lunge(1.0 + 0.5 * done), {
		"hips": Vector3(8 + 6 * done, 6, 0), "spine": Vector3(14 + 10 * done, 4, 0), "chest": Vector3(8 + 8 * done, 8, 0),
		"head!": Vector3(6, 0, 0),
		"upper_arm_R": Vector3(-84 + 26 * done, 0, 0), "forearm_R": Vector3(44, 0, 0), "hand_R!": Vector3(66 + 46 * done, 0, 0),
		"upper_arm_L": Vector3(30 + 24 * done, 0, 30), "forearm_L": Vector3(-6, 0, 0),
	})


## The staff levelled at the enemy, drawn back beside the hip...
func _draw_back() -> Dictionary:
	return _add(_lunge(0.2), {
		"hips": Vector3(0, -22, 0), "spine": Vector3(2, -14, 0), "chest": Vector3(0, -18, 0),
		"upper_arm_R": Vector3(44, 0, -14), "forearm_R": Vector3(-34, 0, 0), "hand_R!": Vector3(88, 4, 0),
		"upper_arm_L": Vector3(-30, 0, 14), "forearm_L": Vector3(-12, 0, 0),
	})


## ...and driven straight at them.
func _thrust(reach: float) -> Dictionary:
	return _add(_lunge(0.5 + 0.8 * reach), {
		"hips": Vector3(8, 22, 0) * reach, "spine": Vector3(10, 14, 0) * reach, "chest": Vector3(6, 20, 0) * reach,
		"upper_arm_R": Vector3(-82 * reach, 6, 0), "forearm_R": Vector3(24 - 16 * reach, 0, 0), "hand_R!": Vector3(88, 0, 0),
		"upper_arm_L": Vector3(34, 0, 26) * reach, "forearm_L": Vector3(-6, 0, 0),
	})


## Up on the toes with the staff held out level, while the whole body whirls round.
func _twirl(low: float) -> Dictionary:
	return _add(_stand(), {
		"feet": 0.05 * (1.0 - low), "hips": Vector3(4 + 10 * low, 0, 0), "spine": Vector3(4, 0, -4), "chest": Vector3(0, -12, -4),
		"upper_arm_R": Vector3(-30, 0, -62), "forearm_R": Vector3(16, 0, 0), "hand_R!": Vector3(88, -84, 0),
		"upper_arm_L": Vector3(-10, 0, 38), "forearm_L": Vector3(-6, 0, 0),
		"thigh_L": Vector3(-34 - 10 * low, 0, 6), "shin_L": Vector3(56, 0, 0), "thigh_R": Vector3(-16 * low, 0, 0), "shin_R": Vector3(26 * low, 0, 0),
	})


## Left foot forward, weight dropped onto it.
func _lunge(depth: float) -> Dictionary:
	return _add(_stand(), {
		"thigh_L": Vector3(-38, 0, 2) * depth, "shin_L": Vector3(34, 0, 0) * depth,
		"thigh_R": Vector3(20, 0, -4) * depth, "shin_R": Vector3(10, 0, 0) * depth, "foot_R!": Vector3(18, 0, 0) * depth,
	})


func _gather() -> Dictionary:
	return _add(_stand(), {
		"spine": Vector3(-2, 10, 0), "chest": Vector3(-4, 18, 0),
		"upper_arm_L": Vector3(26, 0, 14), "forearm_L": Vector3(-84, 0, -20),
	})


func _throw() -> Dictionary:
	return _add(_stand(), {
		"spine": Vector3(6, -10, 0), "chest": Vector3(4, -22, 0), "head!": Vector3(4, 0, 0),
		"upper_arm_L": Vector3(-74, 0, 16), "forearm_L": Vector3(-22, 0, 30), "hand_L!": Vector3(-72, 0, 178),
		"upper_arm_R": Vector3(16, 0, -8), "hand_R!": Vector3(-8, 0, 8),
	})


func _recoil() -> Dictionary:
	return _add(_stand(), {
		"hips": Vector3(-10, 0, 0), "spine": Vector3(-14, 6, 0), "chest": Vector3(-14, 8, 0), "head!": Vector3(12, 0, -8),
		"upper_arm_L": Vector3(-34, 0, 48), "forearm_L": Vector3(-40, 0, 0),
		"upper_arm_R": Vector3(-20, 0, -36), "hand_R!": Vector3(-16, 0, 20),
		"thigh_L": Vector3(-26, 0, 0), "shin_L": Vector3(30, 0, 0), "thigh_R": Vector3(10, 0, 0),
	})


# ---- turning poses into animations


func _add(base: Dictionary, extra: Dictionary) -> Dictionary:
	var result := base.duplicate()
	for bone: Variant in extra:
		result[bone] = result.get(bone, extra[bone] * 0.0) + extra[bone]
	return result


func _wrapped(angle: float) -> float:
	return wrapf(angle, -PI, PI)


func _make(length: float, loops: bool, samples: int, pose: Callable) -> Animation:
	var animation := _empty(length)
	if loops:
		animation.loop_mode = Animation.LOOP_LINEAR
	# A loop leaves out its last key, which is the first one again.
	for i in samples:
		var t := float(i) / (samples if loops else samples - 1)
		_key(animation, t * length, pose.call(t))
	return animation


func _from_keys(length: float, keys: Dictionary) -> Animation:
	var animation := _empty(length)
	for time: float in keys:
		_key(animation, time, keys[time])
	return animation


func _empty(length: float) -> Animation:
	var animation := Animation.new()
	animation.length = length
	for bone in _skeleton.get_bone_count():
		var track := animation.add_track(Animation.TYPE_ROTATION_3D)
		animation.track_set_path(track, "Skeleton3D:" + _skeleton.get_bone_name(bone))
	var hips := animation.add_track(Animation.TYPE_POSITION_3D)
	animation.track_set_path(hips, "Skeleton3D:hips")
	for track in animation.get_track_count():
		animation.track_set_interpolation_loop_wrap(track, true)
	return animation


func _key(animation: Animation, time: float, pose: Dictionary) -> void:
	var turned: Array[Basis] = []
	var placed: Array[Transform3D] = []
	for bone in _skeleton.get_bone_count():
		var name := _skeleton.get_bone_name(bone)
		var parent := _skeleton.get_bone_parent(bone)
		var before := turned[parent] if parent >= 0 else Basis()
		var turn := _turn(pose.get(name, Vector3.ZERO))
		if pose.has(name + "!"):
			turn = before.inverse() * _turn(pose[name + "!"])
		turned.append(before * turn)
		var rest := _skeleton.get_bone_rest(bone)
		var frame := _skeleton.get_bone_global_rest(bone).basis.orthonormalized()
		var local := Transform3D(rest.basis.orthonormalized() * frame.inverse() * turn * frame, rest.origin)
		placed.append(placed[parent] * local if parent >= 0 else local)
		animation.rotation_track_insert_key(bone, time, local.basis.get_rotation_quaternion())
	var hips := _skeleton.find_bone("hips")
	var at := _skeleton.get_bone_rest(hips).origin
	if pose.has("feet"):
		at.y += pose.feet - _lowest_foot(placed)
	elif pose.has("seat"):
		at.y = pose.seat
	elif pose.has("hip_height"):
		at.y *= pose.hip_height
	animation.position_track_insert_key(_skeleton.get_bone_count(), time, at)


func _lowest_foot(placed: Array[Transform3D]) -> float:
	var lowest := INF
	for side: String in ["L", "R"]:
		var foot := _skeleton.find_bone("foot_" + side)
		var x := sole.x if side == "L" else -sole.x
		for z: float in [sole.y, sole.z]:
			var point := _skeleton.get_bone_global_rest(foot).affine_inverse() * Vector3(x, 0.0, z)
			lowest = minf(lowest, (placed[foot] * point).y)
	return lowest


func _turn(degrees: Vector3) -> Basis:
	return Basis.from_euler(degrees * PI / 180.0)
