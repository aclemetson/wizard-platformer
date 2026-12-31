class_name PauseMenu
extends CanvasLayer
## Esc or Start stops everything and opens this. Goes in any scene that is played or watched.

signal opened

var _mouse_before := Input.MOUSE_MODE_CAPTURED

@onready var _main: Control = $Back/Main
@onready var _settings: SettingsMenu = $Back/Settings
@onready var _resume: Button = %Resume


func _ready() -> void:
	hide()
	_settings.hide()
	_resume.pressed.connect(close)
	%Settings.pressed.connect(_show_settings.bind(true))
	_settings.closed.connect(_show_settings.bind(false))
	%SafeSpot.pressed.connect(func() -> void:
		close()
		get_tree().call_group(&"level", &"return_to_area"))
	%Title.pressed.connect(func() -> void: Curtain.go(Places.TITLE))
	%Quit.pressed.connect(func() -> void: get_tree().quit())
	Sound.give_to_buttons(self)


# Comes before _unhandled_input, where the camera would let go of the mouse.
func _shortcut_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or (visible and event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		if not visible:
			open()
		elif _settings.visible:
			_show_settings(false)
		else:
			close()


func open() -> void:
	if visible or get_tree().paused:
		return
	opened.emit()
	_mouse_before = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	%SafeSpot.visible = get_tree().has_group(&"level")
	_show_settings(false)
	show()
	_resume.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false
	Input.mouse_mode = _mouse_before


func _show_settings(on: bool) -> void:
	_main.visible = not on
	if on:
		_settings.open()
	else:
		_settings.hide()
		%Settings.grab_focus()
