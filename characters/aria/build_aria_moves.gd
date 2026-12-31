extends "res://characters/base/animations/build_moves.gd"
## Writes aria_moves.res: the shared moves with Aria's own calm ones on top, in a long robe.
## Edit the poses below, then run:
## godot --headless --path . --script res://characters/aria/build_aria_moves.gd

## The robe reaches the ground, so legs move less than the shared poses ask for.
const STRIDE := 0.42


func _init() -> void:
	model_path = "res://characters/aria/model/aria.glb"
	output_path = "res://characters/aria/aria_moves.res"
	sole = Vector3(0.09, -0.05, 0.36)
	# The palm script turns the rings.
	free_bones = ["palm", "orbit"]


func _add_moves(library: AnimationLibrary) -> void:
	super(library)
	library.remove_animation(&"idle_palm")
	library.add_animation(&"idle", _make(3.8, true, 16, _idle))
	library.add_animation(&"run", _make(0.46, true, 18, _run))
	# Keeps them at a distance: a jab, a rising parry, and a turn that sends everyone back.
	library.add_animation(&"swing_1", _swing(0.1, 0.32, _draw_back(), _thrust(0.6), _thrust(1.0)))
	library.add_animation(&"swing_2", _swing(0.1, 0.34, _low_guard(), _thrust(0.7), _high_guard()))
	library.add_animation(&"swing_3", _from_keys(0.78, {0.0: _twirl(0.3), 0.2: _twirl(0.0), 0.46: _twirl(0.5), 0.78: _stand()}))
	library.add_animation(&"cast", _from_keys(0.8, {0.0: _gather_light(), 0.06: _gather_light(), 0.18: _shine(1.0),
		0.46: _shine(0.95), 0.8: _stand()}))
	library.add_animation(&"bless", _from_keys(1.2, {0.0: _pray(), 0.2: _pray(), 0.46: _bless(1.0), 0.85: _bless(0.95),
		1.2: _stand()}))


## Sleeves hang straight down from the arm, whatever the arm does.
func _key(animation: Animation, time: float, pose: Dictionary) -> void:
	var full := pose.duplicate()
	for side: String in ["L", "R"]:
		var drift: Vector3 = full.get("sleeves", Vector3.ZERO)
		full["sleeve_%s!" % side] = drift * 0.7
		full["sleeve_tip_%s!" % side] = drift * 1.25
		for leg: String in ["thigh_", "shin_"]:
			full[leg + side] = full.get(leg + side, Vector3.ZERO) * STRIDE
	super(animation, time, full)


## Straight-backed, head a little bowed: tired, but it wouldn't do to show it.
func _stand() -> Dictionary:
	return {
		"feet": 0.0, "hips": Vector3(-1, -3, 0), "spine": Vector3(0, 0, 0), "chest": Vector3(-2, 3, 0),
		"head!": Vector3(5, 0, 3), "upper_arm_L": Vector3(2, 0, 0), "hand_L!": Vector3.ZERO,
		"upper_arm_R": Vector3(2, 0, 2), "hand_R!": Vector3(2, 0, 2),
		"foot_L!": Vector3(0, 6, 0), "foot_R!": Vector3(0, -6, 0),
	}


## Long breaths. Once in a while the head sinks, and comes back up.
func _idle(t: float) -> Dictionary:
	var breath := sin(t * TAU)
	var sway := sin(t * TAU + 1.2)
	var nod := smoothstep(0.45, 0.72, t) * (1.0 - smoothstep(0.78, 0.86, t))
	return _add(_stand(), {
		"spine": Vector3(0.6 * breath, 0, 0.5 * sway), "chest": Vector3(-2.2 * breath, 0, 0.4 * sway),
		"head!": Vector3(1.0 * breath + 7 * nod, 0, 1.0 * sway), "upper_arm_L": Vector3(0, 0, 2.2 * breath),
		"forearm_L": Vector3(-2.0 * breath, 0, 0), "upper_arm_R": Vector3(0, 0, -1.4 * breath),
		"sleeves": Vector3(3 * breath, 0, 4 * sway),
	})


## Quick small steps under the robe, so she seems to glide.
func _run(t: float) -> Dictionary:
	var a := t * TAU
	var step := sin(a)
	var bounce := cos(2.0 * a - 1.9)
	var pose := super(t)
	pose.merge({
		"feet": 0.045 * maxf(-cos(2.0 * a), 0.0),
		"hips": Vector3(7, -5 * step, 1.5 * cos(a)), "spine": Vector3(5, 2 * step, 0),
		"chest": Vector3(3 + bounce, 7 * step, 0), "head!": Vector3(4 - bounce, 0, 1.0 * cos(a)),
		"upper_arm_L": Vector3(4 + 8 * step, 0, 10 + 2 * bounce), "forearm_L": Vector3(-4 + 3 * bounce, 0, 0),
		"hand_L!": Vector3(3 * bounce, 0, 0),
		"upper_arm_R": Vector3(6 - 16 * step, 0, -6), "forearm_R": Vector3(12 - 4 * step, 0, 0),
		"hand_R!": Vector3(30 - 5 * step, 0, 2), "sleeves": Vector3(38 + 8 * bounce, 0, 5 * step),
	}, true)
	return pose


func _rise(t: float) -> Dictionary:
	var pose := super(t)
	pose.merge({"upper_arm_L": Vector3(-26, 0, 30), "forearm_L": Vector3(0, 0, 0), "hand_L!": Vector3.ZERO,
		"sleeves": Vector3(14, 0, 5 * sin(t * TAU))}, true)
	return pose


