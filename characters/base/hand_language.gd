class_name HandLanguage
extends SkeletonModifier3D
## Hands that talk. For a mage without their staff (see EmptyHanded): each hand is told where to be,
## which way the fingers and the palm face and what shape the fingers make, and the arm follows. That
## way one gesture fits every build, and hands rest on a table instead of in it.
##
## A gesture is picked to suit the mood while the mage talks, or asked for by name with gesture().

## Finger shapes. For each finger, how far its three joints curl, in degrees. The thumb is
## [across the palm, bend, bend of the tip].
const SHAPES := {
	&"relaxed": {index = [14, 18, 10], middle = [20, 22, 12], ring = [26, 25, 14], little = [28, 26, 14], spread = 0.0, thumb = [8, 6, 8]},
	&"flat": {index = [4, 4, 2], middle = [5, 5, 3], ring = [6, 6, 4], little = [8, 8, 5], spread = 0.0, thumb = [0, 4, 4]},
	&"open": {index = [-6, 4, 2], middle = [2, 7, 4], ring = [6, 10, 6], little = [4, 12, 8], spread = 6.0, thumb = [-10, -4, -4]},
	&"splayed": {index = [-10, -4, -4], middle = [-8, -4, -4], ring = [-8, -4, -4], little = [-10, -4, -4], spread = 11.0, thumb = [-18, -8, -10]},
	&"point": {index = [0, 2, 2], middle = [62, 74, 40], ring = [68, 78, 42], little = [68, 76, 42], spread = -2.0, thumb = [34, 26, 28]},
	&"fist": {index = [66, 78, 42], middle = [70, 80, 44], ring = [72, 80, 44], little = [72, 78, 44], spread = -3.0, thumb = [38, 30, 30]},
	&"loose_fist": {index = [44, 58, 30], middle = [50, 62, 32], ring = [54, 64, 34], little = [56, 62, 34], spread = -2.0, thumb = [26, 16, 18]},
	&"pinch": {index = [38, 42, 18], middle = [26, 34, 18], ring = [30, 34, 18], little = [24, 30, 16], spread = 3.0, thumb = [26, 12, 10]},
	&"grip": {index = [50, 64, 34], middle = [54, 66, 36], ring = [56, 66, 36], little = [56, 64, 36], spread = -2.0, thumb = [30, 18, 20]},
	&"cup": {index = [16, 24, 12], middle = [18, 24, 12], ring = [20, 24, 12], little = [20, 24, 12], spread = -1.0, thumb = [-4, 2, 4]},
}

