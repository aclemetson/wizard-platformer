class_name AttackCaster
extends Node
## Shared by staff swings and specials: button, cooldown, mana, early presses and aim assist.
## Each attack overrides _cast().

@export var mage: Mage
## The input that sets it off.
@export var action: StringName = &"special"
## The animation it plays.
@export var move: StringName = &"cast"
## The sound of letting go of it, if what it makes has none of its own.
@export var sound: StringName
@export var cooldown := 0.35
@export var mana_cost := 20.0
## A press this long before the cooldown ends still counts.
@export var buffer_time := 0.15

@export_group("Aim assist")
## Groups worth aiming at.
@export var assist_groups: Array[StringName] = [&"damageable"]
@export var assist_range := 16.0
## Widest sideways angle from the camera's heading that still counts as aiming at a target.
@export_range(0.0, 90.0) var assist_angle_degrees := 15.0
## Targets further above or below than this aren't assisted, so ledges have to be climbed.
@export var assist_height := 2.5

var _cooldown_left := 0.0
var _buffer_left := 0.0


func _notification(what: int) -> void:
	# Switched out: don't let a remembered press fire on the way back in.
	if what == NOTIFICATION_DISABLED:
		_buffer_left = 0.0


func _physics_process(delta: float) -> void:
	_cooldown_left -= delta
	if _buffer_left > 0.0 and _cooldown_left <= 0.0 and mage.is_active and not mage.is_dodging():
		_buffer_left = 0.0
		if mage.mana.spend(_price()):
			_cooldown_left = cooldown
			_cast()
			Sound.at(mage, sound)
			mage.acted.emit(move)
	_buffer_left -= delta


# Unhandled, so the click that recaptures the mouse doesn't also attack.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(action) and mage.is_active:
		_buffer_left = buffer_time


func _cast() -> void:
	pass


func _price() -> float:
	return mana_cost


## The target best lined up with the camera, or null.
func _find_target(from: Vector3) -> Node3D:
	var heading := mage.camera_forward()
	var best: Node3D = null
	var best_angle := deg_to_rad(assist_angle_degrees)
	for group in assist_groups:
		for target: Node3D in get_tree().get_nodes_in_group(group):
			var offset := _aim_point(target) - from
			var flat := Vector3(offset.x, 0.0, offset.z)
			if flat.is_zero_approx() or offset.length() - Enemy.girth_of(target) > assist_range or absf(offset.y) > assist_height:
				continue
			var angle := heading.angle_to(flat)
			if angle < best_angle:
				best_angle = angle
				best = target
	return best


func _aim_point(target: Node3D) -> Vector3:
	var marker: Node3D = target.get_node_or_null("AimPoint")
	return (marker if marker else target).global_position
