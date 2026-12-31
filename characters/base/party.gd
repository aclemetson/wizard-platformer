class_name Party
extends Node3D
## Holds the playable mages as children. One is in the world at a time; switching swaps in
## the next one on the spot, in child order. They share one health bar.

signal switched(mage: Mage)
signal health_changed(health: int)
## Health ran out.
signal defeated

@export var camera_rig: CameraRig
@export var max_health := 5
## Seconds after a hit when nothing else can hurt.
@export var safe_time := 1.2

var active: Mage
var mages: Array[Mage] = []

var _safe_left := 0.0
var _stir := 0.0

@onready var health := max_health


func _ready() -> void:
	for child in get_children():
		if child is Mage:
			mages.append(child)
			child.leave_play()
			child.hit.connect(_on_hit)
			child.healed.connect(_on_healed)
	active = mages[0]
	active.enter_play()
	camera_rig.target = active


func _physics_process(delta: float) -> void:
	if _safe_left > 0.0:
		_safe_left -= delta
		active.visual.visible = _safe_left <= 0.0 or fmod(_safe_left, 0.2) < 0.12


## Tells the plants where the mage is, so they give way. See foliage.gdshaderinc.
func _process(delta: float) -> void:
	var walking := Vector2(active.velocity.x, active.velocity.z).length()
	_stir = move_toward(_stir, clampf(walking / 5.0, 0.0, 1.0), delta * 4.0)
	var at := active.global_position
	RenderingServer.global_shader_parameter_set("mage_in_plants", Vector4(at.x, at.y, at.z, _stir))


func _unhandled_input(event: InputEvent) -> void:
	# The mage wheel handles switch_character, since it has to tell a tap from a hold.
	if event.is_action_pressed("switch_previous"):
		switch_to(mages[mages.find(active) - 1])
	else:
		for i in mages.size():
			if event.is_action_pressed("mage_%d" % (i + 1)):
				switch_to(mages[i])


func switch_to_next() -> void:
	switch_to(mages[(mages.find(active) + 1) % mages.size()])


func switch_to(mage: Mage) -> void:
	if mage != active:
		_swap_in(mage)
		Sound.at(active, &"switch_mage")


func _swap_in(mage: Mage) -> void:
	var previous := active
	active = mage
	active.enter_play()
	active.copy_motion(previous)
	previous.leave_play()
	previous.visual.show()
	camera_rig.target = active
	switched.emit(active)


## Starts with this mage, if there is one by that name.
func bring_in(who: String) -> void:
	var mage := get_node_or_null(NodePath(who)) as Mage if who else null
	if mage and mage != active:
		_swap_in(mage)


func restore_health() -> void:
	health = max_health
	health_changed.emit(health)


func _on_healed(amount: int) -> void:
	if health < max_health:
		Sound.at(active, &"heal")
	health = mini(health + amount, max_health)
	health_changed.emit(health)


func _on_hit(amount: int, knockback: Vector3) -> void:
	if _safe_left > 0.0 or active.is_untouchable():
		return
	if is_instance_valid(active.guard) and active.guard.absorb():
		return
	_safe_left = safe_time
	health = maxi(health - amount, 0)
	health_changed.emit(health)
	HitPause.play(get_tree())
	Sound.at(active, &"hurt")
	if health == 0:
		Sound.ui(&"defeat")
		defeated.emit()
	else:
		active.knock_back(knockback)
