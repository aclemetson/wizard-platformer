extends "res://characters/base/animations/build_moves.gd"
## Writes wraith_moves.res: the shared moves with Wraith's own sly, light-footed ones on top.
## Edit the poses below, then run:
## godot --headless --path . --script res://characters/wraith/build_wraith_moves.gd


func _init() -> void:
	model_path = "res://characters/wraith/model/wraith.glb"
	output_path = "res://characters/wraith/wraith_moves.res"
	sole = Vector3(0.1, -0.05, 0.18)
	# The palm script beats the moth's wings.
	free_bones = ["palm", "wing_L", "wing_R"]


func _add_moves(library: AnimationLibrary) -> void:
	super(library)
	library.remove_animation(&"idle_palm")
	library.add_animation(&"idle", _make(3.2, true, 16, _idle))
	library.add_animation(&"run", _make(0.5, true, 20, _run))
	# Quick little cuts, a whirl, and a poke to finish.
	library.add_animation(&"swing_1", _swing(0.06, 0.2, _right_side(), _across(0.0), _left_side()))
	library.add_animation(&"swing_2", _swing(0.06, 0.2, _left_side(), _across(1.0), _far_right()))
	library.add_animation(&"swing_3", _from_keys(0.6, {0.0: _twirl(0.4), 0.16: _twirl(0.0), 0.34: _twirl(0.8), 0.6: _stand()}))
	library.add_animation(&"swing_4", _swing(0.1, 0.38, _draw_back(), _thrust(0.6), _thrust(1.0)))
	library.add_animation(&"cast", _from_keys(0.62, {0.0: _whisper(), 0.07: _whisper(), 0.16: _blow(),
		0.34: _blow(), 0.62: _stand()}))
	library.add_animation(&"trick", _from_keys(0.95, {0.0: _flourish(), 0.08: _flourish(), 0.26: _bow(1.0),
		0.55: _bow(0.92), 0.95: _stand()}))
	library.add_animation(&"snap", _from_keys(0.5, {0.0: _tuck(), 0.05: _tuck(), 0.13: _ta_da(), 0.3: _ta_da(),
		0.5: _stand()}))


## The cloak hangs straight down unless a pose says otherwise.
func _key(animation: Animation, time: float, pose: Dictionary) -> void:
	var full := pose.duplicate()
	var stream: float = full.get("stream", 0.0)
	var flap: float = full.get("flap", 0.0)
	for side: String in ["L", "C", "R"]:
		var out := {"L": 1.0, "C": 0.0, "R": -1.0}[side] as float
		full["cloak_%s_1!" % side] = Vector3(stream * 0.62 + flap * 0.4, 0, out * stream * 0.06)
		full["cloak_%s_2!" % side] = Vector3(stream + flap, 0, out * stream * 0.1)
		full["cloak_%s_3!" % side] = Vector3(stream * 1.12 - flap * 1.2, 0, out * stream * 0.12)
	super(animation, time, full)


## Weight on one hip, head on one side: up to something.
func _stand() -> Dictionary:
	return {
		"feet": 0.0, "hips": Vector3(-2, -10, -5), "spine": Vector3(2, 2, 4), "chest": Vector3(2, 8, 5),
		"head!": Vector3(2, 4, -6), "upper_arm_L": Vector3(-2, 0, 2), "hand_L!": Vector3.ZERO,
		"upper_arm_R": Vector3(4, 0, 4), "hand_R!": Vector3(3, 0, 5),
		"thigh_L": Vector3(-14, 12, 9), "shin_L": Vector3(20, 0, 0), "foot_L!": Vector3(0, 20, 0),
		"thigh_R": Vector3(3, 0, 1), "shin_R": Vector3(2, 0, 0), "foot_R!": Vector3(0, -16, 0),
	}


func _idle(t: float) -> Dictionary:
	var breath := sin(t * TAU)
	var sway := sin(t * TAU + 1.3)
	return _add(_stand(), {
		"hips": Vector3(0, 0, 1.5 * sway), "spine": Vector3(0.8 * breath, 1.5 * sway, -1.2 * sway),
		"chest": Vector3(-1.8 * breath, 0, -1.0 * sway), "head!": Vector3(1.0 * breath, 3 * sway, 2.5 * sway),
		"upper_arm_L": Vector3(0, 0, 3 * breath), "forearm_L": Vector3(-3 * breath, 4 * sway, 0),
		"upper_arm_R": Vector3(0, 0, -1.2 * breath),
		"thigh_L": Vector3(0, 0, -1.5 * sway), "thigh_R": Vector3(0, 0, -1.5 * sway),
		"flap": 2.5 * sway,
	})


## Low and quick, on the balls of the feet, the cloak flying out behind.
func _run(t: float) -> Dictionary:
	var a := t * TAU
	var step := sin(a)
	var bounce := cos(2.0 * a - 1.9)
	var pose := super(t)
	pose.merge({
		"feet": 0.11 * maxf(-cos(2.0 * a), 0.0),
		"hips": Vector3(14, -12 * step, 3 * cos(a)), "spine": Vector3(9, 5 * step, 0),
		"chest": Vector3(6 + 2 * bounce, 15 * step, 0), "head!": Vector3(6 - 2 * bounce, 0, -3 + 2 * cos(a)),
		"upper_arm_L": Vector3(4 + 14 * step, 0, 26 + 3 * bounce), "forearm_L": Vector3(-6 + 4 * bounce, 0, 0),
		"hand_L!": Vector3(5 * bounce, 0, 0),
		"stream": 50.0, "flap": 9.0 * sin(2.0 * a),
	}, true)
	return pose