## Where hands go. Every direction is [out to the hand's own side, up, forward].
## `from` is what `at` counts from: the shoulder (in arm lengths), the table's near edge (in arm
## lengths, height in metres above it), the middle of that edge or the lap (metres), or the chin, the
## brow or the breastbone (metres for a hand 16 cm long, more for a bigger one).
## `elbow` is which way the elbow points.
const POSES := {
	# at rest
	&"sides": {from = &"shoulder", at = [0.10, -0.95, 0.10], fingers = [0.05, -1, 0.12], palm = [-1, 0, -0.1], shape = &"relaxed", elbow = [0.4, 0, -1]},
	&"lap": {from = &"lap", at = [0.0, 0.0, 0.0], fingers = [-0.55, -0.12, 0.8], palm = [0, -1, 0], shape = &"relaxed", elbow = [0.8, 0, -0.6]},
	&"table": {from = &"table", at = [-0.12, 0.030, 0.16], fingers = [-0.55, -0.06, 0.8], palm = [-0.12, -1, 0], shape = &"relaxed", elbow = [1, -0.5, -0.3]},
	&"table_near": {from = &"table", at = [-0.02, 0.030, 0.10], fingers = [-0.95, -0.06, 0.4], palm = [-0.1, -1, 0], shape = &"flat", elbow = [1, -0.4, -0.3]},
	&"folded_under": {from = &"middle", at = [0.125, 0.030, 0.13], fingers = [-1, -0.04, 0.22], palm = [0, -1, 0.1], shape = &"relaxed", elbow = [1, -0.4, -0.2]},
	&"folded_over": {from = &"middle", at = [0.075, 0.068, 0.155], fingers = [-1, -0.10, 0.34], palm = [0, -1, 0.1], shape = &"relaxed", elbow = [1, -0.4, -0.2]},
	&"mug": {from = &"mug", at = [0, 0, 0], fingers = [-0.2, 0.05, 1], palm = [-1, 0, -0.2], shape = &"grip", elbow = [1, -0.6, -0.3]},
	&"chin": {from = &"chin", at = [0.040, -0.075, 0.030], fingers = [-0.45, 0.85, -0.05], palm = [-0.1, 0.25, -1], shape = &"loose_fist", elbow = [0.35, -1, 0.35]},
	# while talking
	&"offer": {from = &"shoulder", at = [0.10, -0.24, 0.66], fingers = [0.25, 0.12, 1], palm = [-0.25, 1, 0.05], shape = &"open", elbow = [0.7, -1, -0.2]},
	&"offer_low": {from = &"shoulder", at = [0.16, -0.36, 0.58], fingers = [0.35, 0.0, 1], palm = [-0.35, 1, 0.1], shape = &"open", elbow = [0.8, -1, -0.2]},
	&"shrug": {from = &"shoulder", at = [0.46, -0.22, 0.42], fingers = [0.85, 0.22, 0.6], palm = [-0.1, 1, 0.3], shape = &"open", elbow = [0.1, -1, -0.25]},
	&"stop": {from = &"shoulder", at = [0.12, -0.10, 0.56], fingers = [0.08, 1, -0.05], palm = [-0.12, 0.05, 1], shape = &"splayed", elbow = [0.8, -1, 0]},
	&"hands_up": {from = &"shoulder", at = [0.36, 0.16, 0.42], fingers = [0.35, 1, 0.1], palm = [-0.45, 0, 1], shape = &"splayed", elbow = [0.9, -1, 0]},
	&"gathered": {from = &"middle", at = [0.075, 0.24, 0.02], fingers = [-0.35, 0.55, 0.8], palm = [-1, -0.1, 0.1], shape = &"loose_fist", elbow = [1, -0.7, 0]},
	&"burst": {from = &"shoulder", at = [0.50, 0.20, 0.44], fingers = [0.7, 0.8, 0.2], palm = [-0.2, 0.1, 1], shape = &"splayed", elbow = [0.8, -1, 0]},
	&"point": {from = &"shoulder", at = [-0.02, -0.14, 0.64], fingers = [0, 0, 1], palm = [-0.75, -0.65, 0], shape = &"point", elbow = [0.9, -0.8, 0], aims = true},
	&"heart": {from = &"chest", at = [0.10, -0.045, 0.040], fingers = [-1, 0.28, 0.02], palm = [-0.12, 0, -1], shape = &"flat", elbow = [1, -0.7, 0]},
	&"pinch": {from = &"shoulder", at = [0.02, -0.02, 0.54], fingers = [-0.25, 0.9, 0.35], palm = [-0.85, 0, 0.5], shape = &"pinch", elbow = [0.7, -1, 0]},
	&"stroke": {from = &"chin", at = [0.045, -0.092, 0.040], fingers = [-0.50, 0.80, -0.10], palm = [-0.45, 0.1, -1], shape = &"pinch", elbow = [0.45, -1, 0.3]},
	&"flick_in": {from = &"shoulder", at = [-0.10, -0.12, 0.50], fingers = [-0.6, 0.35, 0.8], palm = [-0.3, -1, 0], shape = &"relaxed", elbow = [1, -0.6, 0]},
	&"flick_out": {from = &"shoulder", at = [0.34, -0.12, 0.56], fingers = [0.7, 0.25, 0.8], palm = [0.1, -1, 0.35], shape = &"open", elbow = [1, -0.7, 0]},
	&"fist": {from = &"table", at = [-0.05, 0.045, 0.18], fingers = [-0.25, -0.02, 1], palm = [-1, 0, 0], shape = &"fist", elbow = [1, -0.5, -0.3]},
	&"fist_up": {from = &"table", at = [-0.05, 0.150, 0.16], fingers = [-0.25, 0.25, 1], palm = [-1, 0, 0], shape = &"fist", elbow = [1, -0.5, -0.3]},
	&"slap": {from = &"table", at = [-0.05, 0.030, 0.20], fingers = [-0.25, -0.03, 1], palm = [0, -1, 0], shape = &"flat", elbow = [1, -0.5, -0.3]},
	&"slap_up": {from = &"table", at = [-0.05, 0.170, 0.16], fingers = [-0.2, 0.5, 1], palm = [0, -1, 0.5], shape = &"open", elbow = [1, -0.5, -0.3]},
	&"brow": {from = &"brow", at = [0.075, -0.070, 0.050], fingers = [-0.80, 0.62, -0.05], palm = [-0.1, 0, -1], shape = &"cup", elbow = [0.6, -1, 0.3]},
	&"toast": {from = &"shoulder", at = [0.02, 0.12, 0.72], fingers = [-0.25, 0.1, 1], palm = [-1, 0, -0.15], shape = &"grip", elbow = [0.9, -1, 0]},
}

