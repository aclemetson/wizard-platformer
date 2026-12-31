class_name Decoy
extends CharacterBody3D
## An illusory copy of a mage. The player walks it where they want it (DecoyCaster), even over gaps,
## where it hovers. Then it stands there for a while. It weighs nothing, so plates don't feel it, and
## corrupted ground dispels it. Enemies chase it.

const LOOK := preload("res://combat/illusion/illusion.tres")
const SMOKE := preload("res://combat/illusion/smoke_burst.tscn")

@export var lifetime := 8.0
## Flickers for this long before it vanishes.
@export var warning_time := 2.0
@export var turn_speed := 14.0
## With ground no further below than this, it is a place to go to.
@export var footing_depth := 3.0

## The last place it was that has ground below.
var footing := Vector3.ZERO

var _is_walked := false
var _look: ShaderMaterial = LOOK.duplicate()
var _moves: AnimationPlayer


func _ready() -> void:
	footing = global_position
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if _is_walked:
		return
	lifetime -= delta
	if lifetime <= 0.0:
		vanish()
		return
	var flicker := lifetime < warning_time and fmod(lifetime, 0.3) < 0.15
	_look.set_shader_parameter(&"solid", 0.25 if flicker else 1.0)


## Takes it in hand: it keeps moving while everything else is stopped.
func take_up() -> void:
	_is_walked = true
	process_mode = Node.PROCESS_MODE_ALWAYS


## Moves it for one tick and returns how far it got. Level over gaps, and up and down slopes a mage
## could walk.
func walk(wanted: Vector3, limit: float, delta: float) -> float:
	var before := global_position
	velocity = wanted.limit_length(limit / delta)
	move_and_slide()
	apply_floor_snap()
	if _is_tainted(global_position):
		global_position = before
	var moved := global_position.distance_to(before)
	if has_footing():
		footing = global_position
	_look.set_shader_parameter(&"solid", 1.0 if has_footing() else 0.45)
	if not wanted.is_zero_approx():
		get_node("Visual").rotation.y = lerp_angle(
			get_node("Visual").rotation.y, atan2(-wanted.x, -wanted.z), 1.0 - exp(-turn_speed * delta))
	_play(&"run" if moved > 0.02 else &"idle")
	return moved


func has_footing() -> bool:
	var query := PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * 0.5, global_position + Vector3.DOWN * footing_depth, 5, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.normal.y > 0.7


## Lets go of it. It stays, back over the last ground it crossed if it is over a gap.
func settle() -> void:
	_is_walked = false
	process_mode = Node.PROCESS_MODE_INHERIT
	velocity = Vector3.ZERO
	global_position = footing
	reset_physics_interpolation()
	_look.set_shader_parameter(&"solid", 1.0)
	_play(&"idle")
	_puff()


func vanish() -> void:
	remove_from_group("lures")
	_puff()
	queue_free()


## Stays behind where the mage was after a swap, then fades.
func stand_in_at(place: Vector3, seconds: float) -> void:
	global_position = place
	lifetime = minf(lifetime, seconds)
	reset_physics_interpolation()
	_puff()


func copy_look(visual: Node3D) -> void:
	var copy: Node3D = visual.duplicate()
	copy.name = "Visual"
	copy.show() # The mage may be mid-blink after a hit.
	# The mage's own animation reads a real mage. The copy plays its moves straight.
	for tree: AnimationTree in copy.find_children("*", "AnimationTree", true, false):
		tree.get_parent().remove_child(tree)
		tree.free()
	_moves = copy.find_child("Moves", true, false)
	for mesh: MeshInstance3D in copy.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _look
		mesh.layers = 1
	for light: Node3D in copy.find_children("*", "OmniLight3D", true, false):
		light.hide()
	add_child(copy)
	_play(&"idle")


## While it is walked nothing else moves, so nothing tells it that it touched corrupted ground.
func _is_tainted(point: Vector3) -> bool:
	return get_tree().get_nodes_in_group("purifiable").any(func(taint: Node3D) -> bool:
		if taint is not Corruption:
			return false
		var shape: CollisionShape3D = taint.get_node("Collision")
		var at: Vector3 = shape.global_transform.affine_inverse() * (point + Vector3.UP * 0.5)
		var half: Vector3 = shape.shape.size / 2.0 + Vector3.ONE * 0.5
		return absf(at.x) < half.x and absf(at.y) < half.y and absf(at.z) < half.z)


func _play(move: StringName) -> void:
	if _moves and _moves.current_animation != move:
		_moves.play(move, 0.2)


func _puff() -> void:
	var smoke: Node3D = SMOKE.instantiate()
	smoke.position = position
	get_parent().add_child(smoke)
