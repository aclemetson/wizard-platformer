extends "res://characters/base/animations/build_moves.gd"
## Writes mortis_moves.res: the shared moves with Mortis's own long, creaky ones on top.
## Edit the poses below, then run:
## godot --headless --path . --script res://characters/mortis/build_mortis_moves.gd


func _init() -> void:
	model_path = "res://characters/mortis/model/mortis.glb"
	output_path = "res://characters/mortis/mortis_moves.res"
	sole = Vector3(0.1, -0.05, 0.23)
	free_bones = ["palm"]


func _add_moves(library: AnimationLibrary) -> void:
	super(library)
	library.remove_animation(&"idle_palm")
	library.add_animation(&"idle", _make(4.2, true, 18, _idle))
	library.add_animation(&"run", _make(0.62, true, 20, _run))
	# The crook is a scythe: two long reaps that drag them in, then the chop.
	library.add_animation(&"swing_1", _swing(0.16, 0.44, _reach_right(), _across(0.0), _reaped_left()))
	library.add_animation(&"swing_2", _swing(0.16, 0.44, _reaped_left(), _across(1.0), _reach_right()))
	library.add_animation(&"swing_3", _swing(0.24, 0.62, _overhead(), _slam(0.0), _slam(1.0)))
	library.add_animation(&"ward", _from_keys(0.7, {0.0: _reach_down(), 0.08: _reach_down(), 0.24: _pull_up(1.0),
		0.42: _pull_up(0.9), 0.7: _stand()}))
	library.add_animation(&"cast", _from_keys(0.85, {0.0: _reach_down(), 0.1: _reach_down(), 0.36: _pull_up(1.0),
		0.58: _pull_up(0.95), 0.85: _stand()}))
	library.add_animation(&"send", _from_keys(0.65, {0.0: _wind(), 0.07: _wind(), 0.17: _point(), 0.4: _point(),
		0.65: _stand()}))


## The lantern always hangs straight down, whatever the staff does.
func _key(animation: Animation, time: float, pose: Dictionary) -> void:
	var full := pose.duplicate()
	full["lantern!"] = full.get("swing", Vector3.ZERO)
	super(animation, time, full)


## Stooped, knees soft, leaning on the crook a little.
func _stand() -> Dictionary:
	return {
		"feet": 0.0, "hips": Vector3(2, -4, 0), "spine": Vector3(5, 0, 0), "chest": Vector3(6, 2, 0),
		"head!": Vector3(4, 0, 3), "upper_arm_L": Vector3(4, 0, -2), "hand_L!": Vector3.ZERO,
		"upper_arm_R": Vector3(-4, 0, 2), "hand_R!": Vector3(5, 0, 3),
		"thigh_L": Vector3(-14, 6, 4), "shin_L": Vector3(20, 0, 0), "foot_L!": Vector3(0, 14, 0),
		"thigh_R": Vector3(-6, 0, -4), "shin_R": Vector3(16, 0, 0), "foot_R!": Vector3(0, -14, 0),
	}


## Slow wheezes, and now and then the head tips as if somebody buried nearby had spoken.
func _idle(t: float) -> Dictionary:
	var breath := sin(t * TAU)
	var sway := sin(t * TAU + 1.5)
	var listen := smoothstep(0.52, 0.64, t) * (1.0 - smoothstep(0.84, 0.96, t))
	return _add(_stand(), {
		"hips": Vector3(0, 0, 0.8 * sway), "spine": Vector3(1.8 * breath, 0, -0.6 * sway),
		"chest": Vector3(-3.4 * breath, 0, -0.6 * sway), "head!": Vector3(1.6 * breath + 5 * listen, 10 * listen, 13 * listen),
		"upper_arm_L": Vector3(0, 0, 2.6 * breath), "forearm_L": Vector3(-2 * breath, 0, 0),
		"upper_arm_R": Vector3(0, 0, -1.4 * breath), "swing": Vector3(3 * sway, 0, 4 * breath),
		"thigh_L": Vector3(0, 0, -0.8 * sway), "thigh_R": Vector3(0, 0, -0.8 * sway),
	})


## All knees: a long lope with the head bobbing like a heron's.
func _run(t: float) -> Dictionary:
	var a := t * TAU
	var step := sin(a)
	var bounce := cos(2.0 * a - 1.9)
	var pose := super(t)
	pose.merge({
		"feet": 0.13 * maxf(-cos(2.0 * a), 0.0),
		"hips": Vector3(10, -8 * step, 2 * cos(a)), "spine": Vector3(9 + 2 * bounce, 3 * step, 0),
		"chest": Vector3(8 + 4 * bounce, 10 * step, 0), "head!": Vector3(8 - 6 * bounce, 0, 2 * cos(a)),
		"upper_arm_L": Vector3(4 + 16 * step, 0, 12), "forearm_L": Vector3(-8 + 6 * bounce, 0, 0),
		"hand_L!": Vector3(6 * bounce, 0, 0),
		"upper_arm_R": Vector3(-10 - 14 * step, 0, -6), "forearm_R": Vector3(10 - 6 * step, 0, 0),
		"hand_R!": Vector3(26 - 6 * step, 0, 4), "swing": Vector3(26 + 14 * bounce, 0, 9 * step),
	}, true)
	for side: String in ["L", "R"]:
		var b := a if side == "L" else a + PI
		var swing := exp(-pow(_wrapped(b + 0.35) / 1.05, 2.0))
		pose["thigh_" + side] = Vector3(-24 - 36 * sin(b), 0, 2 if side == "L" else -2)
		pose["shin_" + side] = Vector3(24 + 62 * swing, 0, 0)
	return pose


