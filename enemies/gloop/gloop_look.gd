extends EnemyLook
## Everything about a Gloop is one bouncy squash, plus a core that lags behind.

const SPLAT := preload("res://enemies/effects/jelly_burst.tscn")
const CHARMED := Color(1.0, 0.62, 1.5)

var _core_drift := Vector3.ZERO
var _last_velocity := Vector3.ZERO
var _hops := 0

@onready var _jelly: MeshInstance3D = $Pose/Model/Jelly
@onready var _core: Node3D = $Pose/Model/Core
@onready var _bubbles: Node3D = $Pose/Model/Bubbles
@onready var _mouth: Node3D = $Pose/Model/Mouth
@onready var _eyes: Array[Node3D] = [$Pose/Model/EyeL, $Pose/Model/EyeR]
@onready var _core_rest := _core.position


func _animate(delta: float) -> void:
	var goal := 1.0 + 0.035 * sin(_time * 2.6)
	var eyes := 1.0
	var mouth := 1.0
	var lean := 0.0
	var glow := 1.0
	var height := 0.0
	match enemy.state:
		&"windup":
			goal = 0.6
			eyes = 0.55
			glow = 1.0 + 4.0 * enemy.state_time
			_pose.position.x = 0.012 * sin(_time * 70.0)
		&"leap":
			goal = 1.2
			lean = -0.5
			eyes = 1.25
			mouth = 3.4
		&"rest":
			eyes = 0.8
		_:
			# One hop per metre and a bit: up through the middle, flat on the ground.
			var hop := absf(sin(_stride * 2.4))
			height = 0.26 * hop * _pace
			var hops := int(_stride * 2.4 / PI)
			if hops != _hops and _pace > 0.3:
				Sound.at(enemy, &"gloop_hop")
			_hops = hops
			goal += (0.3 * hop - 0.17) * _pace
	if _sting > 0.0:
		eyes = 0.3
	_squash(goal, delta)
	_pose.position.y = height
	_pose.rotation.x = lerp_angle(_pose.rotation.x, lean, 1.0 - exp(-14.0 * delta))
	_pose.rotation.z = 0.3 * _sting * sin(_time * 34.0)
	_open_eyes(eyes, _eyes)
	_mouth.scale = _mouth.scale.lerp(Vector3(lerpf(1.0, 1.3, mouth / 4.0), mouth, 1.0), 1.0 - exp(-18.0 * delta))

	# The glow inside is late for everything.
	var jolt := (enemy.velocity - _last_velocity).limit_length(6.0)
	_last_velocity = enemy.velocity
	_core_drift = (_core_drift - _model.global_basis.inverse() * jolt * 0.02).limit_length(0.13)
	_core_drift = _core_drift.lerp(Vector3.ZERO, 1.0 - exp(-5.0 * delta))
	_core.position = _core_rest + _core_drift + Vector3(0, 0.02 * sin(_time * 2.0), 0)
	_core.rotation = Vector3(_time * 0.7, _time * 1.1, 0)
	_core.scale = Vector3.ONE * (0.9 + 0.1 * glow + 0.06 * sin(_time * 5.0))
	_bubbles.rotation.y = 0.5 * sin(_time * 0.6)
	_bubbles.position.y = 0.4 + 0.03 * sin(_time * 1.7) + _core_drift.y
	_jelly.set_instance_shader_parameter(&"glow", glow)


func hurt() -> void:
	super()
	_spring_speed -= 7.0


func charmed(on: bool) -> void:
	_jelly.set_instance_shader_parameter(&"tint", CHARMED if on else Color.WHITE)


func die() -> float:
	super()
	add_child(SPLAT.instantiate())
	_core.hide()
	var tween := create_tween()
	tween.tween_property(_pose, "scale", Vector3(1.7, 0.07, 1.7), 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(_pose, "position:y", 0.0, 0.1)
	tween.tween_property(_pose, "scale", Vector3(1.2, 0.01, 1.2), 0.45).set_ease(Tween.EASE_IN)
	tween.tween_callback(_pose.hide)
	return 1.3
