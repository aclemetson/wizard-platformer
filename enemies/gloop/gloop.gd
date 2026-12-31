class_name Gloop
extends Enemy
## A jelly with stray magic caught inside. Hops after whoever is near, squashes down, then leaps.
## Only the leap hurts.

@export var leap_range := 2.8
@export var windup_time := 0.5
@export var leap_speed := 8.5
@export var leap_time := 0.4
@export var rest_time := 0.55

var _heading := Vector3.FORWARD

@onready var _reach: Area3D = $Reach


func _act(delta: float) -> Vector3:
	match state:
		&"windup":
			var target := _target()
			if target and state_time < windup_time * 0.7:
				_turn_to(_offset_to(target.global_position), delta)
			if state_time < windup_time:
				return Vector3.ZERO
			_heading = facing()
			velocity = _heading * leap_speed + Vector3.UP * 4.5
			_enter(&"leap")
			return _heading * leap_speed
		&"leap":
			if state_time > leap_time or _strike(_reach):
				_wait_left = rest_time + 0.4
				_enter(&"rest")
			return _heading * leap_speed
		&"rest":
			if state_time > rest_time:
				_enter(&"move")
			return Vector3.ZERO
	return _chase(delta)


func _chase(delta: float) -> Vector3:
	var target := _target()
	var heading := _wander()
	if target:
		var offset := _offset_to(target.global_position)
		heading = offset.normalized()
		if offset.length() < leap_range:
			if _wait_left <= 0.0 and is_on_floor():
				_enter(&"windup")
			if offset.length() < leap_range * 0.6:
				heading = Vector3.ZERO
	_turn_to(heading, delta)
	return heading * speed
