@tool
class_name GroundArea
extends Node3D
## A piece of walkable ground for a Ground node: a clearing, a ledge or a hole. Its height is the
## node's own height. Move or resize it, then press Rebuild on the Ground.

enum Kind {
	CLEARING, ## Blends into what is next to it, with banks rising round it.
	LEDGE, ## Level, with sheer sides.
	HOLE, ## Cut out of everything else. Put the node at the bottom.
}

@export var kind := Kind.CLEARING
## Half of its width and depth.
@export var size := Vector2(10, 8)
## A rectangle instead of an oval.
@export var square := false
@export var color := Color(0.13, 0.22, 0.05)
## 0 is bare, 1 is a meadow.
@export_range(0.0, 1.0) var grass := 1.0
## Height of the bumps, in metres.
@export var bumps := 0.12


## Metres to the edge. Negative inside.
func distance_at(x: float, z: float) -> float:
	var local := Vector2(x - position.x, z - position.z).rotated(rotation.y)
	if square:
		var out := local.abs() - size
		return out.max(Vector2.ZERO).length() + minf(maxf(out.x, out.y), 0.0)
	var reach := (local / size).length()
	return -minf(size.x, size.y) if reach < 0.01 else (reach - 1.0) * local.length() / reach


func height_at(_x: float, _z: float) -> float:
	return position.y
