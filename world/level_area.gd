class_name LevelArea
extends Area3D
## A named part of a level. Walking in shows its title, sets the mood of the light, and makes its
## Return marker the place to come back to after a fall.

@export var title := ""
@export var fog_color := Color(0.42, 0.56, 0.5)
@export var fog_density := 0.012
@export var ambient_energy := 1.0
