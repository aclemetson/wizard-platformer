class_name StaffSwing
extends AttackCaster
## Every mage's free melee attack. Hits everything in front, a moment after the button.

@export var damage := 1
@export var reach := 2.0
@export_range(0.0, 180.0) var half_angle_degrees := 75.0
@export var push := 5.0
@export var lift := 2.0
## From the button press to the hit.
@export var windup := 0.08

var _windup_left := 0.0
var _swinging := false
var _tween: Tween

@onready var _staff: Node3D = mage.get_node("Visual/Staff")


func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED and _tween:
		_swinging = false
		_tween.kill()
		_staff.rotation = Vector3.ZERO


func _physics_process(delta: float) -> void:
	super(delta)
	if _swinging:
		_windup_left -= delta
		if _windup_left <= 0.0:
			_swinging = false
			_strike()


func _cast() -> void:
	var target := _find_target(mage.global_position + Vector3.UP)
	mage.face(target.global_position - mage.global_position if target else mage.camera_forward())
	_swinging = true
	_windup_left = windup
	if _tween:
		_tween.kill()
	_staff.rotation = Vector3(0.5, 0.0, -0.4)
	_tween = create_tween()
	_tween.tween_property(_staff, "rotation", Vector3(-1.7, 0.0, 0.6), windup + 0.04)
	_tween.tween_property(_staff, "rotation", Vector3.ZERO, 0.2).set_delay(0.05)


func _strike() -> void:
	var facing := mage.facing()
	var hit := false
	for target: Node3D in get_tree().get_nodes_in_group("damageable"):
		var offset := target.global_position - mage.global_position
		if absf(offset.y) > 1.5 or (target is Blob and target.is_charmed()):
			continue
		offset.y = 0.0
		if offset.length() > reach or facing.angle_to(offset) > deg_to_rad(half_angle_degrees):
			continue
		target.take_damage(damage, offset.normalized() * push + Vector3.UP * lift)
		hit = true
	if hit:
		HitPause.play(get_tree())