## What each gesture does, as steps of [seconds, pose for the lead hand, pose for the other hand].
## The last step is held while the words go on. "" leaves a hand where it was resting.
## `lean` and `raise` go to the body: degrees forward, and shoulders up in centimetres.
const GESTURES := {
	&"offer": {steps = [[1.5, &"offer", &""]]},
	&"present": {steps = [[1.7, &"offer", &"offer_low"]]},
	&"shrug": {steps = [[1.5, &"shrug", &"shrug"]], raise = 2.2},
	&"half_shrug": {steps = [[1.4, &"shrug", &""]], raise = 1.0},
	&"stop": {steps = [[1.5, &"stop", &"stop"]], lean = -4.0, raise = 0.8},
	&"hands_up": {steps = [[1.4, &"hands_up", &"hands_up"]], lean = -5.0, raise = 1.6},
	&"burst": {steps = [[0.40, &"gathered", &"gathered"], [1.4, &"burst", &"burst"]]},
	&"point": {steps = [[1.5, &"point", &""]], lean = 3.0},
	&"heart": {steps = [[1.8, &"heart", &""]]},
	&"pinch": {steps = [[1.6, &"pinch", &""]], lean = 2.0},
	&"stroke": {steps = [[2.2, &"stroke", &""]], sways = 0.012},
	&"brush_off": {steps = [[0.32, &"flick_in", &""], [1.1, &"flick_out", &""]]},
	&"fist": {steps = [[0.26, &"fist_up", &""], [1.2, &"fist", &""]], lean = 4.0, fast = true},
	&"slap": {steps = [[0.24, &"slap_up", &""], [0.20, &"slap", &""], [0.22, &"slap_up", &""], [1.1, &"slap", &""]], lean = 4.0, fast = true},
	&"brow": {steps = [[1.9, &"brow", &""]], lean = 7.0},
	&"toast": {steps = [[2.6, &"toast", &""]], mug = true},
}

## What suits a mood when nothing was asked for.
const MOODS := {
	&"neutral": [&"offer", &"present", &"pinch"],
	&"happy": [&"present", &"heart", &"offer"],
	&"laughing": [&"slap", &"present", &"heart"],
	&"cocky": [&"half_shrug", &"brush_off", &"offer"],
	&"angry": [&"fist", &"point", &"brush_off"],
	&"worried": [&"stop", &"present", &"heart"],
	&"sad": [&"heart", &"brow"],
	&"surprised": [&"hands_up", &"stop"],
	&"thinking": [&"stroke", &"pinch", &"offer"],
}

const FINGERS: Array[String] = ["index", "middle", "ring", "little", "thumb"]
## Where something held sits in the hand: along the fingers and out from the palm, in hand lengths.
const HOLD := Vector2(0.455, 0.212)
## How far cloth hangs away from the arm that wears it, in radians.
const HANG_LIMIT := 0.7
const MUG_HANDLE := Vector3(-0.088, 0.085, 0.0)


