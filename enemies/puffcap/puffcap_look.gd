extends EnemyLook
## Waddles, swells its cap before it lobs a spore, and sulks.

var _swell := 0.0
var _popped := false

@onready var _body: Node3D = $Pose/Model/Body
@onready var _cap: Node3D = $Pose/Model/Body/Cap
@onready var _eyes: Array[Node3D] = [$Pose/Model/Body/EyeL, $Pose/Model/Body/EyeR]
@onready var _brows: Array[Node3D] = [$Pose/Model/Body/BrowL, $Pose/Model/Body/BrowR]
@onready var _arms: Array[Node3D] = [$Pose/Model/Body/ArmL, $Pose/Model/Body/ArmR]
@onready var _feet: Array[Node3D] = [$Pose/Model/FootL, $Pose/Model/FootR]
@onready var _feet_rest: Array[Vector3] = [_feet[0].position, _feet[1].position]
@onready var _brow_rest := _brows[0].position.y


func _animate(delta: float) -> void:
	var step := sin(_stride * 6.5)
	var goal := 1.0 + 0.03 * sin(_time * 2.2)
	var swell := 0.0
	var eyes := 0.72
	var brow := 0.0
	var arms := 0.15 + 0.08 * sin(_time * 2.2)
	var nod := 0.05 * sin(_time * 1.1)
	match enemy.state:
		&"windup":
			# Holds its breath.
			var t := clampf(enemy.state_time / 0.85, 0.0, 1.0)
			goal = 1.0 - 0.2 * t
			swell = t
			eyes = 0.45
			brow = 0.022
			arms = 0.5 + 1.5 * t
			_pose.position.x = 0.014 * t * sin(_time * 60.0)
		&"rest":
			swell = -0.55 * exp(-enemy.state_time * 7.0)
			goal = 1.0 + 0.25 * exp(-enemy.state_time * 6.0)
			eyes = 1.15
			arms = 1.2 * exp(-enemy.state_time * 5.0)
			nod = 0.35 * exp(-enemy.state_time * 5.0)
	if _sting > 0.0:
		eyes = 1.4
		brow = -0.04
		arms = 2.2 * _sting
	_squash(goal, delta, 200.0, 12.0)
	_swell = lerpf(_swell, swell, 1.0 - exp(-22.0 * delta))
	_cap.scale = Vector3(1.0 + 0.34 * _swell, 1.0 + 0.24 * _swell, 1.0 + 0.34 * _swell)
	_cap.rotation = Vector3(nod + 0.1 * _pace, 0.0, -0.16 * step * _pace + 0.35 * _sting * sin(_time * 28.0))
	_body.rotation = Vector3(0.08 * _pace + nod * 0.4, 0.14 * step * _pace, 0.13 * step * _pace)
	_open_eyes(eyes, _eyes)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		_brows[i].position.y = _brow_rest - brow
		_arms[i].rotation.z = arms * side
		_arms[i].rotation.x = -0.6 * step * side * _pace
		_feet[i].position = _feet_rest[i] + Vector3(0, 0.09 * maxf(cos(_stride * 6.5) * side, 0.0), 0.12 * step * side) * _pace
		_feet[i].rotation.x = -0.5 * maxf(cos(_stride * 6.5) * side, 0.0) * _pace


## Gone in a bang instead of falling over.
func pop() -> void:
	_popped = true


func die() -> float:
	super()
	if _popped:
		_pose.hide()
		return 0.1
	var tween := create_tween()
	_open_eyes(0.08, _eyes)
	# Lets out its air and keels over.
	tween.tween_property(_cap, "scale", Vector3(0.8, 0.45, 0.8), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_pose, "rotation:x", 1.45, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(_pose, "position:y", 0.2, 0.35)
	tween.tween_interval(0.35)
	tween.tween_property(_pose, "scale", Vector3.ONE * 0.01, 0.2)
	return 1.0
