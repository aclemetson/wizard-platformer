class_name SettingsMenu
extends PanelContainer
## Sound, graphics and controls. Every change works at once and is remembered.

signal closed

const VOLUMES := {&"everything": "Everything", &"music": "Music", &"effects": "Effects", &"surroundings": "Surroundings"}

## The action that is getting another key.
var _waiting_for := &""
var _keys: Dictionary[StringName, Button] = {}

@onready var _tabs: TabContainer = %Tabs
@onready var _note: Label = %Note


func _ready() -> void:
	%Done.pressed.connect(func() -> void: closed.emit())
	_build()


func open() -> void:
	show()
	_tabs.get_tab_bar().grab_focus()


# Before the menu sees it, so any key can be chosen.
func _input(event: InputEvent) -> void:
	if not _waiting_for or not is_visible_in_tree():
		return
	var is_choice: bool = (event is InputEventKey and not event.echo) or event is InputEventMouseButton
	if is_choice and event.is_pressed():
		get_viewport().set_input_as_handled()
		var action := _waiting_for
		_waiting_for = &""
		if event.is_action("pause"):
			_note.text = ""
		elif Settings.bind(action, event):
			_note.text = ""
		else:
			_note.text = "%s is already needed for something else." % Settings.name_of(event)
		_show_keys()
	elif event.is_action_pressed("ui_cancel"): # B on a gamepad.
		get_viewport().set_input_as_handled()
		_waiting_for = &""
		_note.text = ""
		_show_keys()


func _build() -> void:
	var sound := _page("Sound")
	for what: StringName in VOLUMES:
		_slider(sound, what, VOLUMES[what], 0.0, 1.0)

	var graphics := _page("Graphics")
	var quality := _row(graphics, "Quality")
	var picks := ButtonGroup.new()
	for i in Settings.QUALITY_NAMES.size():
		var pick := Button.new()
		pick.text = Settings.QUALITY_NAMES[i]
		pick.toggle_mode = true
		pick.button_group = picks
		pick.button_pressed = Settings.read(&"quality") == i
		pick.size_flags_horizontal = SIZE_EXPAND_FILL
		pick.pressed.connect(func() -> void: Settings.change(&"quality", i))
		quality.add_child(pick)
	_switch(graphics, &"fullscreen", "Full screen")
	_switch(graphics, &"vsync", "Match the screen (V-Sync)")

	var controls := _page("Controls")
	_slider(controls, &"mouse_speed", "Mouse speed", 0.2, 3.0)
	_slider(controls, &"stick_speed", "Stick speed", 0.2, 3.0)
	_switch(controls, &"invert_y", "Invert up and down")
	var keys := GridContainer.new()
	keys.columns = 4
	keys.add_theme_constant_override("h_separation", 14)
	controls.add_child(keys)
	for action in Settings.ACTIONS:
		var title := Label.new()
		title.text = Settings.ACTIONS[action]
		title.size_flags_horizontal = SIZE_EXPAND_FILL
		keys.add_child(title)
		var key := Button.new()
		key.custom_minimum_size.x = 170
		key.pressed.connect(_ask_for_key.bind(action))
		keys.add_child(key)
		_keys[action] = key
	var reset := Button.new()
	reset.text = "Controls as they were"
	reset.size_flags_horizontal = SIZE_SHRINK_BEGIN
	reset.pressed.connect(_reset_controls)
	controls.add_child(reset)
	_show_keys()


func _page(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_tabs.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 10)
	scroll.add_child(rows)
	return rows


func _row(page: Control, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.x = 260
	row.add_child(label)
	page.add_child(row)
	return row


func _slider(page: Control, what: StringName, title: String, least: float, most: float) -> void:
	var row := _row(page, title)
	var slider := HSlider.new()
	slider.min_value = least
	slider.max_value = most
	slider.step = 0.05
	slider.custom_minimum_size.y = 34
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.set_meta(&"what", what)
	var number := Label.new()
	number.custom_minimum_size.x = 60
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(func(value: float) -> void:
		number.text = "%d%%" % roundi(value * 100.0)
		if value != Settings.read(what):
			Settings.change(what, value))
	row.add_child(slider)
	row.add_child(number)
	slider.value = Settings.read(what)
	slider.value_changed.emit(slider.value)


func _switch(page: Control, what: StringName, title: String) -> void:
	var row := _row(page, title)
	var button := Button.new()
	button.toggle_mode = true
	button.custom_minimum_size.x = 110
	button.set_meta(&"what", what)
	button.toggled.connect(func(on: bool) -> void:
		button.text = "On" if on else "Off"
		if on != Settings.read(what):
			Settings.change(what, on))
	button.button_pressed = Settings.read(what)
	button.toggled.emit(button.button_pressed)
	row.add_child(button)


func _ask_for_key(action: StringName) -> void:
	_waiting_for = action
	_keys[action].text = "Press a key…"
	_note.text = "Esc leaves it as it is."


func _show_keys() -> void:
	for action in _keys:
		_keys[action].text = Settings.name_of(Settings.key_for(action))


func _reset_controls() -> void:
	Settings.reset_controls()
	for control in _tabs.find_children("*", "", true, false):
		if control is HSlider and control.has_meta(&"what"):
			control.value = Settings.read(control.get_meta(&"what"))
		elif control is Button and control.has_meta(&"what"):
			control.button_pressed = (Settings.read(control.get_meta(&"what")))
	_note.text = ""
	_show_keys()