## One arm and what it is doing.
class Arm:
	var side := ""
	var out := 1.0
	var upper := -1
	var fore := -1
	var hand := -1
	var bones: Array = []
	## The rest pose of the arm bones, and the hand's own directions in it.
	var rests: Array[Basis] = []
	var bend := Basis()
	var lengths := Vector2.ONE
	var hand_length := 0.18
	var fore_bend := Basis()
	var hand_frame := Basis()
	var axes: Array[Vector3] = []
	## Joint curls right now: five fingers of three, then the spread.
	var curls := PackedFloat32Array()

	var rest_pose := &"sides"
	var pose := &"sides"
	var at := Vector3.ZERO
	var speed := Vector3.ZERO
	var turn := Quaternion.IDENTITY
	var lift := 0.0
	var beat := 1.0
	var beat_size := 0.0
	var started := false
	## The wrist's place this frame, for whatever is held.
	var placed := Transform3D()

	func reach() -> float:
		return lengths.x + lengths.y


@export var face: MageFace
@export var body: BodyLanguage
## How far the clothes stand out in front of the breastbone, and how high the thighs are when sitting.
@export var chest_front := 0.12
@export var lap_height := 0.13
## How far the chin is below the eyes.
@export var chin_drop := 0.145
## Gestures that don't suit what they wear.
@export var shy_of: Array[StringName] = []
## Resting places to change between, as [left, right]. Each mage can have their own habits.
@export var habits: Array = [[&"sides", &"sides"]]
## Bones that hang from an arm and keep hanging however it turns.
@export var hanging: PackedStringArray = ["sleeve_L", "sleeve_R", "sleeve_tip_L", "sleeve_tip_R"]

## A round table, in world space: where its middle is, how high and how wide.
var table_top := Vector3.INF
var table_radius := 0.0
var mug: Node3D
## What a pointing finger points at.
var aim := Vector3.ZERO

var _arms: Array[Arm] = []
var _gesture := &""
var _step := 0
var _step_left := 0.0
var _lead := 1
var _sway := 0.0
var _clock := 0.0
var _until_shift := 3.0
var _last_gesture := &""
var _asked := false
var _mug_home := Transform3D()
var _mug_grip := Transform3D()
var _holding := false
var _mug_arm := 1


static func give_to(model: Node3D, on_body: BodyLanguage) -> HandLanguage:
	var hands := HandLanguage.new()
	hands.name = "HandLanguage"
	hands.face = model.get_node("Face")
	hands.body = on_body
	if model is EmptyHanded:
		hands.chest_front = model.chest_front
		hands.lap_height = model.lap_height
		hands.chin_drop = model.chin_drop
		hands.shy_of = model.shy_of
	on_body.busy_hands = ["L", "R"]
	var skeleton: Skeleton3D = model.find_child("Skeleton3D")
	skeleton.add_child(hands)
	# After the body and before the springs.
	skeleton.move_child(hands, on_body.get_index() + 1)
	hands._find_arms(skeleton)
	hands.face.stressed.connect(hands._on_stressed)
	return hands


## Has the mage do a gesture from GESTURES.
func gesture(named: StringName) -> void:
	_begin(named)
	_asked = true


func is_gesturing() -> bool:
	return _gesture != &""


## A new line starts: whatever the hands were doing is over.
func settle() -> void:
	_end()
	_asked = false


## Only does what it is asked to until the next line.
func keep_still() -> void:
	_asked = true


func set_habits(places: Array) -> void:
	habits = places
	_rest_in(habits[0])


func give_mug(node: Node3D) -> void:
	mug = node
	_mug_home = node.global_transform


## Where a wrist is now, in world space.
func wrist(side: String) -> Vector3:
	return get_skeleton().global_transform * _arms[0 if side == "L" else 1].placed.origin


