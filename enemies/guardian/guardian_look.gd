extends EnemyLook
## A rough stand-in made of simple shapes, to try the fight with. What it shows is what the real
## model will have to show: the coming attack, the knots left, and the heart.

const DOWN := 0.0
const FORWARD := PI / 2.0
const UP := 2.9

var _clang := 0.0
var _gape := 0.0

@onready var guardian: Guardian = get_parent()
@onready var _arms: Array[Node3D] = [$Pose/Model/ArmL, $Pose/Model/ArmR]
@onready var _legs: Array[Node3D] = [$Pose/Model/LegL, $Pose/Model/LegR]
@onready var _plates: Array[Node3D] = [$Pose/Model/PlateL, $Pose/Model/PlateR]
@onready var _knots: Array[Node3D] = [$Pose/Model/Knot0, $Pose/Model/Knot1, $Pose/Model/Knot2]
@onready var _head: Node3D = $Pose/Model/Head
@onready var _dust: CPUParticles3D = $Dust
@onready var _heart: MeshInstance3D = $Pose/Model/Heart
@onready var _heart_glow: StandardMaterial3D = _heart.get_active_material(0)


func _animate(delta: float) -> void:
	_clang = move_toward(_clang, 0.0, delta * 4.0)
	var time := guardian.state_time
	# Arms forward or up, arms out to the sides, leaning back, crouching, turning.
	var reach := DOWN
	var spread := 0.12
	var lean := 0.0
	var drop := 0.03 * sin(_time * 1.8)
	var spin := 0.0
	var gape := 0.0
	var head := 0.1 * sin(_time * 1.1)
	var paw := 0.0
	var fast := 9.0
	match guardian.state:
		&"windup":
			match guardian.attack:
				&"slam":
					reach = UP
					lean = 0.2
				&"sweep":
					spread = 1.5
					spin = -0.7
				&"leap":
					drop = -0.7
					reach = -0.7
				&"charge":
					lean = -0.45
					head = -0.3
					paw = 1.0
				&"lob":
					lean = 0.3
					reach = 0.5
		&"rest":
			match guardian.attack:
				&"slam", &"leap":
					reach = 1.0
					lean = -0.45
					drop = -0.4
					fast = 28.0
				&"sweep":
					spread = 1.5 if time < 0.5 else 0.3
					spin = TAU * minf(time / 0.4, 1.0) - 0.7 * (1.0 - minf(time / 0.4, 1.0))
				&"charge":
					lean = -0.2
					head = 0.3 * sin(_time * 12.0)
		&"leap":
			reach = UP
		&"charge":
			lean = -0.5
			reach = -0.6
			head = -0.3
		&"lob":
			lean = 0.2
			reach = 1.8
		&"tired":
			lean = -0.2
			drop = -0.2 + 0.08 * sin(_time * 5.0)
			gape = 0.5
		&"open":
			lean = -0.12 + 0.05 * sin(_time * 3.0)
			drop = -0.65
			spread = 0.5
			gape = 1.0
			head = 0.3 * sin(_time * 3.0)
		&"rise":
			drop = -0.65 * (1.0 - minf(time / 1.2, 1.0))
			gape = 0.4
			lean = 0.04 * sin(_time * 50.0)
		&"change":
			reach = 2.2
			spread = 0.6
			lean = 0.25 + 0.05 * sin(_time * 50.0)
	var soon := 1.0 - exp(-fast * delta)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, reach, soon)
		_arms[i].rotation.z = lerpf(_arms[i].rotation.z, spread * side, soon)
		_plates[i].position.x = (0.32 + 0.5 * _gape) * side
		_legs[i].rotation.x = 0.5 * sin(_stride * 1.6 + PI * i) * _pace
	if paw > 0.0:
		_legs[0].rotation.x = 0.7 * sin(_time * 13.0)
	_dust.emitting = paw > 0.0 or guardian.state == &"charge"
	_gape = lerpf(_gape, gape, soon)
	_pose.rotation.x = lerpf(_pose.rotation.x, lean, soon)
	_pose.rotation.z = 0.06 * _clang * sin(_time * 70.0) + 0.05 * _sting * sin(_time * 40.0)
	_pose.position.y = lerpf(_pose.position.y, drop, soon)
	_pose.rotation.y = spin if guardian.state == &"rest" else lerp_angle(_pose.rotation.y, spin, soon)
	_head.rotation.x = head
	for i in _knots.size():
		var size := 1.0 + 0.07 * sin(_time * 4.0 + i) if guardian.knots[i] else 0.01
		_knots[i].scale = _knots[i].scale.lerp(Vector3.ONE * size, 1.0 - exp(-10.0 * delta))
	_heart_glow.emission_energy_multiplier = 0.4 + _gape * (2.2 + 1.2 * sin(_time * 7.0))


## A hit bounced off.
func clang() -> void:
	_clang = 1.0


func die() -> float:
	super()
	_dust.emitting = false
	var tween := create_tween()
	for i in 10:
		tween.tween_property(_pose, "rotation:z", 0.1 if i % 2 else -0.1, 0.08)
	tween.tween_property(_pose, "scale", Vector3(1.4, 0.05, 1.4), 0.35).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		var burst: Node3D = guardian.crash_scene.instantiate()
		burst.position = guardian.global_position
		guardian.get_parent().add_child(burst))
	tween.tween_property(_pose, "scale", Vector3.ONE * 0.01, 0.3)
	return 1.7
