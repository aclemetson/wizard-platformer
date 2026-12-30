class_name Dodge
extends Node
## The quick, free move every mage has for getting out of the way: towards where the stick points,
## or a hop back if it is let go. Same reach and timing for all; only the look differs.

@export var mage: Mage
@export var distance := 3.2
@export var duration := 0.4
## Nothing hurts during this much of it.
@export var safe_time := 0.3
@export var cooldown := 0.3
@export var buffer_time := 0.12
## Kicked up where it starts.
@export var burst_scene: PackedScene

var _cooldown_left := 0.0
var _buffer_left := 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED:
		_buffer_left = 0.0


func _physics_process(delta: float) -> void:
	_cooldown_left -= delta
	_buffer_left -= delta
	if mage.is_active and Input.is_action_just_pressed("dodge"):
		_buffer_left = buffer_time
	# Only from the ground, so it can't stretch a jump.
	if _buffer_left <= 0.0 or _cooldown_left > 0.0 or not mage.is_grounded() \
			or mage.is_dashing() or mage.is_staggered():
		return
	_buffer_left = 0.0
	_cooldown_left = duration + cooldown
	var heading := mage.input_direction()
	if heading.is_zero_approx():
		mage.dodge(-mage.facing(), distance * 0.8, duration, safe_time)
		mage.acted.emit(&"backstep")
	else:
		mage.face(heading)
		mage.dodge(heading.normalized(), distance, duration, safe_time)
		mage.acted.emit(&"dodge")
	var burst: Node3D = burst_scene.instantiate()
	burst.position = mage.position
	mage.get_parent().add_child(burst)