func _find_arms(skeleton: Skeleton3D) -> void:
	for side: String in ["L", "R"]:
		var arm := Arm.new()
		arm.side = side
		arm.out = 1.0 if side == "L" else -1.0
		arm.upper = skeleton.find_bone("upper_arm_" + side)
		arm.fore = skeleton.find_bone("forearm_" + side)
		arm.hand = skeleton.find_bone("hand_" + side)
		var spot := func(bone: int) -> Vector3: return skeleton.get_bone_global_rest(bone).origin
		var shoulder: Vector3 = spot.call(arm.upper)
		var elbow: Vector3 = spot.call(arm.fore)
		var hand: Vector3 = spot.call(arm.hand)
		for bone: int in [arm.upper, arm.fore, arm.hand]:
			arm.rests.append(skeleton.get_bone_global_rest(bone).basis.orthonormalized())
		arm.lengths = Vector2(shoulder.distance_to(elbow), elbow.distance_to(hand))
		var hinge := (elbow - shoulder).cross(hand - elbow).normalized()
		arm.bend = _frame(elbow - shoulder, hinge)
		arm.fore_bend = _frame(hand - elbow, hinge)
		var knuckles := Vector3.ZERO
		for finger in FINGERS:
			var joints: Array[int] = []
			for i in 3:
				joints.append(skeleton.find_bone("%s_%d_%s" % [finger, i + 1, side]))
			arm.bones.append(joints)
			if finger != "thumb":
				knuckles += spot.call(joints[0]) / 4.0
		var along := (knuckles - hand).normalized()
		var thumb_side: Vector3 = spot.call(arm.bones[0][0]) - spot.call(arm.bones[3][0])
		var palm := along.cross(thumb_side).normalized() * arm.out
		arm.hand_frame = _frame(along, palm)
		arm.hand_length = knuckles.distance_to(hand) / 0.52
		for f in 5:
			var way: Vector3 = (spot.call(arm.bones[f][1]) - spot.call(arm.bones[f][0])).normalized()
			# The thumb folds over the palm, the fingers into it.
			arm.axes.append(way.cross(palm if f < 4 else (palm * 0.55 - thumb_side.normalized()).normalized()).normalized())
		arm.axes.append(palm)
		arm.curls.resize(16)
		_arms.append(arm)


## Directions as a turn: y along, z towards.
static func _frame(along: Vector3, towards: Vector3) -> Basis:
	var y := along.normalized()
	var x := y.cross(towards).normalized()
	return Basis(x, y, x.cross(y))


func _on_stressed(strength: float) -> void:
	if not is_gesturing() and not _asked and strength > 0.15:
		var mood := face.mood()
		var choices: Array = MOODS.get(mood, MOODS[&"neutral"]).filter(func(g: StringName) -> bool: return g != _last_gesture and not g in shy_of)
		_begin(choices.pick_random())
	elif strength > 0.1:
		var arm := _arms[_lead]
		if arm.beat > 0.6:
			arm.beat = 0.0
			arm.beat_size = strength * randf_range(0.7, 1.1)


func _begin(named: StringName) -> void:
	var needs_table := false
	for step: Array in GESTURES[named].steps:
		needs_table = needs_table or (step[1] and POSES[step[1]].from == &"table")
	if (needs_table and not _has_table()) or named in shy_of:
		named = &"offer"
	if GESTURES[named].get("mug", false) and not mug:
		named = &"offer"
	_gesture = named
	_last_gesture = named
	_step = -1
	_lead = _mug_side() if mug and GESTURES[named].get("mug", false) else _free_hand()
	_next_step()


## The hand on the mug stays there if the other one can do it.
func _free_hand() -> int:
	var on_mug := [_arms[0].rest_pose == &"mug", _arms[1].rest_pose == &"mug"]
	if on_mug[0] != on_mug[1]:
		return 1 if on_mug[0] else 0
	return 1 if randf() < 0.65 else 0


func _mug_side() -> int:
	var skeleton := get_skeleton()
	return 0 if (skeleton.global_transform.affine_inverse() * mug.global_position).x > 0.0 else 1


func _next_step() -> void:
	var steps: Array = GESTURES[_gesture].steps
	_step += 1
	if _step >= steps.size():
		_end()
		return
	_step_left = steps[_step][0]
	for i in 2:
		var wanted: StringName = steps[_step][1 if i == _lead else 2]
		_arms[i].pose = wanted if wanted else _arms[i].rest_pose


func _end() -> void:
	_gesture = &""
	for arm in _arms:
		arm.pose = arm.rest_pose


func _rest_in(places: Array) -> void:
	for i in 2:
		_arms[i].rest_pose = places[i]
		if not is_gesturing():
			_arms[i].pose = places[i]


