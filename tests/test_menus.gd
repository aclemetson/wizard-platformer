extends SceneTree
## Checks the title screen, the pause menu, the settings and the saved game.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_menus.gd

const JUNGLE := "res://world/jungle/jungle.tscn"
const SAVE := "user://test_progress.json"
const SETTINGS := "user://test_settings.cfg"

var failures := 0


func _initialize() -> void:
	# Never the player's own files.
	Progress.file = SAVE
	Settings.file = SETTINGS
	_run.call_deferred()


func _run() -> void:
	_clean_up()
	_test_volumes()
	_test_quality()
	_test_keys()
	_test_bad_files()
	await _test_title()
	await _test_pause()
	await _test_saving()
	_clean_up()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_volumes() -> void:
	for what in Settings.BUSES:
		_check("there is a bus for " + what, AudioServer.get_bus_index(Settings.BUSES[what]) >= 0, Settings.BUSES[what])
	Settings.change(&"music", 0.5)
	var bus := AudioServer.get_bus_index(&"Music")
	_check("half volume is about 6 dB down", absf(AudioServer.get_bus_volume_db(bus) + 6.02) < 0.1, AudioServer.get_bus_volume_db(bus))
	Settings.change(&"music", 0.0)
	_check("no volume is silent", AudioServer.is_bus_mute(bus), "")
	Settings._values = Settings.DEFAULTS.duplicate()
	Settings.load_saved()
	_check("volumes are remembered", Settings.read(&"music") == 0.0, Settings.read(&"music"))
	Settings.change(&"music", 0.7)


func _test_quality() -> void:
	Settings.change(&"quality", 0)
	_check("low quality draws less", root.scaling_3d_scale < 0.7 and root.msaa_3d == Viewport.MSAA_DISABLED, root.scaling_3d_scale)
	Settings.change(&"quality", 2)
	_check("high quality draws everything", root.scaling_3d_scale == 1.0, root.scaling_3d_scale)


func _test_keys() -> void:
	var g := _key(KEY_G)
	_check("a free key can be chosen", Settings.bind(&"ability", g) and InputMap.event_is_action(g, &"ability"), "")
	_check("the old key lets go", not InputMap.event_is_action(_key(KEY_E), &"ability"), "")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_B
	_check("the gamepad button stays", InputMap.event_is_action(pad, &"ability"), "")
	Settings.bind(&"jump", g)
	_check("a key in use is swapped", InputMap.event_is_action(g, &"jump")
		and InputMap.event_is_action(_key(KEY_SPACE), &"ability") and not InputMap.event_is_action(g, &"ability"), "")
	for taken: Key in [KEY_ESCAPE, KEY_1, KEY_UP]:
		_check("%s can't be taken" % OS.get_keycode_string(taken), not Settings.bind(&"dodge", _key(taken)), "")
	InputMap.load_from_project_settings()
	Settings.load_saved()
	_check("keys are remembered", InputMap.event_is_action(g, &"jump"), "")
	Settings.reset_controls()
	_check("and can be put back", InputMap.event_is_action(_key(KEY_SPACE), &"jump")
		and InputMap.event_is_action(_key(KEY_E), &"ability"), "")


func _test_bad_files() -> void:
	for text: String in ["", "{", "[1]", '{"version": 99, "levels": {}}', '{"version": 1, "levels": 3}']:
		FileAccess.open(SAVE, FileAccess.WRITE).store_string(text)
		_check("a broken save is no save: " + text, not Progress.exists(), "")
	DirAccess.remove_absolute(SAVE)


func _test_title() -> void:
	var title: Node = load(Places.TITLE).instantiate()
	root.add_child(title)
	await _frames(5)
	_check("nothing to continue yet", not title.get_node("%Continue").visible, "")
	_check("the first button is chosen, for a gamepad", root.gui_get_focus_owner() == title.get_node("%New"), root.gui_get_focus_owner())
	title.get_node("%OpenSettings").pressed.emit()
	_check("settings open", title.get_node("%Settings").visible and not title.get_node("%Main").visible, "")
	title.get_node("%Settings").closed.emit()
	_check("and close", title.get_node("%Main").visible, "")
	for path in Places.ALL:
		_check("there is a place at " + path, ResourceLoader.exists(path), "")
	title.free()
	Progress.start_new()
	Progress.stop()
	title = load(Places.TITLE).instantiate()
	root.add_child(title)
	await _frames(2)
	_check("a saved game can be continued", title.get_node("%Continue").visible, "")
	title.get_node("%New").pressed.emit()
	_check("a new game asks first", title.get_node("%Ask").visible and Progress.exists(), "")
	title.free()
	DirAccess.remove_absolute(SAVE)


