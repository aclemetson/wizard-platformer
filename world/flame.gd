extends MeshInstance3D
## A flame with a flickering light. Scale the node to size it.

@export var light_energy := 0.5

@onready var _light: OmniLight3D = $Light


func _process(_delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	_light.light_energy = light_energy * (1.0 + 0.12 * sin(time * 11.0) + 0.1 * sin(time * 17.3 + 1.0))
