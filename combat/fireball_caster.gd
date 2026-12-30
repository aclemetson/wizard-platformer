class_name FireballCaster
extends Node
## Throws a fireball where the camera points, bending toward a target near that line.

const TARGET_GROUPS: Array[StringName] = [&"damageable", &"burnable"]

@export var mage: Mage
@export var fireball_scene: PackedScene
@export var cooldown := 0.35
@export var mana_cost := 20.0
## A press this long before the cooldown ends still counts.
@export var buffer_time := 0.15
## Where the fireball appears: height above the feet and distance in front.
@export var muzzle_height := 1.0
@export var muzzle_distance := 0.6

@export_group("Aim assist")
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
	if _buffer_left > 0.0 and _cooldown_left <= 0.0 and mage.is_active:
		_buffer_left = 0.0
		if mage.mana.spend(mana_cost):
			_cast()
	_buffer_left -= delta


# Unhandled, so the click that recaptures the mouse doesn't also throw a fireball.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack") and mage.is_active:
		_buffer_left = buffer_time


func _cast() -> void:
	_cooldown_left = cooldown
	var chest := mage.global_position + Vector3.UP * muzzle_height
	var heading := mage.camera_forward()
	var direction := _assisted(chest, heading)
	mage.face(direction)

	var fireball: Fireball = fireball_scene.instantiate()
	fireball.direction = direction
	fireball.position = chest + direction * muzzle_distance
	mage.get_parent().add_child(fireball)


## Direction to the best-lined-up target, or the plain heading if there is none.
func _assisted(from: Vector3, heading: Vector3) -> Vector3:
	var best := heading
	var best_angle := deg_to_rad(assist_angle_degrees)
	for group in TARGET_GROUPS:
		for target: Node3D in get_tree().get_nodes_in_group(group):
			var aim_point: Node3D = target.get_node_or_null("AimPoint")
			var offset := (aim_point if aim_point else target).global_position - from
			var flat := Vector3(offset.x, 0.0, offset.z)
			if flat.is_zero_approx() or offset.length() > assist_range or absf(offset.y) > assist_height:
				continue
			var angle := heading.angle_to(flat)
			if angle < best_angle:
				best_angle = angle
				best = offset.normalized()
	return best
