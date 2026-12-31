class_name LevelMemory
extends RefCounted
## Keeps what was done in a level in the saved game, and puts it back on the next visit.
## Everything it keeps has a restore() that shows it as already done.

## What is kept, and the signal that says it is done.
const KINDS: Dictionary[String, StringName] = {
	"SinkingDoor": &"opened",
	"Burnable": &"burned",
	"CrackedWall": &"smashed",
	"Corruption": &"purified",
	"Growable": &"grown",
	"EnemySpawn": &"beaten",
	"Crystal": &"collected",
	"SunFlower": &"bloomed", # After its crystal, which may be gone already.
}

var _level: Node
var _kept: Dictionary


func _init(level: Node, leave_out: Array[Node]) -> void:
	_level = level
	_kept = Progress.of_level(level.scene_file_path)
	var done: Array = _kept.get_or_add("done", [])
	for kind in KINDS:
		for thing in level.find_children("*", kind, true, false):
			if thing in leave_out or (thing is EnemySpawn and thing.respawn_delay > 0.0):
				continue
			var path := String(level.get_path_to(thing))
			if path in done:
				thing.restore()
			else:
				thing.connect(KINDS[kind], _keep.bind(path), CONNECT_ONE_SHOT)


## The area to start in, or null.
func area() -> LevelArea:
	return _level.get_node_or_null(NodePath(_kept.get("area", ""))) as LevelArea


func keep_area(area: LevelArea) -> void:
	_kept.area = String(_level.get_path_to(area))
	Progress.write()


func keep_count(found: int, total: int) -> void:
	_kept.found = found
	_kept.total = total
	Progress.write()


func keep_finished() -> void:
	_kept.finished = true
	Progress.write()


func _keep(path: String) -> void:
	_kept.done.append(path)
	Progress.write()
