class_name Guardian
extends Boss
## The temple's guardian. One kind of magic opens it in each phase, and then anyone can hurt it:
## 1. Fire burns the three knots of vine off it, each from its own side.
## 2. Roots topple it while it scrapes the ground or charges.
## 3. Light clears a way through its ring of blight, then purifies its heart while it is tired.

const BLIGHT := preload("res://enemies/guardian/blight_patch.tscn")
const CLEANSE := preload("res://combat/light/cleanse_burst.tscn")
## Seconds of warning before each attack.
const WINDUPS: Dictionary[StringName, float] = {
	&"slam": 1.0, &"sweep": 0.85, &"leap": 0.8, &"charge": 1.2, &"lob": 0.8,
}
const RESTS: Dictionary[StringName, float] = {
	&"slam": 1.7, &"sweep": 1.0, &"leap": 1.7, &"charge": 1.0, &"lob": 0.4,
}
## It has made up its mind about where to strike after this part of the windup.
const AIMS_FOR := 0.6
const RING_PATCHES := 6
## How long it takes to wake at the start of a fight.
const WAKING := 2.6

## The magic that opens it has just done so.
signal opened

@export var spore_scene: PackedScene
@export var crash_scene: PackedScene
@export var open_time := 6.0

@export_group("Attacks")
@export var near := 4.8
@export var slam_reach := 2.9
@export var slam_radius := 2.3
@export var sweep_radius := 4.3
## Feet higher than this clear a sweep.
@export var sweep_height := 0.8
@export var leap_radius := 3.0
@export var leap_time := 1.0
@export var leap_range := 13.0
## How long someone can keep their distance before it leaps at them.
@export var patience := 2.2
@export var charge_speed := 12.0
@export var charge_time := 1.6
@export var crash_time := 1.8
@export var spores := 3
@export var spore_every := 0.45

@export_group("Heart")
## How long it can be purified after an attack in the last phase.
@export var tired_time := 3.8
@export var ring_radius := 6.4
## Speed it throws everyone back with when it gets up. It doesn't hurt.
@export var shove := 18.0

var attack := &"slam"
## Which knots are left: in front, then behind its left and its right.
var knots: Array[bool] = [false, false, false]

var _spot := Vector3.ZERO
var _heading := Vector3.FORWARD
var _rest_for := 0.0
var _far_for := 0.0
var _near_count := 0
var _charges := 0
var _hit_someone := false
var _thrown := 0
var _burned_at := -1
var _change_from := Vector3.ZERO
var _patches: Array[Corruption] = []

@onready var _mark: MeshInstance3D = $Mark


func _ready() -> void:
	super()
	_mark.hide()
	_wait_left = 1.0
	_close_up.call_deferred()
	if asleep:
		_enter(&"wake")


func _process(_delta: float) -> void:
	if _mark.visible:
		_mark.set_instance_shader_parameter(&"strength", 0.8 + 0.2 * sin(state_time * state_time * 16.0))


func _act(delta: float) -> Vector3:
	match state:
		&"wake":
			if state_time > WAKING:
				_roar()
				_enter(&"move")
		&"windup":
			_wind_up(delta)
		&"leap":
			if state_time < 0.2 or not is_on_floor():
				return _heading
			_burst(crash_scene, 0.2)
			_shake(0.3)
			_hit_circle(global_position, leap_radius, 1.5)
			_rest()
		&"charge":
			return _charge()
		&"lob":
			_lob()
		&"rest":
			if state_time > _rest_for:
				_enter(&"tired" if phase == 3 else &"move")
		&"tired":
			if state_time > tired_time:
				_wait_left = 0.4
				_enter(&"move")
		&"open":
			if state_time > open_time:
				_enter(&"rise")
		&"rise":
			if state_time > 1.2:
				_get_up()
		&"change":
			_go_home()
		_:
			return _stalk(delta)
	return Vector3.ZERO


func _enter(next: StringName) -> void:
	super(next)
	_mark.visible = next == &"windup" and attack in [&"slam", &"sweep", &"leap"]
	if next == &"tired":
		add_to_group("purifiable")
	else:
		remove_from_group("purifiable")


