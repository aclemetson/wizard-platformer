class_name HitFlash
## Turns a model white for an instant when it is hit.

static var _white: StandardMaterial3D


static func play(visual: Node3D, duration := 0.08) -> void:
	if _white == null:
		_white = StandardMaterial3D.new()
		_white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_set_overlay(visual, _white)
	visual.create_tween().tween_callback(_set_overlay.bind(visual, null)).set_delay(duration)


static func _set_overlay(visual: Node3D, material: Material) -> void:
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = material
