class_name StaffSwing
extends AttackCaster
## Every mage's free melee attack: a combo that moves on one step per button press.
## Stop pressing and it ends there; the next press starts again from the first step.

const PULLS_UNTIL := 1.3

@export var combo: Array[SwingStep] = []
## How long after a swing's cooldown the next press still continues the combo.
@export var combo_window := 0.35

## The step being swung, or the last one that was.
var step_index := -1

var _step: SwingStep
var _combo_left := 0.0
var _windup_left := 0.0
var _swinging := false
var _tween: Tween

@onready var _staff: Node3D = mage.get_node("Visual/Staff")
@onready var _trail: StaffTrail = mage.get_node("StaffTrail")


func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED:
		_swinging = false
		_combo_left = 0.0
		if _tween:
			_tween.kill()
			_staff.rotation = Vector3.ZERO


func _physics_process(delta: float) -> void:
	_combo_left -= delta
	super(delta)
	if _swinging:
		_windup_left -= delta
		if _windup_left <= 0.0:
			_swinging = false
			_strike()


func _cast() -> void:
	step_index = (step_index + 1) % combo.size() if _combo_left > 0.0 else 0
	_step = combo[step_index]
	move = _step.move
	_cooldown_left = _step.cooldown
	_combo_left = _step.cooldown + combo_window

	var target := _find_target(mage.global_position + Vector3.UP)
	mage.face(target.global_position - mage.global_position if target else mage.camera_forward())
	if target and mage.is_grounded():
		mage.velocity += mage.facing() * _step.lunge
	_swinging = true
	_windup_left = _step.windup
	_trail.sweep(0.05 if _step.whirl else _step.windup, _step.whirl if _step.whirl else 0.14)
	mage.whirl(_step.whirl)
	Sound.at(mage, &"swing_heavy" if _step.damage > 1 or _step.whirl else &"swing")
	if _tween:
		_tween.kill()
	_staff.rotation = _step.staff_from
	_tween = create_tween()
	_tween.tween_property(_staff, "rotation", _step.staff_to, _step.windup + 0.05).set_ease(
		Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_tween.tween_property(_staff, "rotation", Vector3.ZERO, 0.2).set_delay(_step.cooldown * 0.6)


func _strike() -> void:
	var facing := mage.facing()
	var hit := false
	for target: Node3D in get_tree().get_nodes_in_group("damageable"):
		var offset := target.global_position - mage.global_position
		if absf(offset.y) > 1.5 or (target is Enemy and target.is_charmed()):
			continue
		offset.y = 0.0
		if offset.length() - Enemy.girth_of(target) > _step.reach or facing.angle_to(offset) > deg_to_rad(_step.half_angle_degrees):
			continue
		# Nothing is pulled closer than arm's length.
		var push := _step.push if _step.push > 0.0 or offset.length() > PULLS_UNTIL else 0.0
		target.take_damage(_step.damage, offset.normalized() * push + Vector3.UP * _step.lift)
		hit = true
	if hit:
		Sound.at(mage, &"hit_heavy" if _step.damage > 1 else &"hit")
		HitPause.play(get_tree(), _step.hit_pause)