## The sleeves billow up like wings.
func _fall(t: float) -> Dictionary:
	var flap := sin(t * TAU)
	var pose := super(t)
	pose.merge({"upper_arm_L": Vector3(-16, 0, 48 + 4 * flap), "forearm_L": Vector3(-6, 0, 0),
		"hand_L!": Vector3(3 * flap, 0, 0), "sleeves": Vector3(58 + 8 * flap, 0, 0)}, true)
	return pose


## Turns once on her toes and simply isn't there any more.
func _dodge(t: float) -> Dictionary:
	var open := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.75, 1.0, t))
	var pose := _add(_stand(), {
		"feet": 0.06 * open, "hips": Vector3(4 * open, -360.0 * smoothstep(0.0, 0.95, t), 0),
		"spine": Vector3(-4, 0, 6) * open, "chest": Vector3(-6, 0, 4) * open,
		"upper_arm_L": Vector3(-20, 0, 58) * open, "forearm_L": Vector3(-8, 0, 0) * open,
		"upper_arm_R": Vector3(-16, 0, -46) * open, "sleeves": Vector3(52, 0, 0) * open,
		"thigh_L": Vector3(-24, 0, 0) * open, "shin_L": Vector3(50, 0, 0) * open,
	})
	# Turned with the body, not held still against it.
	for bone: String in ["head", "hand_L", "hand_R", "foot_L", "foot_R"]:
		var still: Vector3 = pose[bone + "!"]
		pose[bone + "!"] = Vector3(still.x, pose.hips.y, still.z)
	return pose


## Landing has to show even in the robe, so the knees bend about as far as anyone's.
## The staff low across the robe...
func _low_guard() -> Dictionary:
	return _add(_lunge(0.4), {
		"hips": Vector3(6, 14, 0), "spine": Vector3(8, 8, 0), "chest": Vector3(4, 12, 0),
		"upper_arm_R": Vector3(-16, 10, 0), "forearm_R": Vector3(6, 0, 0), "hand_R!": Vector3(128, 20, 0),
		"upper_arm_L": Vector3(10, 0, 14),
	})


## ...and swept up over the shoulder.
func _high_guard() -> Dictionary:
	return _add(_lunge(0.8), {
		"hips": Vector3(-2, -10, 0), "spine": Vector3(-6, -10, 0), "chest": Vector3(-8, -16, 0), "head!": Vector3(-6, 0, 0),
		"upper_arm_R": Vector3(-118, 0, -16), "forearm_R": Vector3(20, 0, 0), "hand_R!": Vector3(18, -14, 0),
		"upper_arm_L": Vector3(-10, 0, 30),
	})


func _crouch(depth: float) -> Dictionary:
	var pose := super(depth)
	for leg: String in ["thigh_L", "shin_L", "thigh_R", "shin_R"]:
		pose[leg] = pose.get(leg, Vector3.ZERO) * 1.9
	return pose


func _gather_light() -> Dictionary:
	return _add(_stand(), {
		"spine": Vector3(6, 0, 0), "chest": Vector3(8, 4, 0), "head!": Vector3(10, 0, 0),
		"upper_arm_L": Vector3(-14, 0, -22), "forearm_L": Vector3(-34, 0, -20), "upper_arm_R": Vector3(-14, 0, 12),
		"thigh_L": Vector3(-24, 0, 0), "shin_L": Vector3(36, 0, 0), "thigh_R": Vector3(-24, 0, 0), "shin_R": Vector3(36, 0, 0),
	})


## Opens up, face to the sky, and the light goes out all round.
func _shine(rise: float) -> Dictionary:
	return _add(_stand(), {
		"spine": Vector3(-6, 0, 0) * rise, "chest": Vector3(-12, 0, 0) * rise, "head!": Vector3(-18, 0, -3) * rise,
		"upper_arm_L": Vector3(-74, 0, 48) * rise, "forearm_L": Vector3(-8, 0, 0) * rise,
		"upper_arm_R": Vector3(-58, 0, -40) * rise, "hand_R!": Vector3(-6, 0, 14) * rise,
		"sleeves": Vector3(0, 0, 0),
	})


func _pray() -> Dictionary:
	return _add(_stand(), {
		"spine": Vector3(5, 0, 0), "chest": Vector3(6, 6, 0), "head!": Vector3(14, 0, 0),
		"upper_arm_L": Vector3(-22, 0, -26), "forearm_L": Vector3(-48, 0, -24), "upper_arm_R": Vector3(-10, 0, 8),
	})


## The open hand goes out over the ground, and it comes clean.
func _bless(reach: float) -> Dictionary:
	return _add(_stand(), {
		"hips": Vector3(5, 0, 0) * reach, "spine": Vector3(5, -8, 0) * reach, "chest": Vector3(2, -14, 0) * reach,
		"head!": Vector3(-2, 0, 0) * reach,
		"upper_arm_L": Vector3(-62, 0, 8) * reach, "forearm_L": Vector3(-6, 0, 6) * reach, "hand_L!": Vector3(-58, 0, 0) * reach,
		"upper_arm_R": Vector3(-40, 0, -24) * reach, "hand_R!": Vector3(-4, 0, 8) * reach,
		"thigh_L": Vector3(-34, 0, 0) * reach, "shin_L": Vector3(22, 0, 0) * reach, "thigh_R": Vector3(24, 0, 0) * reach,
	})
