extends "res://characters/base/animations/build_moves.gd"
## Writes thicket_moves.res: the shared moves on Thicket's wide, low body, with their own heavy
## walk and their own magic. Edit the poses below, then run:
## godot --headless --path . --script res://characters/thicket/build_thicket_moves.gd


func _init() -> void:
	model_path = "res://characters/thicket/model/thicket.glb"
	output_path = "res://characters/thicket/thicket_moves.res"
	sole = Vector3(0.17, -0.05, 0.2)


func _add_moves(library: AnimationLibrary) -> void:
	super(library)
	library.remove_animation(&"idle_palm")
	library.add_animation(&"idle", _make(3.8, true, 16, _idle))
	library.add_animation(&"run", _make(0.6, true, 20, _run))
	# Slow and heavy: a wide sweep, then the ground shakes.
	library.remove_animation(&"swing_3")
	library.add_animation(&"swing_1", _swing(0.2, 0.5, _wound_up(), _across(0.0), _left_side()))
	library.add_animation(&"swing_2", _swing(0.28, 0.72, _overhead(), _slam(0.2), _pound()))
	library.add_animation(&"cast", _from_keys(0.62, {0.0: _lift(), 0.04: _lift(), 0.09: _plant(1.0),
		0.14: _plant(0.85), 0.34: _plant(0.9), 0.62: _stand()}))
	library.add_animation(&"grow", _from_keys(1.15, {0.0: _offer(0.0), 0.14: _offer(0.0), 0.5: _offer(0.8),
		0.8: _offer(1.0), 1.15: _stand()}))


## Feet apart, belly first, the seedling held out in front.
func _stand() -> Dictionary:
	return {
		"feet": 0.0, "hips": Vector3(-3, -4, 0), "spine": Vector3(2, 0, 0), "chest": Vector3(5, 4, 0),
		"head!": Vector3(1, 0, 0), "upper_arm_L": Vector3(2, 0, -4), "hand_L!": Vector3.ZERO,
		"upper_arm_R": Vector3(2, 0, 2), "hand_R!": Vector3(3, 0, 2),
		"thigh_L": Vector3(-5, 4, 3), "shin_L": Vector3(9, 0, 0), "foot_L!": Vector3(0, 5, 0),
		"thigh_R": Vector3(3, 0, -3), "shin_R": Vector3(6, 0, 0), "foot_R!": Vector3(0, -4, 0),
	}


## Slow, deep breaths, and the weight shifting from foot to foot.
func _idle(t: float) -> Dictionary:
	var breath := sin(t * TAU)
	var sway := sin(t * TAU + 1.4)
	return _add(_stand(), {
		"hips": Vector3(0, 0, 1.0 * sway), "spine": Vector3(1.0 * breath, 0, -0.6 * sway),
		"chest": Vector3(-3.0 * breath, 0, -0.6 * sway), "head!": Vector3(1.5 * breath, 0, 1.2 * sway),
		"upper_arm_L": Vector3(0, 0, 2.4 * breath), "forearm_L": Vector3(-1.5 * breath, 0, 0),
		"upper_arm_R": Vector3(0, 0, -2.0 * breath),
		"sprout": Vector3(4 * sway, 0, 5 * breath),
		"thigh_L": Vector3(0, 0, -1.0 * sway), "thigh_R": Vector3(0, 0, -1.0 * sway),
	})


## A lumbering jog: short steps, a big roll from side to side, the seedling kept safe and level.
func _run(t: float) -> Dictionary:
	var a := t * TAU
	var step := sin(a)
	var bounce := cos(2.0 * a - 1.9)
	var pose := {
		"feet": 0.07 * maxf(-cos(2.0 * a), 0.0),
		"hips": Vector3(6, -7 * step, 6 * cos(a)), "spine": Vector3(6 + 2 * bounce, 3 * step, -3 * cos(a)),
		"chest": Vector3(7 + 3 * bounce, 11 * step, -5 * cos(a)), "head!": Vector3(5 - 3 * bounce, 0, 3 * cos(a)),
		"upper_arm_L": Vector3(4 + 10 * step, 0, 6 + 3 * bounce), "forearm_L": Vector3(-6 + 4 * bounce, 0, 0),
		"hand_L!": Vector3(4 * bounce, 0, 3 * cos(a)), "sprout": Vector3(-20 + 9 * bounce, 0, 6 * step),
		"upper_arm_R": Vector3(10 - 30 * step, 0, 2), "forearm_R": Vector3(14 - 8 * step, 0, 0),
		"hand_R!": Vector3(38 - 8 * step, -4 + 4 * step, 0),
	}
	for side: String in ["L", "R"]:
		var b := a if side == "L" else a + PI
		var swing := exp(-pow(_wrapped(b + 0.35) / 1.05, 2.0))
		var push := exp(-pow(_wrapped(b + 1.75) / 0.6, 2.0))
		pose["thigh_" + side] = Vector3(-16 - 36 * sin(b), 0, 3 if side == "L" else -3)
		pose["shin_" + side] = Vector3(18 + 62 * swing, 0, 0)
		pose["foot_" + side] = Vector3(-4 + 28 * push - 14 * maxf(sin(b), 0.0) + 10 * swing, 0, 0)
	return pose


