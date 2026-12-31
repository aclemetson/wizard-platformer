extends EnemyLook
## A stone idol with doors in its chest. What can be done about it is always lit in the colour of
## the mage who can do it: embers in the dry vines, a green ring round its feet when roots would
## topple it, golden light from the heart when it can be purified.

const DOWN := 0.0
const UP := 2.9
const BURNING := preload("res://combat/fire/burning.tscn")
const ROOTS_CUE := Color(0.35, 1.0, 0.25)
const LIGHT_CUE := Color(1.0, 0.78, 0.3)
## How long its broken stones lie there before they sink into the ground.
const RUIN_TIME := 7.0

var _clang := 0.0
var _gape := 0.0
var _awake := 1.0
var _embers: Array[CPUParticles3D] = []

@onready var guardian: Guardian = get_parent()
@onready var _body: Node3D = $Pose/Model/Body
@onready var _head: Node3D = $Pose/Model/Body/Head
@onready var _eyes: Node3D = $Pose/Model/Body/Head/Eyes
@onready var _heart: Node3D = $Pose/Model/Body/Heart
@onready var _cracks: Node3D = $Pose/Model/Body/Cracks
@onready var _blight: Node3D = $Pose/Model/Body/Blight
@onready var _arms: Array[Node3D] = [$Pose/Model/Body/ArmL, $Pose/Model/Body/ArmR]
@onready var _legs: Array[Node3D] = [$Pose/Model/LegL, $Pose/Model/LegR]
@onready var _doors: Array[Node3D] = [$Pose/Model/Body/DoorL, $Pose/Model/Body/DoorR]
@onready var _knots: Array[Node3D] = [$Pose/Model/Body/Knot0, $Pose/Model/Body/Knot1, $Pose/Model/Body/Knot2]
@onready var _cue: MeshInstance3D = $Cue
@onready var _cue_look: ShaderMaterial = _cue.mesh.surface_get_material(0)
@onready var _rays: CPUParticles3D = $Rays
@onready var _light: OmniLight3D = $HeartLight
@onready var _dust: CPUParticles3D = $Dust
@onready var _body_rest := _body.position


func _ready() -> void:
	_awake = 0.0 if guardian.asleep else 1.0
	for knot in _knots:
		var embers: CPUParticles3D = $Embers.duplicate()
		knot.add_child(embers)
		_embers.append(embers)
	_cracks.visible = guardian.phase >= 2
	_blight.scale = Vector3.ONE * (1.0 if guardian.phase == 3 else 0.01)


func _animate(delta: float) -> void:
	_clang = move_toward(_clang, 0.0, delta * 4.0)
	var time := guardian.state_time
	# Arms forward or up, arms out to the sides, leaning forward, crouching, turning.
	var reach := DOWN + 0.06 * sin(_time * 1.3)
	var spread := 0.06
	var lean := 0.0
	var drop := 0.03 * sin(_time * 1.8)
	var spin := 0.0
	var gape := 0.0
	var nod := 0.05 * sin(_time * 1.1)
	var paw := 0.0
	var fast := 9.0
	var awake := 1.0
	match guardian.state:
		&"wake":
			awake = smoothstep(0.7, 1.1, time)
			var up := smoothstep(1.2, 2.3, time)
			drop = -0.55 * (1.0 - up)
			lean = 0.45 * (1.0 - up)
			nod = 0.5 * (1.0 - up)
			if up > 0.0 and up < 1.0:
				lean += 0.02 * sin(_time * 50.0)
		&"windup":
			match guardian.attack:
				&"slam":
					reach = UP
					lean = -0.22
				&"sweep":
					spread = 1.35
					spin = -0.7
				&"leap":
					drop = -0.55
					reach = -0.7
					lean = 0.25
				&"charge":
					lean = 0.5
					nod = -0.35
					reach = -0.4
					paw = 1.0
				&"lob":
					lean = -0.3
					reach = 0.5
		&"rest":
			match guardian.attack:
				&"slam", &"leap":
					reach = 0.75
					lean = 0.5
					drop = -0.4
					fast = 28.0
				&"sweep":
					var round_ := minf(time / 0.4, 1.0)
					spread = 1.35 if time < 0.5 else 0.3
					spin = TAU * round_ - 0.7 * (1.0 - round_)
				&"charge":
					lean = 0.2
					nod = 0.3 * sin(_time * 12.0)
		&"leap":
			reach = UP
		&"charge":
			lean = 0.55
			reach = -0.8
			nod = -0.35
		&"lob":
			lean = -0.15
			reach = 1.8
		&"tired":
			lean = 0.28 + 0.05 * sin(_time * 5.0)
			drop = -0.2 + 0.06 * sin(_time * 5.0)
			gape = 0.35
			nod = 0.3
		&"open":
			lean = 0.18 + 0.05 * sin(_time * 3.0)
			drop = -0.6
			spread = 0.35
			gape = 1.0
			nod = 0.35 + 0.15 * sin(_time * 3.0)
		&"rise":
			drop = -0.6 * (1.0 - minf(time / 1.2, 1.0))
			gape = 0.2
			lean = 0.04 * sin(_time * 50.0)
		&"change":
			reach = 2.2
			spread = 0.5
			lean = -0.25 + 0.05 * sin(_time * 50.0)
	var soon := 1.0 - exp(-fast * delta)
	for i in 2:
		# The model faces the other way, so its left is on +X.
		var side := 1.0 if i == 0 else -1.0
		var walk := 0.25 * sin(_stride * 1.6 + PI * i) * _pace if guardian.state == &"move" else 0.0
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, -reach + walk, soon)
		_arms[i].rotation.z = lerpf(_arms[i].rotation.z, spread * side, soon)
		_doors[i].rotation.y = 2.0 * _gape * side
		_legs[i].rotation.x = -0.45 * sin(_stride * 1.6 + PI * i) * _pace
	if paw > 0.0:
		_legs[0].rotation.x = 0.6 * sin(_time * 13.0)
	_dust.emitting = paw > 0.0 or guardian.state == &"charge"
	_gape = lerpf(_gape, gape, soon)
	_awake = awake
	_eyes.scale = Vector3(1.0, 0.02 if _blink_left < 0.0 else maxf(_awake, 0.02), 1.0)
	_body.rotation.x = lerpf(_body.rotation.x, lean, soon)
	_body.position = _body_rest + Vector3.UP * lerpf(_body.position.y - _body_rest.y, drop, soon)
	_head.rotation.x = lerpf(_head.rotation.x, nod, soon)
	_pose.rotation.z = 0.04 * _clang * sin(_time * 70.0) + 0.05 * _sting * sin(_time * 40.0) + 0.05 * _pace * sin(_stride * 1.6)
	_pose.rotation.y = spin if guardian.state == &"rest" else lerp_angle(_pose.rotation.y, spin, soon)
	_show_cues(delta)


