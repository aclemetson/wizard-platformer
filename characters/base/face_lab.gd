extends Node3D
## A workbench for a mage's face. Each mage has a face_lab.tscn built on this one: run that with F6. Buttons set expressions, sliders push
## single face shapes, and the box at the bottom makes the mage say anything.
## Drag to turn around the head, scroll to zoom.

@export var model: Node3D
## Where the camera looks when it is close.
@export var head_height := 1.44

var _sliders := {}
var _angle := Vector2.ZERO
var _distance := 1.25

@onready var _face: MageFace = model.get_node("Face")
@onready var _camera: Camera3D = $Camera
@onready var _expressions: VBoxContainer = %Expressions
@onready var _shapes: VBoxContainer = %Shapes
@onready var _line: LineEdit = %Line
@onready var _follow: CheckButton = %FollowMouse


func _ready() -> void:
	for expression: StringName in MageFace.EXPRESSIONS:
		var button := Button.new()
		button.text = String(expression).capitalize()
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_face.express.bind(expression))
		_expressions.add_child(button)
	for shape: StringName in _face.shape_names():
		_add_slider(shape)
	%Say.pressed.connect(_say)
	_line.text_submitted.connect(func(_text: String) -> void: _say())
	%Blink.toggled.connect(func(on: bool) -> void: _face.auto_blink = on)
	%Reset.pressed.connect(_reset)
	%Copy.pressed.connect(_copy)
	_place_camera()
	BodyLanguage.give_to(model, ["L", "R"])


func _process(_delta: float) -> void:
	_face.has_look_target = _follow.button_pressed
	if _follow.button_pressed:
		var mouse := get_viewport().get_mouse_position()
		_face.look_target = _camera.project_position(mouse, _distance * 0.55)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_angle.x = wrapf(_angle.x - event.relative.x * 0.008, -PI, PI)
		_angle.y = clampf(_angle.y + event.relative.y * 0.006, -0.6, 0.9)
		_place_camera()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distance = maxf(_distance * 0.92, 0.7)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distance = minf(_distance * 1.08, 5.0)
		_place_camera()


func _add_slider(shape: StringName) -> void:
	var label := Label.new()
	label.text = String(shape).replace("_", " ")
	label.add_theme_font_size_override("font_size", 13)
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.01
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(func(value: float) -> void: _face.manual[shape] = value)
	_shapes.add_child(label)
	_shapes.add_child(slider)
	_sliders[shape] = slider


func _say() -> void:
	_face.say(_line.text)
	_line.release_focus()


func _reset() -> void:
	for slider: HSlider in _sliders.values():
		slider.value = 0.0
	_face.stop_talking()
	_face.express(&"neutral")


## Puts the current face on the clipboard, in the format MageFace.EXPRESSIONS uses.
func _copy() -> void:
	var parts: Array[String] = []
	for shape: StringName in _sliders:
		var value := _face.shape_value(shape)
		if value > 0.02 and not shape.begins_with("blink"):
			parts.append("%s = %.2f" % [shape, value])
	DisplayServer.clipboard_set("{" + ", ".join(parts) + "}")


func _place_camera() -> void:
	# Pulls back toward the whole body as it zooms out.
	var focus := Vector3(0, lerpf(head_height, 1.0, smoothstep(1.6, 4.0, _distance)), 0)
	var away := Basis.from_euler(Vector3(-_angle.y, _angle.x, 0)) * Vector3.BACK
	_camera.look_at_from_position(focus + away * _distance, focus)