func _has_table() -> bool:
	return table_top.is_finite()


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	_clock += delta
	if is_gesturing():
		_step_left -= delta
		var last: bool = _step == GESTURES[_gesture].steps.size() - 1
		# A gesture that was asked for is held a little: it belongs to the words around it.
		if _step_left <= 0.0 and (not last or not _asked or _step_left < -1.0):
			_next_step()
	elif not face.is_talking():
		_until_shift -= delta
		if _until_shift <= 0.0:
			_until_shift = randf_range(6.0, 14.0)
			_rest_in(habits.pick_random())
	var doing: Dictionary = GESTURES.get(_gesture, {})
	body.lean = doing.get("lean", 7.0 if _arms[0].pose == &"chin" or _arms[1].pose == &"chin" else 0.0)
	body.raise = doing.get("raise", 0.0)
	_sway = lerpf(_sway, doing.get("sways", 0.0), 1.0 - exp(-4.0 * delta))
	var hung := {}
	for bone in hanging:
		var index := skeleton.find_bone(bone)
		if index >= 0:
			hung[index] = skeleton.get_bone_global_pose(index).basis
	for i in 2:
		_move(skeleton, _arms[i], i == _lead, doing.get("fast", false), delta)
	# Parents come first in a skeleton, so setting them in order is enough.
	for index: int in hung:
		var pose := skeleton.get_bone_global_pose(index)
		# Cloth hangs, but a raised arm still takes most of it along.
		var with_arm := pose.basis.get_rotation_quaternion()
		var straight: Quaternion = hung[index].get_rotation_quaternion()
		pose.basis = Basis(with_arm.slerp(straight, minf(1.0, HANG_LIMIT / maxf(with_arm.angle_to(straight), 0.001))))
		skeleton.set_bone_global_pose(index, pose)
	_carry_mug(skeleton)


func _move(skeleton: Skeleton3D, arm: Arm, leads: bool, fast: bool, delta: float) -> void:
	var pose: Dictionary = POSES[arm.pose]
	var shoulder := skeleton.get_bone_global_pose(arm.upper).origin
	var goal := _place(skeleton, arm, pose, shoulder)
	var along := _way(pose.fingers, arm)
	var palm := _way(pose.palm, arm)
	if pose.get("aims", false) and aim != Vector3.ZERO:
		along = (skeleton.global_transform.affine_inverse() * aim - goal).normalized()
		along = (along + Vector3.DOWN * 0.12).normalized()
	# Words land in the hand: a dip and a small turn of the wrist.
	arm.beat = minf(arm.beat + delta / 0.62, 1.0)
	var dip := sin(minf(arm.beat * 1.9, 1.0) * PI) * arm.beat_size
	var in_air: bool = pose.from == &"shoulder" and arm.pose != &"sides"
	if in_air:
		goal += Vector3(arm.out * 0.012, -0.042, 0.018) * dip
		goal += Vector3(sin(_clock * 0.9 + arm.out), sin(_clock * 1.27 + 2.0 * arm.out), sin(_clock * 0.7)) * 0.005
		along = along.rotated(Vector3.RIGHT, 0.32 * dip)
		palm = palm.rotated(Vector3.RIGHT, 0.32 * dip)
	if leads:
		goal.y += sin(_clock * 3.4) * _sway
	if mug and not arm.pose in [&"mug", &"toast"]:
		goal.y = maxf(goal.y, _over_mug(skeleton, arm, goal, along))
	var turned := Quaternion(_frame(along, palm))
	if not arm.started:
		arm.started = true
		arm.at = goal
		arm.turn = turned
	# A spring without bounce: it starts gently, swings through and settles.
	var pull := 17.0 if fast else (10.5 if is_gesturing() else 6.5)
	var steps := ceili(delta * 60.0)
	for i in steps:
		var dt := delta / steps
		arm.speed += ((goal - arm.at) * pull * pull - arm.speed * 2.0 * pull) * dt
		arm.at += arm.speed * dt
	arm.turn = arm.turn.slerp(turned, 1.0 - exp(-pull * 0.75 * delta))
	var hand_at := arm.at
	hand_at.y = maxf(hand_at.y, _floor_under(skeleton, hand_at) + 0.026)
	_bend(skeleton, arm, shoulder, hand_at, _way(pose.elbow, arm), delta)
	_shape(skeleton, arm, SHAPES[pose.shape], dip if in_air else 0.0, pull, delta)


