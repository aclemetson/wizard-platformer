class_name HealWisp
extends Node3D
## Carries drained life from an enemy to the party. The health arrives when the wisp does.

@export var flight_time := 0.4
@export var arc_height := 1.2

var party: Party
var healing := 1

var _time := 0.0

@onready var _from := global_position


func _process(delta: float) -> void:
	_time += delta
	var progress := minf(_time / flight_time, 1.0)
	# Follow whoever is in play, in case the player switches while it flies.
	var to := party.active.get_global_transform_interpolated().origin + Vector3.UP * 0.9
	global_position = _from.lerp(to, progress * progress)
	global_position.y += arc_height * sin(progress * PI)
	if progress >= 1.0:
		party.active.heal(healing)
		queue_free()