## Between attacks: goes after someone and picks the next one.
func _stalk(delta: float) -> Vector3:
	var target := _target()
	if not target:
		_far_for = 0.0
		var heading := _wander() if phase < 3 else Vector3.ZERO
		_turn_to(heading, delta)
		return heading * speed
	var offset := _offset_to(target.global_position)
	var distance := offset.length()
	_turn_to(offset, delta)
	_far_for = _far_for + delta if distance > near else 0.0
	if _wait_left > 0.0 or facing().angle_to(offset) > 0.6:
		return Vector3.ZERO
	match phase:
		1:
			if distance < near:
				_strike_nearby()
			elif _far_for > patience:
				_prepare(&"leap")
		2:
			# A sweep now and then for those who stay close.
			if distance < near and _charges >= 2:
				_charges = 0
				_prepare(&"sweep")
			else:
				_charges += 1
				_prepare(&"charge")
		3:
			if distance < near:
				_strike_nearby()
			else:
				_prepare(&"lob")
	if state != &"move" or phase == 3 or distance < near * 0.7:
		return Vector3.ZERO
	return offset.normalized() * speed


func _strike_nearby() -> void:
	_near_count += 1
	_prepare(&"slam" if _near_count % 2 else &"sweep")


func _prepare(what: StringName) -> void:
	attack = what
	_far_for = 0.0
	_aim(_target())
	_enter(&"windup")


func _aim(target: Node3D) -> void:
	var radius := 1.0
	match attack:
		&"slam":
			_spot = global_position + facing() * slam_reach
			radius = slam_radius
		&"sweep":
			_spot = global_position
			radius = sweep_radius
		&"leap":
			if target:
				var offset := _offset_to(target.global_position).limit_length(leap_range)
				_spot = global_position + offset
			radius = leap_radius
	_mark.global_position = _spot + Vector3.UP * 0.1
	_mark.scale = Vector3.ONE * radius


func _wind_up(delta: float) -> void:
	var length := WINDUPS[attack]
	if state_time < length * AIMS_FOR:
		var target := _target()
		if target:
			_turn_to(_offset_to(target.global_position), delta, 4.0)
		_aim(target)
	if state_time < length:
		return
	match attack:
		&"slam":
			_burst_at(crash_scene, _spot)
			_shake(0.22)
			_hit_circle(_spot, slam_radius, 1.5)
			_rest()
		&"sweep":
			Sound.at(self, &"swing_heavy", 2.0, 0.7)
			_hit_circle(_spot, sweep_radius, sweep_height)
			_rest()
		&"leap":
			# Kept in _heading, so that it holds its speed through the air.
			_heading = _offset_to(_spot) / leap_time
			velocity = _heading + Vector3.UP * FALL_GRAVITY * leap_time / 2.0
			_enter(&"leap")
		&"charge":
			_heading = facing()
			_hit_someone = false
			velocity = _heading * charge_speed
			_enter(&"charge")
		&"lob":
			_thrown = 0
			_enter(&"lob")


func _rest() -> void:
	_rest_for = RESTS[attack]
	_enter(&"rest")


func _charge() -> Vector3:
	if not _hit_someone:
		_hit_someone = _hit_circle(global_position + _heading * 0.6, girth + 0.6, 1.5)
	if is_on_wall() and get_wall_normal().dot(_heading) < -0.5:
		_burst_at(crash_scene, global_position + _heading * girth)
		_shake(0.35)
		velocity = -_heading * 3.0
		_rest_for = crash_time
		_enter(&"rest")
	elif state_time > charge_time:
		_rest()
	else:
		return _heading * charge_speed
	return Vector3.ZERO


## One at whoever it is after, the others to either side of them.
func _lob() -> void:
	if state_time < _thrown * spore_every:
		return
	var target := _target()
	if target and _thrown < spores:
		var spore: Spore = spore_scene.instantiate()
		var aside := _offset_to(target.global_position).normalized().cross(Vector3.UP)
		spore.from = global_position + Vector3.UP * 3.6
		spore.to = target.global_position + aside * [0.0, 2.2, -2.2][_thrown % 3]
		spore.damage = damage
		get_parent().add_child(spore)
		Sound.at(self, &"puffcap_lob")
	_thrown += 1
	if _thrown > spores:
		_rest()


# What opens it.

