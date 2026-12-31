class_name BodyLanguage
extends SkeletonModifier3D
## Lets a mage's body join in with their face while they stand or sit: breathing, a posture for each
## mood, and hands that move with the words. A mage without their staff gets a HandLanguage too. Works on top of whatever move is playing.

## How each mood sits in the body: lean forward (degrees), raise shoulders (cm), lift chest (degrees),
## breaths per second.
const POSTURES := {
	&"neutral": [0.0, 0.0, 0.0, 0.24],
	&"happy": [1.0, 0.3, 3.0, 0.28],
	&"laughing": [-4.0, 1.2, 4.0, 0.9],
	&"cocky": [-3.0, -0.4, 6.0, 0.24],
	&"angry": [7.0, 1.0, 2.0, 0.42],
	&"worried": [3.0, 1.6, -3.0, 0.40],
	&"sad": [5.0, -1.2, -8.0, 0.18],
	&"surprised": [-6.0, 1.8, 3.0, 0.35],
	&"thinking": [2.0, 0.0, -2.0, 0.22],
}

@export var face: MageFace
@export_range(0.0, 1.5) var gestures := 1.0
## Hands that hold something are left alone.
@export var busy_hands: Array[String] = []

## Extra lean (degrees forward) and shoulder height (cm) that go with what the hands are doing.
var lean := 0.0
var raise := 0.0
## How drawn in somebody is, from leaning back (-1) to leaning in (1).
var interest := 0.0
var hands: HandLanguage

var _posture := [0.0, 0.0, 0.0, 0.24]
var _breath := 0.0
var _intake := 1.0
var _facing := 0.0
var _laugh := 0.0
var _clock := 0.0
## For each side: how far into a gesture, how big it is, and which way it goes.
var _beats := {"L": [1.0, 0.0, 0.0], "R": [1.0, 0.0, 0.0]}
var _last := "R"


static func give_to(model: Node3D, hands_busy: Array[String] = []) -> BodyLanguage:
	var body := BodyLanguage.new()
	body.name = "BodyLanguage"
	body.face = model.get_node("Face")
	body.busy_hands = hands_busy
	var skeleton: Skeleton3D = model.find_child("Skeleton3D")
	skeleton.add_child(body)
	# Before the springs, so cloaks swing along.
	skeleton.move_child(body, 0)
	body.face.stressed.connect(body._on_stressed)
	if model is EmptyHanded:
		body.hands = HandLanguage.give_to(model, body)
	return body


## The breath somebody takes before they speak.
func take_breath() -> void:
	_intake = 0.0


func _on_stressed(strength: float) -> void:
	var side := "L" if _last == "R" else "R"
	if side in busy_hands:
		side = _last
	if side in busy_hands or _beats[side][0] < 0.6:
		return
	_last = side
	_beats[side] = [0.0, strength * randf_range(0.7, 1.1), randf_range(-1.0, 1.0)]


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	var goal: Array = POSTURES[face.mood()]
	var extra := [lean + interest * 3.0, raise, 0.0, 0.0]
	for i in 4:
		_posture[i] = lerpf(_posture[i], goal[i] + extra[i], 1.0 - exp(-3.5 * delta))
	_clock += delta
	_breath += delta * _posture[3] * TAU
	# In is quicker than out.
	var air := sin(_breath + 0.5 * sin(_breath)) * 0.5 + 0.5
	_intake = minf(_intake + delta / 1.1, 1.0)
	air += smoothstep(0.0, 0.3, _intake) * (1.0 - smoothstep(0.35, 1.0, _intake)) * 1.1
	# Laughing shakes the shoulders, in bursts.
	_laugh = move_toward(_laugh, 1.0 if face.mood() == &"laughing" and not face.is_talking() else 0.0, delta * 2.5)
	air += absf(sin(_clock * 13.0)) * _laugh * (0.35 + 0.35 * sin(_clock * 2.1))
	var sway := Vector2(sin(_clock * 0.61), sin(_clock * 0.43 + 2.0)) * 0.8
	_turn(skeleton, "spine", Vector3(_posture[0] * 0.6 + sway.x * 0.6, sway.y, sway.x * 0.7))
	# The shoulders come round after the head, but only some of the way.
	_facing = lerpf(_facing, _towards_look(skeleton), 1.0 - exp(-2.2 * delta))
	_turn(skeleton, "chest", Vector3(_posture[0] * 0.4 - _posture[2] - air * 1.6, _facing, 0.0))
	for side: String in ["L", "R"]:
		var out := 1.0 if side == "L" else -1.0
		var beat: Array = _beats[side]
		beat[0] = minf(beat[0] + delta / 0.95, 1.0)
		# Up fast, a short hold, then down slowly.
		var up: float = smoothstep(0.0, 0.22, beat[0]) * (1.0 - smoothstep(0.42, 1.0, beat[0])) * beat[1] * gestures
		var arm := skeleton.find_bone("upper_arm_" + side)
		var pose := skeleton.get_bone_global_pose(arm)
		pose.origin.y += (_posture[1] + air * 0.45) * 0.01
		skeleton.set_bone_global_pose(arm, pose)
		_turn(skeleton, "upper_arm_" + side, Vector3(-9.0 * up, 0.0, out * 7.0 * up))
		_turn(skeleton, "forearm_" + side, Vector3(-26.0 * up, out * (10.0 + 14.0 * beat[2]) * up, 0.0))
		_turn(skeleton, "hand_" + side, Vector3(-16.0 * up, out * 12.0 * up, 0.0))


## How far the chest turns to what the face looks at, in degrees.
func _towards_look(skeleton: Skeleton3D) -> float:
	if not face.has_look_target or face.max_head_turn_degrees <= 0.0:
		return 0.0
	var way := skeleton.global_transform.basis.inverse() * (face.look_target - skeleton.global_position)
	return clampf(rad_to_deg(atan2(way.x, way.z)) * 0.3, -14.0, 14.0)


## Turns a bone about the model's own axes: x nods forward, y turns left, z leans.
func _turn(skeleton: Skeleton3D, bone: String, degrees: Vector3) -> void:
	var index := skeleton.find_bone(bone)
	var pose := skeleton.get_bone_global_pose(index)
	pose.basis = Basis.from_euler(degrees * PI / 180.0) * pose.basis
	skeleton.set_bone_global_pose(index, pose)