func _show_cues(delta: float) -> void:
	for i in _knots.size():
		var here := guardian.knots[i]
		var size := 1.0 + 0.03 * sin(_time * 4.0 + i) if here else 0.01
		_knots[i].scale = _knots[i].scale.lerp(Vector3.ONE * size, 1.0 - exp(-7.0 * delta))
		_knots[i].visible = _knots[i].scale.x > 0.05
		_embers[i].emitting = here
	var beat := 0.5 + 0.5 * sin(_time * 7.0)
	_heart.scale = Vector3.ONE * (0.92 + 0.14 * beat)
	_light.light_energy = _gape * (1.6 + 1.4 * beat)
	var tired := guardian.state == &"tired"
	_light.light_color = LIGHT_CUE if tired else Color(1.0, 0.3, 0.6)
	_rays.emitting = tired
	var can_trip := guardian.phase == 2 and (guardian.state == &"charge" or (guardian.state == &"windup" and guardian.attack == &"charge"))
	_cue.visible = can_trip or tired
	if _cue.visible:
		_cue_look.set_shader_parameter(&"tint", ROOTS_CUE if can_trip else LIGHT_CUE)
		_cue.set_instance_shader_parameter(&"strength", 0.65 + 0.35 * beat)
		_cue.rotation.y += delta * 1.2
	_cracks.visible = guardian.phase >= 2 and guardian.state != &"wake"
	var grown := 1.0 if guardian.phase == 3 else 0.01
	_blight.scale = _blight.scale.lerp(Vector3.ONE * grown, 1.0 - exp(-2.5 * delta))
	_blight.visible = _blight.scale.x > 0.05


## A knot goes up in flames.
func catch_fire(knot: int) -> void:
	var fire: Burst = BURNING.instantiate()
	add_child(fire)
	fire.global_position = _knots[knot].global_position - Vector3.UP * 0.3
	fire.fill(Vector3(0.7, 0.5, 0.7), 0.6)


## A hit bounced off.
func clang() -> void:
	_clang = 1.0


## The light goes out and it falls to pieces.
func die() -> float:
	super()
	_dust.emitting = false
	_rays.emitting = false
	_cue.hide()
	for embers in _embers:
		embers.emitting = false
	_blight.hide()
	_cracks.show()
	var tween := create_tween()
	for i in 14:
		tween.tween_property(_pose, "rotation:z", 0.05 if i % 2 else -0.05, 0.07)
	tween.tween_property(_heart, "scale", Vector3.ONE * 2.2, 0.15)
	tween.tween_callback(_fall_apart)
	tween.tween_interval(RUIN_TIME)
	tween.tween_property(_pose, "position:y", -3.0, 2.0).set_ease(Tween.EASE_IN)
	return RUIN_TIME + 3.4


func _fall_apart() -> void:
	guardian._burst(guardian.crash_scene, 0.5)
	guardian._burst(Enemy.STRAY_BURST, 2.0)
	guardian._shake(0.6)
	_heart.hide()
	_cracks.hide()
	_eyes.hide()
	_light.light_energy = 0.0
	# Where each piece ends up, seen from its feet, and how it lies.
	var falls: Array = [
		[_body, Vector3(0.0, -0.05, 0.1), Vector3(-0.25, 0.1, 0.12)],
		[_head, Vector3(0.5, 0.45, 2.1), Vector3(0.7, 0.5, 0.5)],
		[_arms[0], Vector3(2.3, 0.75, 0.6), Vector3(-1.4, 0.5, 0.3)],
		[_arms[1], Vector3(-2.4, 0.75, 0.2), Vector3(-1.5, -0.7, -0.2)],
		[_doors[0], Vector3(1.3, 0.15, 2.5), Vector3(1.5, 0.3, 0.0)],
		[_doors[1], Vector3(-1.2, 0.15, 2.2), Vector3(1.5, -0.6, 0.0)],
		[_legs[0], Vector3(1.2, 0.5, -0.9), Vector3(1.3, 0.4, 0.0)],
		[_legs[1], Vector3(-1.1, 0.5, -1.0), Vector3(1.4, -0.3, 0.0)],
	]
	for fall in falls:
		var piece: Node3D = fall[0]
		piece.reparent(_model)
		var tween := create_tween().set_parallel()
		var time := randf_range(0.4, 0.6)
		tween.tween_property(piece, "position:x", fall[1].x, time)
		tween.tween_property(piece, "position:z", fall[1].z, time)
		tween.tween_property(piece, "position:y", fall[1].y, time).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tween.tween_property(piece, "rotation", fall[2], time).set_ease(Tween.EASE_OUT)
