extends SceneTree
## Rebuilds a level's ground without opening the editor.
## Run: godot --headless --path . --script res://world/kit/bake_ground.gd -- res://world/jungle/jungle.tscn


func _initialize() -> void:
	var level: Node = load(OS.get_cmdline_user_args()[0]).instantiate()
	for ground: Ground in level.find_children("*", "Ground"):
		ground.rebuild()
		print("rebuilt ", ground.data.resource_path)
	level.free()
	quit()
