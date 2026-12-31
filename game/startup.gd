extends Node
## Loaded before any scene. Tests run without a screen and always get the default settings.


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		Settings.load_saved()
