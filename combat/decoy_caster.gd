class_name DecoyCaster
extends Node
## First press stops time and hands the player a decoy to walk, up to so many steps. A second press,
## or the last step, leaves it there and time goes on. Over a gap it can't be left: it goes back to
## the last ground it crossed. After that a press swaps places with it, for free.

@export var mage: Mage
@export var decoy_scene: PackedScene
@export var view_scene: PackedScene
@export var mana_cost := 30.0
## How far it can walk: one step is a metre.
@export var steps := 13
@export var walk_speed := 7.0
## How long the decoy lingers where the mage was after a swap.
@export var stand_in_time := 3.0
## After the last step a press is ignored this long: it was probably meant to leave the decoy there.
@export var pause_before_swap := 0.35

var is_walking := false

var _decoy: Decoy
var _view: ProjectionView
var _left := 0.0
var _wait_left := 0.0


func _exit_tree() -> void:
	if is_walking: # The level is going away.
		is_walking = false
		get_tree().paused = false


func _physics_process(delta: float) -> void:
	_wait_left -= delta
	if not is_walking or PauseMenu.is_any_open:
		return
	var steps_before := ceili(_left)
	_left -= _decoy.walk(mage.input_direction() * walk_speed, _left, delta)
	if _left < 0.01:
		_left = 0.0
	if ceili(_left) != steps_before:
		Sound.ui(&"ui_move")
	_view.show_state(_left, _decoy)
	if _left == 0.0:
		_wait_left = pause_before_swap
		_leave_it()


func _unhandled_input(event: InputEvent) -> void:
	if is_walking:
		if event.is_action_pressed("ability"):
			_leave_it()
		elif event.is_action_pressed("special"):
			_call_off()
		else:
			return
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ability") and mage.is_active and _wait_left <= 0.0:
		if is_instance_valid(_decoy) and not _decoy.is_queued_for_deletion():
			_swap()
		# Only from the ground, or chained swaps would cross any distance.
		elif mage.is_grounded() and mage.mana.spend(mana_cost):
			_send()


func _send() -> void:
	_decoy = decoy_scene.instantiate()
	_decoy.copy_look(mage.visual)
	_decoy.position = mage.global_position + Vector3.UP * 0.05
	mage.get_parent().add_child(_decoy)
	_decoy.take_up()
	_view = view_scene.instantiate()
	_view.steps = steps
	mage.get_parent().add_child(_view)
	_left = steps
	is_walking = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	_watch(_decoy)
	get_tree().paused = true
	Sound.ui(&"charm_cast")


func _leave_it() -> void:
	_go_on()
	_decoy.settle()
	mage.acted.emit(&"trick")


## Nothing happened: the mana comes back too.
func _call_off() -> void:
	_go_on()
	_decoy.vanish()
	_decoy = null
	mage.mana.give_back(mana_cost)


func _go_on() -> void:
	is_walking = false
	process_mode = Node.PROCESS_MODE_INHERIT
	_view.queue_free()
	_watch(mage)
	get_tree().paused = false
	mage.wait_for_release()


func _watch(who: Node3D) -> void:
	var party := mage.get_parent() as Party
	if party and party.camera_rig:
		party.camera_rig.target = who
		party.camera_rig.process_mode = Node.PROCESS_MODE_INHERIT if who == mage else Node.PROCESS_MODE_ALWAYS


func _swap() -> void:
	var left_behind := mage.global_position
	mage.teleport(_decoy.global_position)
	_decoy.stand_in_at(left_behind, stand_in_time)
	_decoy = null
	var smoke: Node3D = Decoy.SMOKE.instantiate()
	smoke.position = mage.position
	mage.get_parent().add_child(smoke)
	mage.acted.emit(&"snap")
