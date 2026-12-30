class_name MageAnimator
extends Node
## Picks a rigged mage's moves from what the mage is doing. Running, jumping and dashing use the
## whole body; attacks and landings are laid over the top, so a mage can swing while running.

const UPPER_BODY: Array[String] = [
	"spine", "chest", "head", "scarf_1", "scarf_2", "staff",
	"upper_arm_L", "forearm_L", "hand_L", "upper_arm_R", "forearm_R", "hand_R"]
## Speed at which the run fully replaces standing.
const FULL_RUN_SPEED := 3.0

@export var mage: Mage
## Needs a "Moves" AnimationPlayer, and optionally a "Face".
@export var model: Node3D

## The whole-body move being played: ground, rise, fall or dash.
var state := &"ground"

var _tree := AnimationTree.new()
var _run := 0.0
var _was_grounded := true
var _fall_speed := 0.0
var _was_staggered := false
var _face_left := 0.0

@onready var _face: MageFace = model.get_node_or_null("Face")


func _ready() -> void:
	# Render layer 2 keeps the landing shadow off the mage.
	for mesh: VisualInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 2
	var palm_flame: Node3D = model.get_node_or_null("PalmFlame")
	if palm_flame:
		palm_flame.queue_free()
	_build_tree()
	mage.acted.connect(_on_acted)


func _notification(what: int) -> void:
	# Switched out: don't finish an old swing on the way back in.
	if what == NOTIFICATION_DISABLED and _tree.active:
		for layer: String in ["act", "landing"]:
			_tree["parameters/%s/request" % layer] = AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT


func _process(delta: float) -> void:
	var grounded := mage.is_grounded()
	var speed := Vector2(mage.velocity.x, mage.velocity.z).length()
	var next := &"ground"
	if mage.is_dashing():
		next = &"dash"
	elif not grounded:
		next = &"rise" if mage.velocity.y > 0.5 else &"fall"
	if next != state:
		state = next
		_tree["parameters/state/transition_request"] = String(state)

	_run = lerpf(_run, clampf(speed / FULL_RUN_SPEED, 0.0, 1.0), 1.0 - exp(-14.0 * delta))
	_tree["parameters/go/blend_amount"] = _run
	_tree["parameters/pace/scale"] = clampf(speed / mage.run_speed, 0.45, 1.3)

	# A run carries straight on through a landing; only a standing one bends the knees.
	if grounded and not _was_grounded and _fall_speed > 4.0 and speed < 2.5:
		_tree["parameters/landing/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE
	_was_grounded = grounded
	_fall_speed = -mage.velocity.y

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
	_act(String(move))
	_make_face(&"angry" if move == &"swing" else &"cocky", 0.6)


func _act(move: String) -> void:
	_tree["parameters/move/transition_request"] = move
	_tree["parameters/act/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE


func _make_face(expression: StringName, seconds: float) -> void:
	if _face:
		if _face_left <= 0.0 or seconds > 0.5:
			_face.express(expression, 1.0, 18.0)
		_face_left = seconds


func _build_tree() -> void:
	var player: AnimationPlayer = model.get_node("Moves")
	var blend := AnimationNodeBlendTree.new()
	for move: String in ["idle", "run", "rise", "fall", "dash", "land", "swing", "cast", "hurt"]:
		var clip := AnimationNodeAnimation.new()
		clip.animation = move
		blend.add_node(move, clip)
	blend.add_node("pace", AnimationNodeTimeScale.new())
	blend.add_node("go", AnimationNodeBlend2.new())
	blend.add_node("state", _transition(["ground", "rise", "fall", "dash"], 0.1))
	blend.add_node("move", _transition(["swing", "cast", "hurt"], 0.0))
	blend.add_node("landing", _one_shot(0.03, 0.14))
	var act := _one_shot(0.025, 0.12)
	act.filter_enabled = true
	for bone in UPPER_BODY:
		act.set_filter_path(NodePath("Skeleton3D:" + bone), true)
	blend.add_node("act", act)

	blend.connect_node("pace", 0, "run")
	blend.connect_node("go", 0, "idle")
	blend.connect_node("go", 1, "pace")
	blend.connect_node("state", 0, "go")
	blend.connect_node("state", 1, "rise")
	blend.connect_node("state", 2, "fall")
	blend.connect_node("state", 3, "dash")
	blend.connect_node("landing", 0, "state")
	blend.connect_node("landing", 1, "land")
	blend.connect_node("move", 0, "swing")
	blend.connect_node("move", 1, "cast")
	blend.connect_node("move", 2, "hurt")
	blend.connect_node("act", 0, "landing")
	blend.connect_node("act", 1, "move")
	blend.connect_node("output", 0, "act")

	_tree.tree_root = blend
	model.add_child(_tree)
	_tree.root_node = _tree.get_path_to(player.get_node(player.root_node))
	_tree.anim_player = _tree.get_path_to(player)
	_tree.active = true
	# Without a first request nothing plays until the mage leaves the ground.
	_tree["parameters/state/transition_request"] = String(state)


func _transition(inputs: Array[String], fade: float) -> AnimationNodeTransition:
	var node := AnimationNodeTransition.new()
	node.xfade_time = fade
	for input in inputs:
		node.add_input(input)
	return node


func _one_shot(fade_in: float, fade_out: float) -> AnimationNodeOneShot:
	var node := AnimationNodeOneShot.new()
	node.fadein_time = fade_in
	node.fadeout_time = fade_out
	return node