func _rise(t: float) -> Dictionary:
	var pose := super(t)
	pose.merge({"upper_arm_L": Vector3(-26, 0, 22), "forearm_L": Vector3(0, 0, 0), "hand_L!": Vector3.ZERO,
		"swing": Vector3(18, 0, 6 * sin(t * TAU))}, true)
	return pose


func _fall(t: float) -> Dictionary:
	var flap := sin(t * TAU)
	var pose := super(t)
	pose.merge({"upper_arm_L": Vector3(-24, 0, 44 + 4 * flap), "forearm_L": Vector3(-10, 0, 0),
		"hand_L!": Vector3(4 * flap, 0, 0), "swing": Vector3(-34, 0, 16 * flap)}, true)
	return pose


## One long step to the side, back straight, a hand on the hat. Rolling is for the living.
func _dodge(t: float) -> Dictionary:
	var out := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.7, 1.0, t))
	var cross := sin(t * TAU)
	return _add(_stand(), {
		"feet": 0.05 * sin(PI * t), "hips": Vector3(-4, 78, 0) * out, "spine": Vector3(-6, 0, 10) * out,
		"chest": Vector3(-6, 0, 8) * out, "head!": Vector3(0, 40, -6) * out,
		"upper_arm_L": Vector3(-128, 0, 46) * out, "forearm_L": Vector3(-62, 0, -30) * out,
		"upper_arm_R": Vector3(-8, 0, -30) * out, "hand_R!": Vector3(6, 0, 14) * out,
		"thigh_L": Vector3(8 * out, 0, 30 * cross), "shin_L": Vector3(-10 * out, 0, 0),
		"thigh_R": Vector3(-6 * out, 0, -30 * cross), "shin_R": Vector3(-6 * out, 0, 0), "swing": Vector3(38, 0, 0) * out,
	})


## Bends right down and hooks his fingers into the earth...
func _reach_right() -> Dictionary:
	return _add(_far_right(), {
		"hips": Vector3(4, -18, 0), "spine": Vector3(8, -14, 0), "chest": Vector3(4, -14, 0), "hand_R!": Vector3(8, -14, 0),
		"thigh_L": Vector3(-10, 0, 0), "shin_L": Vector3(12, 0, 0),
	})


func _reaped_left() -> Dictionary:
	return _add(_left_side(), {
		"hips": Vector3(6, 16, 0), "spine": Vector3(8, 14, 0), "chest": Vector3(4, 12, 0), "hand_R!": Vector3(8, 18, 0),
		"thigh_L": Vector3(-10, 0, 0), "shin_L": Vector3(12, 0, 0),
	})


func _reach_down() -> Dictionary:
	return _add(_stand(), {
		"hips": Vector3(26, 6, 0), "spine": Vector3(20, 6, 0), "chest": Vector3(14, 12, 0), "head!": Vector3(18, 0, 0),
		"upper_arm_L": Vector3(-34, 0, 4), "forearm_L": Vector3(36, 0, 0), "hand_L!": Vector3(20, 0, 160),
		"upper_arm_R": Vector3(-40, 0, -10), "hand_R!": Vector3(8, 0, 8),
		"thigh_L": Vector3(-56, 0, 8), "shin_L": Vector3(62, 0, 0), "thigh_R": Vector3(-44, 0, -8), "shin_R": Vector3(66, 0, 0),
	})


## ...and draws somebody up by invisible strings.
func _pull_up(height: float) -> Dictionary:
	return _add(_stand(), {
		"hips": Vector3(-8, 0, 0) * height, "spine": Vector3(-12, -4, 0) * height, "chest": Vector3(-14, -8, 0) * height,
		"head!": Vector3(-12, 0, 6) * height,
		"upper_arm_L": Vector3(-86, 0, 24) * height, "forearm_L": Vector3(-26, 0, 0) * height, "hand_L!": Vector3(-14, 0, 172) * height,
		"upper_arm_R": Vector3(10, 0, -22) * height, "hand_R!": Vector3(-6, 0, 12) * height,
		"thigh_L": Vector3(8, 0, 4) * height, "shin_L": Vector3(-12, 0, 0) * height, "shin_R": Vector3(-8, 0, 0) * height,
	})


func _wind() -> Dictionary:
	return _add(_stand(), {
		"spine": Vector3(-6, -10, 0), "chest": Vector3(-8, -16, 0), "head!": Vector3(-4, 0, 0),
		"upper_arm_R": Vector3(-46, 0, -26), "forearm_R": Vector3(-14, 0, 0), "hand_R!": Vector3(-24, 0, 6),
		"swing": Vector3(24, 0, 0),
	})


## Off you go, then: the crook and its lantern point the way.
func _point() -> Dictionary:
	return _add(_lunge(0.7), {
		"hips": Vector3(6, 6, 0), "spine": Vector3(8, 8, 0), "chest": Vector3(6, 14, 0), "head!": Vector3(2, 0, 0),
		"upper_arm_R": Vector3(-66, 6, 0), "forearm_R": Vector3(24, 0, 0), "hand_R!": Vector3(42, 0, 0),
		"upper_arm_L": Vector3(24, 0, 16), "swing": Vector3(-30, 0, 0),
	})
