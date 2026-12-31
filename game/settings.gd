class_name Settings
## What the player chose for sound, graphics and controls. Kept in user://settings.cfg.
## Everything is static, so any script can read it, also in a scene run with F6.

const DEFAULTS: Dictionary[StringName, Variant] = {
	&"everything": 1.0,
	&"music": 0.7,
	&"effects": 1.0,
	&"surroundings": 0.8,
	&"quality": 2,
	&"fullscreen": false,
	&"vsync": true,
	&"mouse_speed": 1.0,
	&"stick_speed": 1.0,
	&"invert_y": false,
}
## Which audio bus each volume belongs to.
const BUSES: Dictionary[StringName, StringName] = {
	&"everything": &"Master", &"music": &"Music", &"effects": &"Effects", &"surroundings": &"Surroundings",
}
const QUALITY_NAMES: Array[String] = ["Low", "Medium", "High"]
## For each quality: how sharp the 3D picture is, edge smoothing, shadow map size, and how far and
## how thickly small plants are drawn.
const QUALITIES: Array[Dictionary] = [
	{sharpness = 0.6, msaa = Viewport.MSAA_DISABLED, shadows = 1024, plants_reach = 0.6, plants = 0.45},
	{sharpness = 0.8, msaa = Viewport.MSAA_2X, shadows = 2048, plants_reach = 0.8, plants = 0.75},
	{sharpness = 1.0, msaa = Viewport.MSAA_2X, shadows = 4096, plants_reach = 1.0, plants = 1.0},
]
## Actions whose key can be changed, with the name shown for each.
const ACTIONS: Dictionary[StringName, String] = {
	&"move_forward": "Forward", &"move_back": "Back", &"move_left": "Left", &"move_right": "Right",
	&"jump": "Jump", &"dodge": "Dodge", &"attack": "Staff", &"special": "Special magic",
	&"ability": "Learned ability", &"switch_character": "Mage wheel", &"switch_previous": "Previous mage",
}

## Tests point this somewhere else.
static var file := "user://settings.cfg"

static var _values: Dictionary[StringName, Variant] = DEFAULTS.duplicate()


static func read(what: StringName) -> Variant:
	return _values[what]


static func change(what: StringName, value: Variant) -> void:
	_values[what] = value
	apply()
	save()


static func quality() -> Dictionary:
	return QUALITIES[clampi(_values[&"quality"], 0, QUALITIES.size() - 1)]


static func load_saved() -> void:
	var saved := ConfigFile.new()
	if saved.load(file) == OK:
		for what in DEFAULTS:
			var value: Variant = saved.get_value("settings", what, DEFAULTS[what])
			_values[what] = value if typeof(value) == typeof(DEFAULTS[what]) else DEFAULTS[what]
		for action in ACTIONS:
			var event := _event_from(saved.get_value("keys", action, ""))
			if event:
				_put(action, event)
	apply()


static func save() -> void:
	var saved := ConfigFile.new()
	for what in _values:
		saved.set_value("settings", what, _values[what])
	for action in ACTIONS:
		saved.set_value("keys", action, _to_text(key_for(action)))
	saved.save(file)


static func apply() -> void:
	for what in BUSES:
		var bus := AudioServer.get_bus_index(BUSES[what])
		if bus >= 0:
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(_values[what], 0.0001)))
			AudioServer.set_bus_mute(bus, _values[what] <= 0.0)
	var tree := Engine.get_main_loop() as SceneTree
	var chosen := quality()
	tree.root.scaling_3d_mode = (Viewport.SCALING_3D_MODE_BILINEAR if chosen.sharpness == 1.0
		else Viewport.SCALING_3D_MODE_FSR)
	tree.root.scaling_3d_scale = chosen.sharpness
	tree.root.msaa_3d = chosen.msaa
	RenderingServer.directional_shadow_atlas_set_size(chosen.shadows, true)
	tree.root.positional_shadow_atlas_size = chosen.shadows
	tree.call_group(&"scatter", &"thin_out")
	if DisplayServer.get_name() == "headless":
		return
	var full: bool = tree.root.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	if full != _values[&"fullscreen"]:
		tree.root.mode = Window.MODE_FULLSCREEN if _values[&"fullscreen"] else Window.MODE_WINDOWED
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if _values[&"vsync"] else DisplayServer.VSYNC_DISABLED)


## The key or mouse button that does this. Its gamepad button and arrow keys always stay.
static func key_for(action: StringName) -> InputEvent:
	for event in InputMap.action_get_events(action):
		if _is_key(event):
			return event
	return null


## Gives an action another key. Whatever used that key gets the old one. Returns false for a key
## that is needed elsewhere, like Esc or the numbers.
static func bind(action: StringName, event: InputEvent) -> bool:
	var fresh := _event_from(_to_text(event))
	if not fresh or _is_taken(fresh):
		return false
	var old := key_for(action)
	for other in ACTIONS:
		if other != action and key_for(other).is_match(fresh):
			_put(other, old)
	_put(action, fresh)
	save()
	return true


static func reset_controls() -> void:
	InputMap.load_from_project_settings()
	for what: StringName in [&"mouse_speed", &"stick_speed", &"invert_y"]:
		_values[what] = DEFAULTS[what]
	save()


static func name_of(event: InputEvent) -> String:
	if event is InputEventMouseButton:
		return {MOUSE_BUTTON_LEFT: "Left click", MOUSE_BUTTON_RIGHT: "Right click",
			MOUSE_BUTTON_MIDDLE: "Middle click"}.get(event.button_index, "Mouse %d" % event.button_index)
	var code: Key = event.physical_keycode
	if DisplayServer.get_name() != "headless":
		code = DisplayServer.keyboard_get_label_from_physical(code) # What this keyboard has printed there.
	return OS.get_keycode_string(code)


static func _put(action: StringName, event: InputEvent) -> void:
	var events := InputMap.action_get_events(action)
	var old := key_for(action)
	InputMap.action_erase_events(action)
	# In the old one's place, so it is found first.
	for each in events:
		InputMap.action_add_event(action, event if each == old else each)


## Whether something that can't be changed listens to this key.
static func _is_taken(event: InputEvent) -> bool:
	for action in InputMap.get_actions():
		if action.begins_with("ui_") or action.begins_with("spatial_editor"):
			continue
		for each in InputMap.action_get_events(action):
			if _is_key(each) and each.is_match(event) and not (ACTIONS.has(action) and each == key_for(action)):
				return true
	return false


static func _is_key(event: InputEvent) -> bool:
	return event is InputEventKey or event is InputEventMouseButton


static func _to_text(event: InputEvent) -> String:
	if event is InputEventMouseButton:
		return "mouse %d" % event.button_index
	return "key %d" % event.physical_keycode if event is InputEventKey else ""


static func _event_from(text: String) -> InputEvent:
	var parts := text.split(" ")
	if parts.size() != 2 or not parts[1].to_int() > 0:
		return null
	if parts[0] == "mouse":
		var button := InputEventMouseButton.new()
		button.button_index = parts[1].to_int() as MouseButton
		return button
	var key := InputEventKey.new()
	key.physical_keycode = parts[1].to_int() as Key
	return key
