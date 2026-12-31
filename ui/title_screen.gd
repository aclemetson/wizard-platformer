extends Node3D
## The first screen: the five mages around a fire, and the way into the game.

@onready var _main: Control = %Main
@onready var _places: Control = %Places
@onready var _ask: Control = %Ask
@onready var _settings: SettingsMenu = %Settings
@onready var _camera: Camera3D = $Camera
@onready var _camera_at := _camera.position


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Progress.stop()
	%Name.text = ProjectSettings.get_setting("application/config/name")
	%Continue.visible = Progress.exists()
	%Continue.pressed.connect(func() -> void:
		Progress.resume()
		Curtain.go(Progress.place() if ResourceLoader.exists(Progress.place()) else Places.FIRST))
	%New.pressed.connect(func() -> void:
		if Progress.exists():
			_show(_ask, %Keep)
		else:
			_start_new())
	%Keep.pressed.connect(_back)
	%Replace.pressed.connect(_start_new)
	%ChoosePlace.pressed.connect(func() -> void: _show(_places, _places.get_child(1)))
	%OpenSettings.pressed.connect(func() -> void:
		_show(_settings, null)
		_settings.open())
	%Quit.pressed.connect(func() -> void: get_tree().quit())
	_settings.closed.connect(_back)
	_list_places()
	_seat_mages()
	_back()
	Sound.give_to_buttons(self)


func _process(_delta: float) -> void:
	# A slow drift, so the picture is never quite still.
	var time := Time.get_ticks_msec() / 1000.0
	_camera.position = _camera_at + Vector3(sin(time * 0.17) * 0.12, sin(time * 0.23) * 0.03, 0.0)


func _shortcut_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _main.visible:
		get_viewport().set_input_as_handled()
		_back()


func _start_new() -> void:
	Progress.start_new()
	Curtain.go(Places.FIRST)


func _back() -> void:
	_show(_main, %Continue if %Continue.visible else %New)


func _show(panel: Control, focused: Control) -> void:
	for each: Control in [_main, _places, _ask, _settings]:
		each.visible = each == panel
	%Name.visible = panel != _settings
	if focused:
		focused.grab_focus()


func _list_places() -> void:
	for path in Places.ALL:
		var button := Button.new()
		button.text = Places.ALL[path]
		var kept := Progress.glance(path)
		if kept.get("total", 0) > 0:
			button.text += "   %d / %d%s" % [kept.found, kept.total, "  done" if kept.get("finished") else ""]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(func() -> void:
			Progress.resume()
			Curtain.go(path))
		_places.add_child(button)
	var back := Button.new()
	back.text = "Back"
	back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	back.pressed.connect(_back)
	_places.add_child(back)


func _seat_mages() -> void:
	var fire: Vector3 = $Campfire.global_position + Vector3.UP * 0.7
	var faces := $Mages.find_children("Face", "MageFace", true, false)
	for i in faces.size():
		var face: MageFace = faces[i]
		var model: Node3D = face.get_parent()
		var player: AnimationPlayer = model.get_node("Moves")
		player.play(&"idle_palm" if player.has_animation(&"idle_palm") else &"idle")
		player.seek(i * 0.7) # Or they would all breathe together.
		for glow: String in ["PalmFlame", "PalmLight", "SeedLight", "Motes"]:
			if model.has_node(glow):
				MageAnimator.hold(model.get_node(glow), model, "hand_L")
		if model.has_node("LanternFlame"):
			MageAnimator.hold(model.get_node("LanternFlame"), model, "lantern")
		BodyLanguage.give_to(model, ["L", "R"])
		face.has_look_target = true
		face.look_target = fire
