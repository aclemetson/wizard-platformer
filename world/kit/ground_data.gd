@tool
class_name GroundData
extends Resource
## What a Ground node worked out, so that a level doesn't have to do it again each time it loads.

@export var origin := Vector2.ZERO
@export var cell := 1.0
@export var columns := 0
@export var rows := 0
@export var heights: PackedFloat32Array
## Metres to the nearest walkable ground. Negative on it.
@export var distances: PackedFloat32Array
@export var grass: PackedFloat32Array
@export var mesh: ArrayMesh


func height_at(x: float, z: float) -> float:
	return _sample(heights, x, z)


func _sample(values: PackedFloat32Array, x: float, z: float) -> float:
	var u := clampf((x - origin.x) / cell, 0.0, columns - 1.001)
	var v := clampf((z - origin.y) / cell, 0.0, rows - 1.001)
	var i := int(v) * columns + int(u)
	return lerpf(lerpf(values[i], values[i + 1], fmod(u, 1.0)),
		lerpf(values[i + columns], values[i + columns + 1], fmod(u, 1.0)), fmod(v, 1.0))
