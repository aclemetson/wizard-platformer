class_name Decoy
extends CharacterBody3D
## An illusory copy of a mage that stands where it was made. It is on the mages' physics layer,
## so pressure plates feel it, but nobody bumps into it and it can't collect anything.

const FALL_GRAVITY := 30.0
const GHOST_COLOR := Color(0.72, 0.5, 1.0, 0.55)

@export var lifetime := 8.0
## Flickers for this long before it vanishes.
@export var warning_time := 2.0

var _ghost := StandardMaterial3D.new()


func _ready() -> void:
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	var flicker := lifetime < warning_time and fmod(lifetime, 0.3) < 0.15
	_ghost.albedo_color.a = 0.15 if flicker else GHOST_COLOR.a
	velocity.y -= FALL_GRAVITY * delta
	move_and_slide()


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