func _way(direction: Array, arm: Arm) -> Vector3:
	return Vector3(direction[0] * arm.out, direction[1], direction[2]).normalized()


## The wrist's goal for a pose, in the skeleton's space.
func _place(skeleton: Skeleton3D, arm: Arm, pose: Dictionary, shoulder: Vector3) -> Vector3:
	var at := Vector3(pose.at[0] * arm.out, pose.at[1], pose.at[2])
	var to_model := skeleton.global_transform.affine_inverse()
	match pose.from:
		&"table", &"middle":
			if not _has_table():
				return shoulder + Vector3(arm.out * 0.1, -0.5, 0.5) * arm.reach()
			var middle := to_model * table_top
			var from := Vector3(shoulder.x if pose.from == &"table" else 0.0, middle.y, 0.0)
			# The near edge, straight ahead of the hand.
			var x := from.x + at.x * (arm.reach() if pose.from == &"table" else 1.0)
			from.z = middle.z - sqrt(maxf(table_radius * table_radius - pow(x - middle.x, 2.0), 0.0))
			return Vector3(x, from.y + at.y, from.z + at.z * (arm.reach() if pose.from == &"table" else 1.0))
		&"mug":
			if not mug:
				return shoulder + Vector3(arm.out * 0.1, -0.5, 0.5) * arm.reach()
			var frame := _frame(_way(pose.fingers, arm), _way(pose.palm, arm))
			var handle := to_model * (_mug_home * MUG_HANDLE)
			return handle - frame * Vector3(0.0, HOLD.x, HOLD.y) * arm.hand_length
		&"chin", &"brow":
			var eyes := to_model * face.eye_position()
			var head := skeleton.get_bone_global_pose(skeleton.find_bone("head")).basis.orthonormalized()
			head *= skeleton.get_bone_global_rest(skeleton.find_bone("head")).basis.orthonormalized().inverse()
			var spot := Vector3(0.0, -chin_drop, 0.075) if pose.from == &"chin" else Vector3(0.0, 0.045, 0.085)
			return eyes + head * (spot + at * arm.hand_length / 0.16)
		&"chest":
			var other := skeleton.get_bone_global_pose(_arms[1 if arm.out > 0.0 else 0].upper).origin
			return (shoulder + other) / 2.0 + Vector3(0.0, 0.0, chest_front) + at * arm.hand_length / 0.16
		&"lap":
			var hips := skeleton.get_bone_global_pose(skeleton.find_bone("hips")).origin
			return Vector3(shoulder.x * 0.72, hips.y + lap_height, hips.z + 0.17) + at
	return shoulder + at * arm.reach()


## How high a wrist has to be for the hand to pass over the mug instead of through it.
func _over_mug(skeleton: Skeleton3D, arm: Arm, wrist_at: Vector3, along: Vector3) -> float:
	var middle := skeleton.global_transform.affine_inverse() * mug.global_position
	var needed := -INF
	for part: float in [0.0, 0.5, 1.0]:
		var point := wrist_at + along * arm.hand_length * part
		var near := 1.0 - smoothstep(0.10, 0.17, Vector2(point.x - middle.x, point.z - middle.z).length())
		if near > 0.0:
			needed = maxf(needed, wrist_at.y + (middle.y + 0.23 - point.y) * near)
	return needed


## How high the table is under a point, in the skeleton's space.
func _floor_under(skeleton: Skeleton3D, point: Vector3) -> float:
	if not _has_table():
		return -INF
	var middle := skeleton.global_transform.affine_inverse() * table_top
	var away := Vector2(point.x - middle.x, point.z - middle.z).length()
	return middle.y if away < table_radius + 0.01 and point.y > middle.y - 0.16 else -INF


