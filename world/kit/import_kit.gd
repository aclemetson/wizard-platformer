@tool
extends EditorScenePostImport
## Runs when a kit piece's .glb is imported. Blender materials named ES_<name> are swapped for
## materials/<name>.tres here, or the one the characters use. Small plants cast no shadow.

## Where to look for a material, first to last.
var folders: Array[String] = ["res://world/kit/materials/", "res://characters/base/materials/"]
const NO_SHADOW: Array[String] = ["grass", "foliage", "silk", "ooze", "glyph", "gem", "crack"]


func _post_import(scene: Node) -> Object:
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for i in node.mesh.get_surface_count():
			var material := node.mesh.surface_get_material(i)
			if not material:
				continue
			var kind := material.resource_name.trim_prefix("ES_")
			if kind in NO_SHADOW:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var found := false
			for folder in folders:
				if ResourceLoader.exists(folder + kind + ".tres"):
					node.mesh.surface_set_material(i, load(folder + kind + ".tres"))
					found = true
					break
			if not found:
				push_warning("No material for " + material.resource_name)
	return scene
