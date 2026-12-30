class_name Decoy
extends CharacterBody3D
## An illusory copy of a mage. It glides straight ahead, even over gaps, then hovers. It weighs
## nothing, so plates don't feel it, and corrupted ground dispels it. Enemies chase it.

const LOOK := preload("res://combat/illusion/illusion.tres")
const SMOKE := preload("res://combat/illusion/smoke_burst.tscn")

@export var lifetime := 8.0
## Flickers for this long before it vanishes.
@export var warning_time := 2.0
@export var glide_speed := 9.0
@export var glide_distance := 13.0

var heading := Vector3.ZERO

var _glide_left := 0.0
var _look: ShaderMaterial = LOOK.duplicate()
var _moves: AnimationPlayer


func _ready() -> void:
	_glide_left = glide_distance / glide_speed
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		vanish()
		return
	var flicker := lifetime < warning_time and fmod(lifetime, 0.3) < 0.15
	_look.set_shader_parameter(&"solid", 0.25 if flicker else 1.0)
	_glide_left -= delta
	velocity = heading * glide_speed if _glide_left > 0.0 else Vector3.ZERO
	move_and_slide()
	_animate()


func vanish() -> void:
	remove_from_group("lures")
	_puff()
	queue_free()


## Stays behind where the mage was after a swap, then fades.
func stand_in_at(place: Vector3, seconds: float) -> void:
	global_position = place
	_glide_left = 0.0
	lifetime = minf(lifetime, seconds)
	reset_physics_interpolation()
	_puff()


func copy_look(visual: Node3D) -> void:
	var copy: Node3D = visual.duplicate()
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


func _animate() -> void:
	if _moves:
		var move := &"run" if velocity.length() > 1.0 else &"idle"
		if _moves.current_animation != move:
			_moves.play(move, 0.25)


func _puff() -> void:
	var smoke: Node3D = SMOKE.instantiate()
	smoke.position = position
	get_parent().add_child(smoke)