## In the air the seedling stays upright too, held up out of harm's way.
func _rise(t: float) -> Dictionary:
	var pose := super(t)
	pose["upper_arm_L"] = Vector3(-26, 0, 14)
	pose["forearm_L"] = Vector3(8, 0, 0)
	pose["hand_L!"] = Vector3.ZERO
	pose["thigh_L"] = Vector3(-52, 0, 5)
	return pose


func _fall(t: float) -> Dictionary:
	var flap := sin(t * TAU)
	var pose := super(t)
	pose["upper_arm_L"] = Vector3(-34, 0, 30 + 4 * flap)
	pose["forearm_L"] = Vector3(-8, 0, 0)
	pose["hand_L!"] = Vector3(4 * flap, 0, 0)
	pose["sprout"] = Vector3(10 + 6 * flap, 0, 0)
	return pose


## A barrel going downhill.
func _dodge(t: float) -> Dictionary:
	var pose := _roll(t, 0.62)
	pose["thigh_L"] *= 0.8
	pose["thigh_R"] *= 0.8
	return pose


## The whole trunk turned away, staff far behind.
func _wound_up() -> Dictionary:
	return _add(_far_right(), {
		"hips": Vector3(6, -16, 0), "spine": Vector3(4, -14, 0), "chest": Vector3(0, -12, 0), "hand_R!": Vector3(4, -26, 0),
		"thigh_R": Vector3(-24, 0, 0), "shin_R": Vector3(24, 0, 0),
	})


## Everything they weigh, brought down on the end of a staff.
func _pound() -> Dictionary:
	return _add(_slam(1.0), {
		"hips": Vector3(8, 0, 0), "spine": Vector3(8, 0, 0), "upper_arm_R": Vector3(16, 0, 0), "head!": Vector3(6, 0, 0),
		"thigh_L": Vector3(-14, 0, 6), "shin_L": Vector3(30, 0, 0), "thigh_R": Vector3(-34, 0, -6), "shin_R": Vector3(46, 0, 0),
	})


## The staff comes up...
func _lift() -> Dictionary:
	return _add(_stand(), {
		"hips": Vector3(-4, 0, 0), "spine": Vector3(-6, -4, 0), "chest": Vector3(-10, -8, 0), "head!": Vector3(-4, 0, 0),
		"upper_arm_R": Vector3(-50, 0, -6), "forearm_R": Vector3(-16, 0, 0), "hand_R!": Vector3(-6, 0, 0),
		"upper_arm_L": Vector3(-14, 0, 22),
		"thigh_L": Vector3(-10, 0, 2), "shin_L": Vector3(10, 0, 0),
	})


## ...and is driven into the ground, waking the roots.
func _plant(depth: float) -> Dictionary:
	return _add(_stand(), {
		"hips": Vector3(14, 4, 0) * depth, "spine": Vector3(12, 6, 0) * depth, "chest": Vector3(8, 10, 0) * depth,
		"head!": Vector3(6, 0, 0) * depth,
		"upper_arm_R": Vector3(-36, 0, 0) * depth, "forearm_R": Vector3(8, 0, 0) * depth,
		"upper_arm_L": Vector3(22, 0, 30) * depth, "forearm_L": Vector3(-10, 0, 0) * depth,
		"thigh_L": Vector3(-46, 0, 8) * depth, "shin_L": Vector3(52, 0, 0) * depth,
		"thigh_R": Vector3(-26, 0, -8) * depth, "shin_R": Vector3(50, 0, 0) * depth,
	})


## Bends down to the soil, then coaxes the vine up with the open hand.
func _offer(raised: float) -> Dictionary:
	var low := 1.0 - raised
	return _add(_stand(), {
		"hips": Vector3(12 * low - 6 * raised, 0, 0), "spine": Vector3(12 * low - 6 * raised, -6, 0),
		"chest": Vector3(10 * low - 8 * raised, -10, 0), "head!": Vector3(10 * low - 14 * raised, 0, 0),
		"upper_arm_L": Vector3(-14 * low - 78 * raised, 0, 10 * raised), "forearm_L": Vector3(24 * low - 4 * raised, 0, 0),
		"upper_arm_R": Vector3(8, 0, -8), "forearm_R": Vector3(-6, 0, 0),
		"thigh_L": Vector3(-44, 0, 6) * low, "shin_L": Vector3(52, 0, 0) * low,
		"thigh_R": Vector3(-34, 0, -6) * low, "shin_R": Vector3(52, 0, 0) * low,
	})
