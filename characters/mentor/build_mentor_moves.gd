extends "res://characters/base/animations/build_moves.gd"
## Writes mentor_moves.res: the shared moves with the mentor's own unhurried ones on top.
## Edit the poses below, then run:
## godot --headless --path . --script res://characters/mentor/build_mentor_moves.gd


func _init() -> void:
	model_path = "res://characters/mentor/model/mentor.glb"
	output_path = "res://characters/mentor/mentor_moves.res"
	sole = Vector3(0.1, -0.06, 0.19)


func _add_moves(library: AnimationLibrary) -> void:
	super(library)
	library.remove_animation(&"idle_palm")
	library.add_animation(&"idle", _make(4.4, true, 20, _idle))
	library.add_animation(&"run", _make(0.6, true, 20, _run))


## Comfortable, a little round-shouldered, belly first.
func _stand() -> Dictionary:
	return {
		"feet": 0.0, "hips": Vector3(-2, -4, 0), "spine": Vector3(3, 0, 0), "chest": Vector3(5, 3, 0),
		"head!": Vector3(3, 0, 2), "upper_arm_L": Vector3(3, 0, -2), "hand_L!": Vector3.ZERO,
		"upper_arm_R": Vector3(1, 0, 2), "hand_R!": Vector3(3, 0, 3),
		"thigh_L": Vector3(-7, 6, 3), "shin_L": Vector3(10, 0, 0), "foot_L!": Vector3(0, 12, 0),
		"thigh_R": Vector3(1, 0, -3), "shin_R": Vector3(6, 0, 0), "foot_R!": Vector3(0, -12, 0),
	}


## Deep breaths, and now and then a small nod to himself. The lights in his palm go round once.
func _idle(t: float) -> Dictionary:
	var breath := sin(t * TAU)
	var sway := sin(t * TAU + 1.3)
	var nod := smoothstep(0.5, 0.6, t) * (1.0 - smoothstep(0.66, 0.78, t))
	return _add(_stand(), {
		"hips": Vector3(0, 0, 0.7 * sway), "spine": Vector3(1.0 * breath, 0, -0.5 * sway),
		"chest": Vector3(-2.6 * breath, 0, -0.4 * sway), "head!": Vector3(1.2 * breath + 5 * nod, 3 * sway, 0.8 * sway),
		"upper_arm_L": Vector3(0, 0, 2.0 * breath), "forearm_L": Vector3(-1.8 * breath, 0, 0),
		"upper_arm_R": Vector3(0, 0, -1.2 * breath), "orbit": Vector3(0, 360.0 * t, 0),
		"thigh_L": Vector3(0, 0, -0.7 * sway), "thigh_R": Vector3(0, 0, -0.7 * sway),
	})


## A brisk walk rather than a run, the staff keeping time.
func _run(t: float) -> Dictionary:
	var a := t * TAU
	var step := sin(a)
	var bounce := cos(2.0 * a - 1.9)
	var pose := super(t)
	pose.merge({
		"hips": Vector3(5, -7 * step, 2 * cos(a)), "spine": Vector3(5, 3 * step, 0), "chest": Vector3(5 + 2 * bounce, 9 * step, 0),
		"upper_arm_L": Vector3(4 + 14 * step, 0, 6), "forearm_L": Vector3(-6 + 4 * bounce, 0, 0), "hand_L!": Vector3(4 * bounce, 0, 0),
		"upper_arm_R": Vector3(4 - 16 * step, 0, 2), "forearm_R": Vector3(10 - 6 * step, 0, 0), "hand_R!": Vector3(12 - 8 * step, 0, 3),
		"orbit": Vector3(0, 360.0 * t, 0),
	}, true)
	return pose