func _rise(t: float) -> Dictionary:
	var pose := super(t)
	pose.merge({
		"upper_arm_L": Vector3(-24, 0, 34), "forearm_L": Vector3(-4, 0, 0), "hand_L!": Vector3.ZERO,
		"head!": Vector3(-8, 0, -6), "stream": 8.0, "flap": 5.0 * sin(t * TAU)}, true)
	return pose


## The cloak catches the air.
func _fall(t: float) -> Dictionary:
	var flap := sin(t * TAU)
	var pose := super(t)
	pose.merge({
		"upper_arm_L": Vector3(-20, 0, 46 + 4 * flap), "forearm_L": Vector3(-10, 0, 0),
		"hand_L!": Vector3(4 * flap, 0, 0), "stream": 84.0, "flap": 12.0 * flap}, true)
	return pose


func _dash(t: float) -> Dictionary:
	var pose := super(t)
	pose.merge({"stream": 74.0, "flap": 10.0 * sin(t * TAU)}, true)
	return pose


## A cartwheel, because walking would be dull.
func _dodge(t: float) -> Dictionary:
	var open := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.78, 1.0, t))
	var turn := 360.0 * smoothstep(0.0, 0.95, t)
	return {
		# Highest upside down, standing on the hands.
		"hip_height": 0.94 + 0.26 * (1.0 - cos(deg_to_rad(turn))),
		"hips": Vector3(0, 90 * open, turn),
		"spine": Vector3(-6 * open, 0, 0), "chest": Vector3(-6 * open, 0, 0), "head": Vector3(-14 * open, 0, 0),
		"upper_arm_L": Vector3(0, 0, 125) * open, "forearm_L": Vector3(-4, 0, 0),
		"upper_arm_R": Vector3(0, 0, -125) * open, "hand_R": Vector3(0, 0, -30) * open,
		"thigh_L": Vector3(-10 * (1.0 - open), 0, 52 * open), "shin_L": Vector3(12 * (1.0 - open), 0, 0),
		"thigh_R": Vector3(0, 0, -52 * open), "shin_R": Vector3(8 * (1.0 - open), 0, 0),
		"foot_L": Vector3(34 * open, 0, 0), "foot_R": Vector3(34 * open, 0, 0),
		"stream": 30.0 * open, "flap": 10.0 * sin(t * TAU),
	}


## A word in the moth's ear...
func _whisper() -> Dictionary:
	return _add(_stand(), {
		"spine": Vector3(-2, 4, 0), "chest": Vector3(-4, 10, 0), "head!": Vector3(10, 14, 4),
		"upper_arm_L": Vector3(-30, 0, -16), "forearm_L": Vector3(-52, 0, -26),
	})


## ...and it is blown away like a kiss.
func _blow() -> Dictionary:
	return _add(_stand(), {
		"hips": Vector3(6, 0, 0), "spine": Vector3(8, -8, 0), "chest": Vector3(6, -16, 0), "head!": Vector3(-6, -4, -4),
		"upper_arm_L": Vector3(-58, 0, 4), "forearm_L": Vector3(-2, 0, 4), "upper_arm_R": Vector3(16, 0, -14),
		"hand_R!": Vector3(-10, 0, 10),
		"thigh_L": Vector3(-20, 0, 0), "shin_L": Vector3(10, 0, 0), "thigh_R": Vector3(18, 0, 0), "stream": 14.0,
	})


## Arms up, look at me...
func _flourish() -> Dictionary:
	return _add(_stand(), {
		"hips": Vector3(-4, 0, 0), "spine": Vector3(-6, 0, 0), "chest": Vector3(-8, 0, 0), "head!": Vector3(-8, 0, 0),
		"upper_arm_L": Vector3(-64, 0, 60), "forearm_L": Vector3(-10, 0, 0),
		"upper_arm_R": Vector3(-20, 0, -40), "hand_R!": Vector3(-6, 0, 26),
	})


## ...and a deep, sweeping bow while someone else walks away.
func _bow(depth: float) -> Dictionary:
	return _add(_stand(), {
		"hips": Vector3(34, 0, 0) * depth, "spine": Vector3(20, 0, 0) * depth, "chest": Vector3(12, 0, 0) * depth,
		"head!": Vector3(26, 0, -4) * depth,
		"upper_arm_L": Vector3(-26, 0, -34) * depth, "forearm_L": Vector3(-20, 0, -40) * depth,
		"upper_arm_R": Vector3(24, 0, -52) * depth, "hand_R!": Vector3(20, 0, 34) * depth,
		"thigh_L": Vector3(-52, 0, 0) * depth, "shin_L": Vector3(4, 0, 0) * depth,
		"thigh_R": Vector3(-34, 0, 0) * depth, "shin_R": Vector3(48, 0, 0) * depth, "stream": 10.0 * depth,
	})


func _tuck() -> Dictionary:
	return _add(_crouch(0.6), {
		"chest": Vector3(12, 0, 0), "upper_arm_L": Vector3(-40, 0, -50), "forearm_L": Vector3(-50, 0, -20),
		"upper_arm_R": Vector3(-20, 0, 26),
	})


## Popping up somewhere else, arms wide.
func _ta_da() -> Dictionary:
	return _add(_stand(), {
		"spine": Vector3(-6, 0, 0), "chest": Vector3(-10, 0, 0), "head!": Vector3(-6, 0, 0),
		"upper_arm_L": Vector3(-30, 0, 58), "forearm_L": Vector3(-6, 0, 10),
		"upper_arm_R": Vector3(-24, 0, -52), "hand_R!": Vector3(0, 0, 30), "flap": 16.0,
	})