func _test_pause() -> void:
	var arena: Node = load("res://world/arena.tscn").instantiate()
	root.add_child(arena)
	await _frames(10)
	var menu: PauseMenu = arena.find_child("PauseMenu", true, false)
	var party: Party = arena.get_node("Party")
	_press(KEY_ESCAPE)
	await _frames(2)
	_check("Esc stops the game", menu.visible and paused, "")
	Input.action_press("move_forward")
	var before := party.active.global_position
	await _frames(20)
	_check("nobody moves meanwhile", party.active.global_position == before, party.active.global_position)
	Input.action_release("move_forward")
	_press(KEY_ESCAPE)
	await _frames(2)
	_check("Esc again goes on", not menu.visible and not paused, "")
	# The wheel gets Esc first while it is open.
	var wheel: MageWheel = arena.find_child("MageWheel", true, false)
	wheel._open()
	menu.open()
	_check("pausing closes the wheel", not wheel.is_open and Engine.time_scale == 1.0, Engine.time_scale)
	menu.close()
	arena.free()
	await _frames(2)


func _test_saving() -> void:
	var level := await _enter()
	_check("without the title screen nothing is saved", not FileAccess.file_exists(SAVE), "")
	level.free()

	Progress.start_new()
	level = await _enter()
	_check("a new game has found nothing", level.found == 0 and level.total == 10, level.found)
	level.get_node("Spiders/Web").burn()
	level.get_node("MarshMagic/VinePatch").grow()
	level.get_node("MarshMagic/PathBlight").purify()
	level.get_node("Beetles/CrackedWall").smash(Vector3.FORWARD)
	level.get_node("Crypt/CryptDoor").open()
	level.get_node("MarshMagic/SunFlower").light_up()
	for crystal: String in ["Glade", "Spider"]:
		level.get_node("Crystals/" + crystal)._on_body_entered(level.party.active)
	level.party.switch_to(level.party.get_node("Aria"))
	var marsh: LevelArea = level.get_node("Areas/Marsh")
	level.party.active.teleport(marsh.global_position + Vector3.UP)
	await _frames(150)
	var door_at: Vector3 = level.get_node("Crypt/CryptDoor").position
	level.free()
	Progress.stop()

	_check("the save says how far it got", Progress.glance(JUNGLE).get("found") == 2, Progress.glance(JUNGLE).get("found"))
	Progress.resume()
	_check("it continues in the same place", Progress.place() == JUNGLE, Progress.place())
	level = await _enter()
	_check("found crystals stay found", level.found == 2 and level.total == 10
		and not level.has_node("Crystals/Glade") and level.has_node("Crystals/Pillar"), level.found)
	_check("burned webs stay burned", not level.has_node("Spiders/Web"), "")
	_check("clean ground stays clean", not level.has_node("MarshMagic/PathBlight"), "")
	_check("smashed walls stay smashed", not level.has_node("Beetles/CrackedWall"), "")
	var vine: Growable = level.get_node("MarshMagic/VinePatch")
	_check("vines stay grown", not vine.is_in_group("growable") and vine.get_node("Leaves").get_child(0).visible
		and not vine.get_node("Leaves").get_child(0).get_node("Collision").disabled, "")
	var door: SinkingDoor = level.get_node("Crypt/CryptDoor")
	_check("doors stay open", door.is_open and door.position.is_equal_approx(door_at), door.position)
	var flower: SunFlower = level.get_node("MarshMagic/SunFlower")
	_check("the flower stays open, its crystal still there", not flower.is_in_group("lightable")
		and flower.get_node("Crystal").visible and flower.get_node("Crystal").monitoring, "")
	_check("the same mage is in play", level.party.active.name == "Aria", level.party.active.name)
	var back: Vector3 = level.get_node("Areas/Marsh/Return").global_position
	_check("in the same area", level.party.active.global_position.distance_to(back) < 2.0, level.party.active.global_position)
	flower.get_node("Crystal")._on_body_entered(level.party.active)
	_check("counting goes on", level.found == 3, level.found)
	for crystal: String in ["Pillar", "FarBank", "Crypt", "Treetop"]:
		level.get_node("Crystals/" + crystal)._on_body_entered(level.party.active)
	await _frames(120)
	_check("seven crystals over two visits open the gate", level.gate.is_open, level.found)
	level.free()
	level = await _enter()
	_check("and it stays open", level.gate.is_open and not level.gate.visible, "")
	_check("a flower without its crystal is no trouble", not level.has_node("MarshMagic/SunFlower/Crystal"), "")
	level.free()
	Progress.stop()


func _enter() -> Level:
	var level: Level = load(JUNGLE).instantiate()
	root.add_child(level)
	await _frames(10)
	return level


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	return event


func _press(code: Key) -> void:
	Input.parse_input_event(_key(code))
	var up := _key(code)
	up.pressed = false
	Input.parse_input_event(up)


func _clean_up() -> void:
	for file: String in [SAVE, SETTINGS]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(what: String, passed: bool, got: Variant) -> void:
	if passed:
		print("ok    ", what)
	else:
		failures += 1
		print("FAIL  %s (got %s)" % [what, got])
