extends SceneTree
## Checks each modelled mage's face: every shape exists, expressions, talking, blinking and eyes in
## its face lab. Then plays Ember's campfire scene.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_face.gd

const MAGES: Array[String] = ["Ember", "Thicket", "Wraith", "Mortis", "Aria", "Mentor"]

var lab: Node3D
var face: MageFace
var finished := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for mage in MAGES:
		print("-- " + mage)
		lab = load("res://characters/%s/face_lab.tscn" % mage.to_lower()).instantiate()
		root.add_child(lab)
		face = lab.get_node(mage + "/Face")
		finished = 0
		face.finished_talking.connect(func() -> void: finished += 1)
		lab.get_node("%FollowMouse").button_pressed = false
		face.auto_blink = false
		face.liveliness = 0.0
		await _frames(5)
		await _test_expressions()
		await _test_talking()
		await _test_eyes()
		await _test_lab()
		lab.free()
	await _test_campfire()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_expressions() -> void:
	var names := face.shape_names()
	var missing: Array[String] = []
	var tables := [MageFace.EXPRESSIONS, MageFace.SOUNDS]
	if &"brow_inner_L" in names:
		tables.append(MageFace.FINER)
	for table: Dictionary in tables:
		for shapes: Dictionary in table.values():
			for shape: String in shapes:
				if shape != "tilt" and not StringName(shape) in names:
					missing.append(shape)
	_check("every shape used is on the model", missing.is_empty(), missing)
	for expression: StringName in MageFace.EXPRESSIONS:
		face.express(expression)
		await _frames(60)
		var off := 0.0
		for shape: StringName in names:
			var wanted: float = face.recipe(expression).get(shape, 0.0)
			off = maxf(off, absf(face.shape_value(shape) - wanted))
		_check("%s settles" % expression, off < 0.03, off)
	face.express(&"neutral")
	await _frames(60)


func _test_talking() -> void:
	face.say("Oh, beware my mighty fireball!")
	var widest := 0.0
	var pressed := 0.0
	var shown := 0
	var in_order := true
	for i in 400:
		await process_frame
		if not face.is_talking():
			break
		widest = maxf(widest, face.shape_value(&"jaw_open"))
		pressed = maxf(pressed, face.shape_value(&"lip_press"))
		in_order = in_order and face.spoken >= shown
		shown = face.spoken
	_check("mouth opens while talking", widest > 0.3, widest)
	_check("lips close for b and m", pressed > 0.4, pressed)
	_check("subtitle letters count up", in_order and shown > 20, shown)
	_check("it finishes once", finished == 1 and not face.is_talking(), finished)
	await _frames(60)
	_check("mouth closes afterwards", face.shape_value(&"jaw_open") < 0.02, face.shape_value(&"jaw_open"))


func _test_eyes() -> void:
	var eye: Node3D = lab.find_child("EyeballL", true, false)
	lab.set_process(false) # It would switch the look target off again.
	face.has_look_target = true
	face.look_target = Vector3(50, 1.4, 1)
	await _frames(60)
	_check("eyes turn toward a target but stay in range",
		eye.rotation_degrees.y > 15.0 and eye.rotation_degrees.y <= face.max_eye_turn_degrees + 0.1,
		eye.rotation_degrees.y)
	face.look_target = Vector3(0, 9, 3)
	await _frames(60)
	_check("eyes look up", eye.rotation_degrees.x < -5.0, eye.rotation_degrees.x)
	face.has_look_target = false
	face.express(&"surprised")
	await _frames(60)
	face.manual[&"blink_L"] = 1.0
	await _frames(3)
	_check("a shut lid is not also wide", face.shape_value(&"blink_L") == 1.0 \
		and face.shape_value(&"wide_L") == 0.0, face.shape_value(&"wide_L"))
	face.manual.clear()
	face.auto_blink = true
	var shut := 0.0
	for i in 330:
		await process_frame
		shut = maxf(shut, face.shape_value(&"blink_R"))
	_check("blinks by itself", shut > 0.8, shut)
	face.auto_blink = false


func _test_lab() -> void:
	lab._sliders[&"jaw_open"].value = 0.8
	face.express(&"neutral")
	await _frames(60)
	_check("sliders move the face", absf(face.shape_value(&"jaw_open") - 0.8) < 0.03,
		face.shape_value(&"jaw_open"))
	lab._reset()
	await _frames(60)
	_check("reset clears it", face.shape_value(&"jaw_open") < 0.02, face.shape_value(&"jaw_open"))


func _test_campfire() -> void:
	var talk: Node3D = load("res://characters/ember/campfire_talk.tscn").instantiate()
	root.add_child(talk)
	await _frames(5)
	var talker: MageFace = talk.get_node("Ember/Face")
	_check("campfire starts talking", talker.is_talking() and talk._index == 0, talk._index)
	await _press_jump()
	_check("first press finishes the line", not talker.is_talking() and talk._index == 0, talk._index)
	for i in talk.LINES.size():
		await _press_jump()
		await _press_jump()
	_check("every line plays and it starts over", talk._index == 0, talk._index)


func _press_jump() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = "jump"
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check(label: String, passed: bool, got: Variant) -> void:
	if not passed:
		failures += 1
	print("%s  %s (%s)" % ["ok  " if passed else "FAIL", label, got])
