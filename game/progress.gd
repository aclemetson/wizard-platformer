class_name Progress
## The saved game: where the party is, who is in play, and what each level remembers.
## Only on when the game is started from the title screen, so a level run with F6 is always fresh.

## Raise this when old saves can no longer be read as they are.
const VERSION := 1

## Tests point this somewhere else.
static var file := "user://progress.json"
static var is_on := false

static var _data := {}


## Whether there is a game to continue.
static func exists() -> bool:
	return not _read().is_empty()


static func start_new() -> void:
	_data = {version = VERSION, place = "", mage = "", levels = {}}
	is_on = true
	write()


## Picks up the saved game, or starts one if there is none.
static func resume() -> void:
	_data = _read()
	is_on = true
	if _data.is_empty():
		start_new()


static func stop() -> void:
	is_on = false


## The scene the party was last in, or "".
static func place() -> String:
	return (_data if is_on else _read()).get("place", "")


static func mage() -> String:
	return _data.get("mage", "") if is_on else ""


static func note_mage(who: String) -> void:
	if is_on:
		_data.mage = who
		write()


## What a level remembers. Change it in place, then call write().
static func of_level(path: String) -> Dictionary:
	if not is_on:
		return {}
	_data.place = path
	return _data.levels.get_or_add(path, {})


## The same, to look at from outside a level.
static func glance(path: String) -> Dictionary:
	return (_data if is_on else _read()).get("levels", {}).get(path, {})


static func write() -> void:
	if not is_on:
		return
	# Into another file first, so a crash halfway can't lose the old save.
	var fresh := FileAccess.open(file + ".new", FileAccess.WRITE)
	if not fresh:
		push_warning("Couldn't save: %s" % error_string(FileAccess.get_open_error()))
		return
	fresh.store_string(JSON.stringify(_data, "\t"))
	fresh.close()
	DirAccess.rename_absolute(file + ".new", file)


static func _read() -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	var reader := JSON.new()
	if reader.parse(FileAccess.get_file_as_string(file)) != OK or reader.data is not Dictionary:
		return {}
	var saved: Dictionary = reader.data
	if saved.get("version", 0) != VERSION or saved.get("levels") is not Dictionary:
		return {}
	return saved
