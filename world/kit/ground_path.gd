@tool
class_name GroundPath
extends Node3D
## A trail for a Ground node, through points that each have their own height.

@export var points: PackedVector3Array = []
@export var width := 5.0
@export var color := Color(0.2, 0.13, 0.065)
@export_range(0.0, 1.0) var grass := 0.12
@export var bumps := 0.05

var _height := 0.0


func distance_at(x: float, z: float) -> float:
	var best := INF
	var at := Vector2(x, z)
	for i in points.size() - 1:
		var a := Vector2(points[i].x, points[i].z)
		var b := Vector2(points[i + 1].x, points[i + 1].z)
		var t := clampf((at - a).dot(b - a) / a.distance_squared_to(b), 0.0, 1.0)
		var distance := at.distance_to(a.lerp(b, t))
		if distance < best:
			best = distance
			_height = lerpf(points[i].y, points[i + 1].y, t)
	return best - width / 2.0


## At the spot last measured.
func height_at(_x: float, _z: float) -> float:
	return _height
