class_name MageAnimator
extends Node
## Picks a rigged mage's moves from what the mage is doing. Running, jumping and dashing use the
## whole body; attacks and landings are laid over the top, so a mage can swing while running.

const UPPER_BODY: Array[String] = [
	"spine", "chest", "head", "scarf_1", "scarf_2", "staff",
	"upper_arm_L", "forearm_L", "hand_L", "upper_arm_R", "forearm_R", "hand_R",
	"cloak_L_1", "cloak_L_2", "cloak_L_3", "cloak_C_1", "cloak_C_2", "cloak_C_3", "cloak_R_1", "cloak_R_2", "cloak_R_3",
	"sleeve_L", "sleeve_tip_L", "sleeve_R", "sleeve_tip_R", "lantern"]
const LOWER_BODY: Array[String] = [
	"hips", "thigh_L", "shin_L", "foot_L", "thigh_R", "shin_R", "foot_R"]
const SWINGS: Array[String] = ["swing_1", "swing_2", "swing_3", "swing_4"]
## The legs join in with these while the mage stands still.
const STEPS: Array[String] = [
	"swing_1", "swing_2", "swing_3", "swing_4", "cast", "grow", "trick", "snap", "send", "bless", "ward"]
const ACTS: Array[String] = [
	"swing_1", "swing_2", "swing_3", "swing_4", "cast", "grow", "trick", "snap", "send", "bless", "ward", "hurt"]
## Faster than this, the legs keep running instead of stepping into a swing.
const STEPPING_SPEED := 2.5
## How far through the run the first foot comes down. The other does half a run later.
const FOOT_DOWN := 0.375
## Speed at which the run fully replaces standing.
const FULL_RUN_SPEED := 3.0

@export var mage: Mage
## Needs a "Moves" AnimationPlayer, and optionally a "Face".
@export var model: Node3D
## The move for standing still.
@export var idle: StringName = &"idle"
## The face they make when they use magic.
@export var casting_face: StringName = &"cocky"
## From the staff bone to the end of the staff.
@export var staff_length := 0.7

## The whole-body move being played: ground, rise, fall, dash, dodge or backstep.
var state := &"ground"

var _tree := AnimationTree.new()
var _run := 0.0
var _last_foot := 0
var _was_grounded := true
var _fall_speed := 0.0
var _was_staggered := false
var _face_left := 0.0
var _stepping := false
var _step_time := 0.0
var _dodge_move := &"dodge"
var _whirl_time := 0.0
var _whirl_left := 0.0

@onready var _face: MageFace = model.get_node_or_null("Face")
@onready var _faces := model.rotation.y
@onready var _player: AnimationPlayer = model.get_node("Moves")


func _ready() -> void:
	# Render layer 2 keeps the landing shadow off the mage.
	for mesh: VisualInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 2
	_build_tree()
	_add_staff_tip()
	mage.acted.connect(_on_acted)
	mage.whirled.connect(func(seconds: float) -> void:
		_whirl_time = seconds
		_whirl_left = seconds)


## Puts something from the model's scene into a hand, or on any other bone, where it is now.
static func hold(held: Node3D, on_model: Node3D, bone: String) -> void:
	var skeleton: Skeleton3D = on_model.find_child("Skeleton3D")
	var rest := skeleton.global_transform * skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	var at := rest.affine_inverse() * held.global_position
	var grip := BoneAttachment3D.new()
	grip.bone_name = bone
	skeleton.add_child(grip)
	held.reparent(grip, false)
	held.position = at


func _notification(what: int) -> void:
	# Switched out: don't finish an old swing on the way back in.
	if what == NOTIFICATION_DISABLED and _tree.active:
		_whirl_time = 0.0
		model.rotation.y = _faces
		for layer: String in ["act", "legs", "landing"]:
			_tree["parameters/%s/request" % layer] = AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT


## The model turns on its own, so the way the mage faces doesn't change.
func _physics_process(delta: float) -> void:
	if _whirl_time <= 0.0:
		return
	_whirl_left = maxf(_whirl_left - delta, 0.0)
	model.rotation.y = _faces + TAU * ease(1.0 - _whirl_left / _whirl_time, 0.75)
	if _whirl_left == 0.0:
		_whirl_time = 0.0
		model.rotation.y = _faces


