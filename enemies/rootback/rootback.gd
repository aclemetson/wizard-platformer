class_name Rootback
extends Enemy
## A beetle in a stone shell. Lowers its head, scrapes the ground, then charges in a straight line.
## Hits from the front bounce off until it is dizzy, which it is after every charge, and for longer
## if it ran into a wall or Thicket's roots. Too stubborn to be charmed.

@export var charge_range := 9.0
@export var windup_time := 1.0
@export var charge_speed := 12.0
@export var charge_time := 1.0
@export var dizzy_time := 1.5
@export var crash_dizzy_time := 2.8
@export var crash_scene: PackedScene
@export var clang_scene: PackedScene

var _heading := Vector3.FORWARD
var _dizzy_for := 0.0
var _hit_someone := false

@onready var _reach: Area3D = $Reach


func _act(delta: float) -> Vector3:
	match state:
		&"windup":
			var target := _target()
			# Follows its target at first, then it has made up its mind.
			if target and state_time < windup_time * 0.65:
				_turn_to(_offset_to(target.global_position), delta, 5.0)
			if state_time < windup_time:
				return Vector3.ZERO
			_heading = facing()
			_hit_someone = false
			_enter(&"charge")
			velocity = _heading * charge_speed
			return velocity
		&"charge":
			return _charge()
		&"dizzy":
			if state_time > _dizzy_for:
				_wait_left = 0.8
				_enter(&"move")
			return Vector3.ZERO
	var target := _target()
	if not target:
		var heading := _wander()
		_turn_to(heading, delta)
		return heading * speed
	var offset := _offset_to(target.global_position)
	_turn_to(offset, delta)
	if _wait_left <= 0.0 and offset.length() < charge_range and facing().angle_to(offset) < 0.25:
		_enter(&"windup")
		return Vector3.ZERO
	return offset.normalized() * speed if offset.length() > 3.0 else Vector3.ZERO


func _charge() -> Vector3:
	if not _hit_someone:
		_hit_someone = _strike(_reach)
	if is_on_wall() and get_wall_normal().dot(_heading) < -0.5:
		_burst(crash_scene, 0.3)
		for i in get_slide_collision_count():
			var wall := get_slide_collision(i).get_collider()
			if wall is CrackedWall:
				wall.smash(_heading)
		velocity = -_heading * 3.0
		_get_dizzy(crash_dizzy_time)
	elif state_time > charge_time or not _ground_ahead(_heading, 1.2):
		_get_dizzy(dizzy_time)
	else:
		return _heading * charge_speed
	return Vector3.ZERO


func _get_dizzy(seconds: float) -> void:
	_dizzy_for = seconds
	_enter(&"dizzy")


func take_damage(amount: int, knockback := Vector3.ZERO) -> void:
	var from_front := Vector3(knockback.x, 0.0, knockback.z).normalized().dot(facing()) < -0.35
	if not from_front or state == &"dizzy":
		super(amount, knockback * 0.35)
		return
	if _dead:
		return
	if amount > 0:
		_visual.clang()
		_burst(clang_scene, 0.55)
	elif state != &"charge":
		velocity = knockback * 0.35


func snare(duration: float) -> void:
	var was_charging := state in [&"charge", &"windup"]
	super(duration)
	if was_charging:
		_get_dizzy(maxf(duration, crash_dizzy_time))


# Too heavy to lose its place over a hit.
func _interrupt() -> void:
	pass
