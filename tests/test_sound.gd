extends SceneTree
## Checks that everything that should be heard asks for a sound, and that every sound exists.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_sound.gd

const JUNGLE := "res://world/jungle/jungle.tscn"
const TITLE := "res://ui/title_screen.tscn"

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_files()
	_test_names_in_scenes()
	await _test_jungle()
	await _test_enemies()
	await _test_music()
	print("FAILED: %d" % failures if failures else "ALL PASSED")
	quit(1 if failures else 0)


func _test_files() -> void:
	var missing := Sound.BANK.keys().filter(
		func(what: StringName) -> bool: return not ResourceLoader.exists("%s%s_1.ogg" % [Sound.FOLDER, what]))
	_check("every sound has a file", missing.is_empty(), missing)
	var strays := []
	for file in ResourceLoader.list_directory(Sound.FOLDER):
		var what := file.get_basename()
		if file.ends_with(".ogg") and not what.begins_with("loop_") and not what.left(what.rfind("_")) in Sound.BANK:
			strays.append(file)
		if what.begins_with("loop_") and not load(Sound.FOLDER + file).loop:
			strays.append(file + " doesn't loop")
	_check("every file is used", strays.is_empty(), strays)


## A misspelt name in a scene would only be found by whoever noticed the silence.
func _test_names_in_scenes() -> void:
	var wrong := []
	var named := 0
	for folder: String in ["characters", "combat", "enemies", "world"]:
		for path in _scenes("res://" + folder):
			for line in FileAccess.get_file_as_string(path).split("\n"):
				if line.begins_with("sound = &") or line.begins_with("voice = &"):
					named += 1
					var what := line.get_slice("\"", 1) + ("_hurt" if line.begins_with("voice") else "")
					if not StringName(what) in Sound.BANK:
						wrong.append(path + ": " + what)
	_check("names in scenes are real", named > 15 and wrong.is_empty(), [named, wrong])


func _test_jungle() -> void:
	var level: Level = load(JUNGLE).instantiate()
	root.add_child(level)
	await _wait(20)
	for spawn in level.find_children("*", "EnemySpawn", true, false):
		spawn.process_mode = Node.PROCESS_MODE_DISABLED
	for enemy in level.find_children("*", "Enemy", true, false):
		enemy.free() # Nobody else to be heard.
	await _wait(5)
	var mage := level.party.active
	Sound.heard.clear()
	Input.action_press("move_forward")
	await _wait(80)
	Input.action_release("move_forward")
	var steps: int = Sound.heard.get(&"step_grass", 0)
	_check("running on grass is heard, foot by foot", steps >= 3 and steps <= 6, Sound.heard)
	await _wait(20)
	Sound.heard.clear()
	await _wait(60)
	_check("standing is silent", Sound.heard.is_empty(), Sound.heard)
	await _tap("jump")
	await _wait(60)
	_check("a jump and a landing are heard once", Sound.heard.get(&"jump") == 1 and Sound.heard.get(&"land") == 1, Sound.heard)

	for kind: Array in [["Log", &"wood"], ["RockA", &"stone"], ["RuinWall", &"stone"]]:
		var piece: Node3D = level.get_node("Scenery/" + kind[0])
		mage.teleport(_top_of(piece))
		await _wait(2)
		_check("%s sounds like %s" % kind, Surface.below(mage) == kind[1], Surface.below(mage))
	var marsh: Node3D = level.get_node("Water/Marsh")
	mage.teleport(marsh.global_position + Vector3.DOWN * 0.1)
	_check("the marsh is wet", Surface.below(mage) == &"water", Surface.below(mage))

	level.return_to_area()
	await _wait(20)
	Sound.heard.clear()
	for action: String in ["attack", "special", "dodge"]:
		await _tap(action)
		await _wait(50)
	_check("Ember's staff, fire and dodge are heard", [&"swing", &"fire_cast", &"dodge"].all(
		func(what: StringName) -> bool: return what in Sound.heard), Sound.heard)
	level.party.switch_to_next()
	_check("a switch is heard", Sound.heard.get(&"switch_mage") == 1, Sound.heard)
	level.party.active.take_damage(1, Vector3.ZERO)
	_check("being hurt is heard", Sound.heard.get(&"hurt") == 1, Sound.heard)
	var crystals := level.find_children("*", "Crystal", true, false).filter(func(each: Crystal) -> bool: return each.monitoring)
	crystals[0]._on_body_entered(level.party.active)
	_check("a crystal is heard", Sound.heard.get(&"crystal") == 1, Sound.heard)
	await _wait(5)

	var loops := level.find_children("*", "AudioStreamPlayer", false, false) + level.find_children("*", "AudioStreamPlayer3D", false, false)
	_check("birds and water play", loops.size() == 4 and loops.all(
		func(loop: Node) -> bool: return loop.playing and loop.bus == &"Surroundings"), loops)
	level.queue_free()
	await _wait(3)


func _test_enemies() -> void:
	for kind: String in ["gloop", "puffcap", "rootback"]:
		var enemy: Enemy = load("res://enemies/%s/%s.tscn" % [kind, kind]).instantiate()
		root.add_child(enemy)
		Sound.heard.clear()
		enemy._enter(&"windup")
		enemy._enter(&"windup")
		# From behind: a Rootback's front is stone.
		enemy.take_damage(99, enemy.facing())
		await _wait(3)
		_check("a %s can be heard" % kind, Sound.heard.get(StringName(kind + "_ready")) == 1 \
			and Sound.heard.get(StringName(kind + "_hurt")) == 1 and &"stray_magic" in Sound.heard, Sound.heard)
		enemy.queue_free()
	await _wait(3)


func _test_music() -> void:
	var title: Node = load(TITLE).instantiate()
	root.add_child(title)
	await _wait(10)
	var track := Sound.current_music()
	var player: AudioStreamPlayer = Sound._only._music
	_check("the title has music", track != null and player.playing and player.bus == &"Music", track)
	Sound.heard.clear()
	title.get_node("%OpenSettings").pressed.emit()
	_check("buttons click", Sound.heard.get(&"ui_press") == 1, Sound.heard)
	title.queue_free()
	var level: Node = load(JUNGLE).instantiate()
	await process_frame
	await process_frame
	root.add_child(level)
	await _wait(5)
	_check("it carries on into the jungle", Sound.current_music() == track and player.stream == track, Sound.current_music())
	level.queue_free()
	await _wait(150)
	_check("and fades out where there is none", Sound.current_music() == null and not player.playing, player.volume_db)


func _scenes(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".tscn"):
			found.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		found.append_array(_scenes(folder.path_join(inner)))
	return found


## Just above the highest point over the middle of a piece.
func _top_of(piece: Node3D) -> Vector3:
	for x: float in [0.0, 0.3, -0.3, 0.6, -0.6, 1.0, -1.0]:
		var from := piece.global_position + piece.global_basis.x.normalized() * x + Vector3.UP * 8.0
		var hit := root.world_3d.direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 9.0, 1))
		if hit and piece.is_ancestor_of(hit.collider):
			return hit.position + Vector3.UP * 0.02
	return piece.global_position


func _tap(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await _wait(2)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await _wait(1)


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _check(what: String, ok: bool, got: Variant) -> void:
	print("%s  %s%s" % ["ok  " if ok else "FAIL", what, "" if ok else "  got: %s" % [got]])
	if not ok:
		failures += 1