## Fire takes the knot on the side it comes from.
func burn() -> void:
	if _dead or state in [&"open", &"rise", &"change", &"wake"]:
		return
	var from := _nearest(get_tree().get_nodes_in_group("mages").filter(
		func(mage: Node) -> bool: return mage.can_process()), INF)
	var side := _side_of(from.global_position) if from else 0
	if not knots[side]:
		return
	knots[side] = false
	_burned_at = Engine.get_physics_frames()
	_visual.catch_fire(side)
	if true not in knots:
		_open_up()


## Which knot faces a point: 0 in front, 1 behind its left, 2 behind its right.
func _side_of(point: Vector3) -> int:
	var angle := facing().signed_angle_to(_offset_to(point), Vector3.UP)
	if absf(angle) < PI / 3.0:
		return 0
	return 1 if angle > 0.0 else 2


func snare(_duration: float) -> void:
	if not _dead and phase == 2 and (state == &"charge" or (state == &"windup" and attack == &"charge")):
		_open_up()


func purify() -> void:
	if not _dead and state == &"tired":
		var burst: Node3D = CLEANSE.instantiate()
		burst.position = global_position + Vector3.UP * 1.5
		get_parent().add_child(burst)
		_open_up()


func _ring_off(knockback: Vector3) -> void:
	# The fire that burned a knot is no wasted hit.
	if _burned_at != Engine.get_physics_frames():
		super(knockback)


func _open_up() -> void:
	velocity = Vector3.ZERO
	_cry("_dizzy")
	_shake(0.25)
	_enter(&"open")
	opened.emit()


# Getting up again.

func _start_phase() -> void:
	_change_from = global_position
	_clear_blight()
	knots.fill(false)
	_enter(&"change")


## Bounds back to the middle for the next phase, over whatever is in the way.
func _go_home() -> void:
	const PAUSE := 0.8
	const FLIGHT := 0.9
	var t := clampf((state_time - PAUSE) / FLIGHT, 0.0, 1.0)
	velocity = Vector3.ZERO
	global_position = _change_from.lerp(_home, t) + Vector3.UP * 4.0 * 4.0 * t * (1.0 - t)
	if t >= 1.0:
		_get_up()


func _get_up() -> void:
	_burst(crash_scene, 0.2)
	_roar()
	for mage: Mage in _mages_near(9.0):
		mage.knock_back(_offset_to(mage.global_position).normalized() * shove + Vector3.UP * 7.0)
	_wait_left = 0.8
	_charges = 0
	_enter(&"move")
	_close_up()


func _mages_near(within: float) -> Array[Node]:
	return get_tree().get_nodes_in_group("mages").filter(func(mage: Mage) -> bool:
		return mage.can_process() and mage.global_position.distance_to(global_position) < within)


## Covers its heart again, the way this phase does it.
func _close_up() -> void:
	if phase == 1:
		knots.fill(true)
	elif phase == 3:
		_grow_blight()


func _grow_blight() -> void:
	_clear_blight()
	for i in RING_PATCHES:
		var patch: BlightPatch = BLIGHT.instantiate()
		var angle := TAU * i / RING_PATCHES
		# Its +Z side, where it throws people, points outwards.
		patch.position = _home + Vector3.BACK.rotated(Vector3.UP, angle) * ring_radius
		patch.rotation.y = angle
		get_parent().add_child(patch)
		_patches.append(patch)


func _clear_blight() -> void:
	for patch in _patches:
		if is_instance_valid(patch):
			patch.purify()
	_patches.clear()


func _roar() -> void:
	_cry("_ready")
	_shake(0.3)


func _shake(amount: float) -> void:
	get_tree().call_group("camera_rigs", "shake", amount, global_position)


## The Rootback's voice, an octave down.
func _cry(what: String) -> void:
	if StringName(voice + what) in Sound.BANK:
		Sound.at(self, voice + what, 4.0, 0.55)


func _burst_at(scene: PackedScene, spot: Vector3) -> void:
	var burst: Node3D = scene.instantiate()
	burst.position = spot + Vector3.UP * 0.2
	get_parent().add_child(burst)


func _die() -> void:
	_mark.hide()
	_shake(0.5)
	_clear_blight()
	super()
