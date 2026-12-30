extends EnemyLook
## Six legs, a heavy shell and a head that says what comes next.

var _head_tilt := 0.0
var _clang := 0.0

@onready var _body: Node3D = $Pose/Model/Body
@onready var _shell: Node3D = $Pose/Model/Body/Shell
@onready var _head: Node3D = $Pose/Model/Body/Head
@onready var _stars: Node3D = $Pose/Stars
@onready var _dust: CPUParticles3D = $Dust
@onready var _eyes: Array[Node3D] = [$Pose/Model/Body/Head/EyeL, $Pose/Model/Body/Head/EyeR]
@onready var _brows: Array[Node3D] = [$Pose/Model/Body/Head/BrowL, $Pose/Model/Body/Head/BrowR]
@onready var _brow_rest := _brows[0].position.y
@onready var _body_rest := _body.position
@onready var _legs: Array[Node3D] = [
	$Pose/Model/LegFL, $Pose/Model/LegMR, $Pose/Model/LegBL, $Pose/Model/LegFR, $Pose/Model/LegML, $Pose/Model/LegBR]


func _animate(delta: float) -> void:
	_clang = move_toward(_clang, 0.0, delta * 4.0)
	var dizzy := enemy.state == &"dizzy"
	var tilt := 0.05 * sin(_time * 1.6)
	var turn := 0.14 * sin(_time * 0.7) * (1.0 - _pace)
	var roll := 0.0
	var lean := 0.0
	var drop := 0.02 * sin(_time * 2.1)
	var eyes := 0.85
	var brow := 0.0
	var scrape := 0.0
	match enemy.state:
		&"windup":
			tilt = 0.5
			lean = 0.12
			drop = -0.05
			eyes = 0.5
			brow = 0.018
			scrape = 1.0
		&"charge":
			tilt = 0.38
			lean = 0.1
			drop = -0.03 + 0.03 * absf(sin(_time * 26.0))
			eyes = 0.45
			brow = 0.018
		&"dizzy":
			tilt = 0.16 * sin(_time * 3.4)
			turn = 0.4 * cos(_time * 3.4)
			roll = 0.09 * sin(_time * 2.6)
			lean = 0.05 * cos(_time * 2.6)
			drop = -0.08
			eyes = 0.35
			brow = -0.02
	if _sting > 0.0:
		eyes = 1.3
	var ease_in := 1.0 - exp(-12.0 * delta)
	_head_tilt = lerpf(_head_tilt, tilt + 0.5 * _clang, ease_in)
	_head.rotation = Vector3(_head_tilt, lerp_angle(_head.rotation.y, turn, ease_in), 0.0)
	_body.rotation.x = lerp_angle(_body.rotation.x, lean - 0.12 * _clang, ease_in)
	_body.rotation.z = lerp_angle(_body.rotation.z, roll + 0.05 * _pace * sin(_stride * 5.0), ease_in)
	_body.position = _body.position.lerp(_body_rest + Vector3(0, drop, -0.1 * _clang), ease_in)
	_shell.rotation.z = 0.04 * _clang * sin(_time * 80.0) + 0.12 * _sting * sin(_time * 40.0)
	_open_eyes(eyes, _eyes)
	for brow_node in _brows:
		brow_node.position.y = _brow_rest - brow

	# Two sets of three legs take turns.
	for i in 6:
		var phase := _stride * 5.0 + (0.0 if i < 3 else PI)
		var side := 1.0 if _legs[i].position.x > 0.0 else -1.0
		var swing := 0.42 * sin(phase) * minf(_pace, 1.0)
		var lift := 0.32 * maxf(cos(phase), 0.0) * minf(_pace, 1.0)
		if scrape > 0.0 and _legs[i] == _legs[0]:
			# One front foot rakes the ground.
			swing = 0.55 * sin(_time * 15.0)
			lift = 0.3 * maxf(cos(_time * 15.0), 0.0)
		_legs[i].rotation = Vector3(0.0, -swing * side, lift * side)

	_stars.visible = dizzy
	_stars.rotation.y += 4.5 * delta
	_dust.emitting = enemy.state == &"charge" or (scrape > 0.0 and enemy.state_time > 0.15)


## A hit rang off the shell.
func clang() -> void:
	_clang = 1.0


func die() -> float:
	super()
	_stars.hide()
	_dust.emitting = false
	_open_eyes(0.08, _eyes)
	# Over it goes, legs in the air.
	var tween := create_tween()
	tween.tween_property(_pose, "position:y", 1.3, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(_pose, "rotation:z", PI, 0.4)
	tween.parallel().tween_property(_pose, "position:y", 0.72, 0.2).set_delay(0.2).set_ease(Tween.EASE_IN)
	for leg in _legs:
		var side := 1.0 if leg.position.x > 0.0 else -1.0
		tween.parallel().tween_property(leg, "rotation:z", 0.9 * side, 0.3).set_delay(0.25)
	tween.tween_interval(0.45)
	tween.tween_property(_pose, "scale", Vector3.ONE * 0.01, 0.2)
	return 1.2
