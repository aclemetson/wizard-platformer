class_name EnemyLook
extends Node3D
## Moves an enemy's parts to match what it is doing. The enemy turns this node to face things;
## everything else happens on Pose, below it. Each kind overrides _animate().

## Seconds between blinks, at most.
const BLINK_EVERY := 4.0

var _time := randf() * 10.0
## 0 standing to 1 at full speed.
var _pace := 0.0
## Drives the steps, so feet keep up with the ground.
var _stride := 0.0
## Jumps to 1 when it is hurt, then fades.
var _sting := 0.0
var _blink_left := randf_range(1.0, BLINK_EVERY)
var _dying := false
## Bouncy height of the body: 1 is at rest.
var _spring := 1.0
var _spring_speed := 0.0

@onready var enemy: Enemy = get_parent()
@onready var _pose: Node3D = $Pose
@onready var _model: Node3D = $Pose/Model


func _process(delta: float) -> void:
	if _dying:
		return
	_time += delta
	_sting = move_toward(_sting, 0.0, delta * 3.0)
	var pace := Vector2(enemy.velocity.x, enemy.velocity.z).length()
	_pace = lerpf(_pace, clampf(pace / enemy.speed, 0.0, 1.0), 1.0 - exp(-12.0 * delta))
	_stride += pace * delta
	_blink_left -= delta
	if _blink_left < -0.12:
		_blink_left = randf_range(1.2, BLINK_EVERY)
	_animate(delta)


func _animate(_delta: float) -> void:
	pass


func hurt() -> void:
	_sting = 1.0


func charmed(_on: bool) -> void:
	pass


## Plays the end and returns how long it takes.
func die() -> float:
	_dying = true
	return 0.0


## Eyes this far open: 1 is normal.
func _open_eyes(amount: float, eyes: Array[Node3D]) -> void:
	for eye in eyes:
		eye.scale.y = 0.08 if _blink_left < 0.0 else clampf(amount, 0.08, 1.5)


## Springs towards a height, overshooting like something soft, and keeps the volume the same.
func _squash(goal: float, delta: float, stiffness := 240.0, damping := 13.0) -> void:
	# Small steps, or a slow frame would make it explode.
	for i in 4:
		_spring_speed += ((goal - _spring) * stiffness - _spring_speed * damping) * delta / 4.0
		_spring += _spring_speed * delta / 4.0
	_spring = clampf(_spring, 0.35, 1.8)
	var wide := 1.0 / sqrt(_spring)
	_pose.scale = Vector3(wide, _spring, wide)