func _process(delta: float) -> void:
	var grounded := mage.is_grounded()
	var speed := Vector2(mage.velocity.x, mage.velocity.z).length()
	var next := &"ground"
	if mage.is_dashing():
		next = &"dash"
	elif mage.is_dodging():
		next = _dodge_move
	elif not grounded:
		next = &"rise" if mage.velocity.y > 0.5 else &"fall"
	if next != state:
		state = next
		_tree["parameters/state/transition_request"] = String(state)

	_run = lerpf(_run, clampf(speed / FULL_RUN_SPEED, 0.0, 1.0), 1.0 - exp(-14.0 * delta))
	_tree["parameters/go/blend_amount"] = _run
	_tree["parameters/pace/scale"] = clampf(speed / mage.run_speed, 0.45, 1.3)
	# Counts the feet coming down, which they do in the same places of everybody's run.
	var run_length := _player.get_animation(&"run").length
	var foot := posmod(floori(float(_tree["parameters/run/current_position"]) / run_length * 2.0 - 2.0 * FOOT_DOWN), 2)
	if foot != _last_foot and next == &"ground" and _run > 0.35:
		mage.stepped.emit()
	_last_foot = foot

	# A run carries straight on through a landing; only a standing one bends the knees.
	if grounded and not _was_grounded and _fall_speed > 4.0 and speed < 2.5:
		_tree["parameters/landing/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE
	_was_grounded = grounded
	_fall_speed = -mage.velocity.y

	_step_time += delta
	# The first moment is skipped: that speed is the swing's own small lunge.
	if _stepping and (not grounded or (speed > STEPPING_SPEED and _step_time > 0.08)):
		_stepping = false
		_tree["parameters/legs/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT

	if mage.is_staggered() and not _was_staggered:
		_act("hurt")
		_make_face(&"worried", 0.7)
	_was_staggered = mage.is_staggered()
	if state == &"dash":
		_make_face(&"laughing", 0.35)
	_face_left -= delta
	if _face and _face_left <= 0.0 and _face_left + delta > 0.0:
		_face.express(&"neutral")


func _on_acted(move: StringName) -> void:
	if move == &"dodge" or move == &"backstep":
		# The whole body goes, even halfway through a swing.
		_dodge_move = move
		for layer: String in ["act", "legs", "landing"]:
			_tree["parameters/%s/request" % layer] = AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT
		return
	if not _player.has_animation(move):
		return
	_act(String(move))
	if String(move) in STEPS and mage.is_grounded() and _run < 0.8:
		_stepping = true
		_step_time = 0.0
		_tree["parameters/leg_move/transition_request"] = String(move)
		_tree["parameters/legs/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE
	_make_face(&"angry" if String(move) in SWINGS else casting_face, 0.6)


func _act(move: String) -> void:
	_tree["parameters/move/transition_request"] = move
	_tree["parameters/act/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE


func _make_face(expression: StringName, seconds: float) -> void:
	if _face:
		if _face_left <= 0.0 or seconds > 0.5:
			_face.express(expression, 1.0, 18.0)
		_face_left = seconds


func _build_tree() -> void:
	# A mage only has the moves they use.
	var acts := ACTS.filter(_player.has_animation)
	var steps := STEPS.filter(_player.has_animation)
	var blend := AnimationNodeBlendTree.new()
	for move: String in ["idle", "run", "rise", "fall", "dash", "dodge", "backstep", "land"] + acts:
		var clip := AnimationNodeAnimation.new()
		clip.animation = idle if move == "idle" else StringName(move)
		blend.add_node(move, clip)
	blend.add_node("pace", AnimationNodeTimeScale.new())
	blend.add_node("go", AnimationNodeBlend2.new())
	blend.add_node("state", _transition(["ground", "rise", "fall", "dash", "dodge", "backstep"], 0.08))
	blend.add_node("move", _transition(acts, 0.05))
	# The legs get their own copy of each step, so they can go back to running halfway through one.
	for step: String in steps:
		var clip := AnimationNodeAnimation.new()
		clip.animation = step
		blend.add_node("leg_" + step, clip)
	blend.add_node("leg_move", _transition(steps, 0.05))
	blend.add_node("legs", _filtered(_one_shot(0.04, 0.12), LOWER_BODY))
	blend.add_node("landing", _one_shot(0.03, 0.14))
	blend.add_node("act", _filtered(_one_shot(0.025, 0.14), UPPER_BODY))

	blend.connect_node("pace", 0, "run")
	blend.connect_node("go", 0, "idle")
	blend.connect_node("go", 1, "pace")
	blend.connect_node("state", 0, "go")
	blend.connect_node("state", 1, "rise")
	blend.connect_node("state", 2, "fall")
	blend.connect_node("state", 3, "dash")
	blend.connect_node("state", 4, "dodge")
	blend.connect_node("state", 5, "backstep")
	blend.connect_node("landing", 0, "state")
	blend.connect_node("landing", 1, "land")
	for i in acts.size():
		blend.connect_node("move", i, acts[i])
	for i in steps.size():
		blend.connect_node("leg_move", i, "leg_" + steps[i])
	blend.connect_node("legs", 0, "landing")
	blend.connect_node("legs", 1, "leg_move")
	blend.connect_node("act", 0, "legs")
	blend.connect_node("act", 1, "move")
	blend.connect_node("output", 0, "act")

	_tree.tree_root = blend
	model.add_child(_tree)
	_tree.root_node = _tree.get_path_to(_player.get_node(_player.root_node))
	_tree.anim_player = _tree.get_path_to(_player)
	_tree.active = true
	# Without a first request nothing plays until the mage leaves the ground.
	_tree["parameters/state/transition_request"] = String(state)


## Lets the swing's streak follow the model's staff.
func _add_staff_tip() -> void:
	var hold := BoneAttachment3D.new()
	hold.bone_name = "staff"
	model.find_child("Skeleton3D").add_child(hold)
	var tip := Node3D.new()
	tip.position.y = staff_length
	hold.add_child(tip)
	mage.staff_tip = tip


func _filtered(node: AnimationNodeOneShot, bones: Array[String]) -> AnimationNodeOneShot:
	node.filter_enabled = true
	for bone in bones:
		node.set_filter_path(NodePath("Skeleton3D:" + bone), true)
	return node


func _transition(inputs: Array, fade: float) -> AnimationNodeTransition:
	var node := AnimationNodeTransition.new()
	node.xfade_time = fade
	for input: String in inputs:
		node.add_input(input)
	return node


func _one_shot(fade_in: float, fade_out: float) -> AnimationNodeOneShot:
	var node := AnimationNodeOneShot.new()
	node.fadein_time = fade_in
	node.fadeout_time = fade_out
	return node
