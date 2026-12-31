@tool
extends EditorScenePostImport
## Runs when a mage's .glb is imported. Blender materials named ES_<name> are swapped for
## materials/<name>.tres, so the look can be edited in Godot without exporting again.

const FOLDER := "res://characters/base/materials/"


func _post_import(scene: Node) -> Object:
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		# The open right hand, for scenes without the staff. See empty_handed.gd.
		if node.name == "FreeHandMesh":
			node.hide()
		for i in node.mesh.get_surface_count():
			var material := node.mesh.surface_get_material(i)
			if not material:
				continue
			var path := FOLDER + material.resource_name.trim_prefix("ES_") + ".tres"
			if ResourceLoader.exists(path):
				node.mesh.surface_set_material(i, load(path))
			else:
				push_warning("No material for " + material.resource_name)
	return scene
