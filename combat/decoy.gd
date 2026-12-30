class_name Decoy
extends CharacterBody3D
## An illusory copy of a mage. It glides straight ahead, even over gaps, then hovers. It weighs
## nothing, so plates don't feel it, and corrupted ground dispels it. Enemies chase it.

const GHOST_COLOR := Color(0.72, 0.5, 1.0, 0.55)

@export var lifetime := 8.0
## Flickers for this long before it vanishes.
@export var warning_time := 2.0
@export var glide_speed := 9.0
@export var glide_distance := 13.0

var heading := Vector3.ZERO

var _glide_left := 0.0
var _ghost := StandardMaterial3D.new()


func _ready() -> void:
	_glide_left = glide_distance / glide_speed
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		vanish()
		return
	var flicker := lifetime < warning_time and fmod(lifetime, 0.3) < 0.15
	_ghost.albedo_color.a = 0.15 if flicker else GHOST_COLOR.a
	_glide_left -= delta
	velocity = heading * glide_speed if _glide_left > 0.0 else Vector3.ZERO
	move_and_slide()


func vanish() -> void:
	remove_from_group("lures")
	queue_free()


## Stays behind where the mage was after a swap, then fades.
func stand_in_at(place: Vector3, seconds: float) -> void:
	global_position = place
	_glide_left = 0.0
	lifetime = minf(lifetime, seconds)
	reset_physics_interpolation()


func copy_look(visual: Node3D) -> void:
	_ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	_ghost.albedo_color = GHOST_COLOR
	_ghost.emission_enabled = true
	_ghost.emission = Color(0.35, 0.15, 0.6)
	var copy: Node3D = visual.duplicate()
	copy.show() # The mage may be mid-blink after a hit.
	for mesh: MeshInstance3D in copy.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _ghost
	add_child(copy)