func _bend(skeleton: Skeleton3D, arm: Arm, shoulder: Vector3, hand_at: Vector3, elbow_way: Vector3, delta: float) -> void:
	var reach := hand_at - shoulder
	var far := clampf(reach.length(), absf(arm.lengths.x - arm.lengths.y) + 0.03, arm.reach() * 0.985)
	var ahead := reach.normalized()
	hand_at = shoulder + ahead * far
	var along := (arm.lengths.x * arm.lengths.x - arm.lengths.y * arm.lengths.y + far * far) / (2.0 * far)
	var aside := sqrt(maxf(arm.lengths.x * arm.lengths.x - along * along, 0.0))
	var pole := (elbow_way - ahead * elbow_way.dot(ahead)).normalized()
	# The elbow swings up and out until the forearm clears the table.
	var needed := 0.0
	while needed < 1.9:
		var elbow := shoulder + ahead * along + pole.rotated(ahead, needed * arm.out) * aside
		var clear := true
		for i in 6:
			var point := elbow.lerp(hand_at, i / 6.0)
			clear = clear and point.y >= _floor_under(skeleton, point) + 0.03
		if clear:
			break
		needed += 0.12
	if needed >= 1.9:
		needed = 0.0
	arm.lift = lerpf(arm.lift, needed, 1.0 - exp(-12.0 * delta))
	var at_elbow := shoulder + ahead * along + pole.rotated(ahead, arm.lift * arm.out) * aside
	var hinge := (at_elbow - shoulder).cross(hand_at - at_elbow).normalized()
	var upper := _frame(at_elbow - shoulder, hinge) * arm.bend.inverse()
	var fore := _frame(hand_at - at_elbow, hinge) * arm.fore_bend.inverse()
	var hand := Basis(arm.turn) * arm.hand_frame.inverse()
	skeleton.set_bone_global_pose(arm.upper, Transform3D(upper * arm.rests[0], shoulder))
	skeleton.set_bone_global_pose(arm.fore, Transform3D(fore * arm.rests[1], at_elbow))
	skeleton.set_bone_global_pose(arm.hand, Transform3D(hand * arm.rests[2], hand_at))
	arm.placed = Transform3D(Basis(arm.turn), hand_at)


func _shape(skeleton: Skeleton3D, arm: Arm, shape: Dictionary, dip: float, pull: float, delta: float) -> void:
	for f in 5:
		# The little finger leads and the first one follows, and none of them is ever quite still.
		var ease_in := 1.0 - exp(-(pull * 1.1 + f * 1.2) * delta)
		var alive := sin(_clock * (0.8 + 0.13 * f) + f * 1.7 + arm.out) * 1.6 - dip * 9.0
		for j in 3:
			var index := f * 3 + j
			var goal: float = shape[FINGERS[f]][j] + (alive if f < 4 else 0.0)
			arm.curls[index] = lerpf(arm.curls[index], goal, ease_in)
			var bone: int = arm.bones[f][j]
			var rest := skeleton.get_bone_global_rest(bone).basis.orthonormalized()
			var turn := Quaternion((rest.inverse() * arm.axes[f]).normalized(), deg_to_rad(arm.curls[index]))
			if j == 0 and f < 4:
				# Spread fans the fingers out from the middle one.
				var fan := (1.0 - f) * arm.curls[15] * arm.out
				turn = Quaternion((rest.inverse() * arm.axes[5]).normalized(), deg_to_rad(fan)) * turn
			skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_rest(bone).basis.get_rotation_quaternion() * turn)
	arm.curls[15] = lerpf(arm.curls[15], shape.spread, 1.0 - exp(-pull * delta))


## A raised mug goes with the hand, and is put back where it stood.
func _carry_mug(skeleton: Skeleton3D) -> void:
	if not mug:
		return
	var arm := _arms[_mug_side()] if not _holding else _arms[_mug_arm]
	var hand := skeleton.global_transform * arm.placed
	if not _holding:
		if arm.pose == &"toast":
			_holding = true
			_mug_arm = _arms.find(arm)
			_mug_grip = hand.affine_inverse() * _mug_home
		return
	mug.global_transform = hand * _mug_grip
	# The mug stays upright, or nearly.
	var level := Quaternion(mug.global_basis.y.normalized(), (mug.global_basis.y.normalized() + Vector3.UP * 3.0).normalized())
	mug.global_basis = Basis(level) * mug.global_basis
	if arm.pose != &"toast":
		if arm.pose != &"mug":
			arm.pose = &"mug"
			arm.rest_pose = &"mug"
		if mug.global_position.distance_to(_mug_home.origin) < 0.012:
			_holding = false
			mug.global_transform = _mug_home

