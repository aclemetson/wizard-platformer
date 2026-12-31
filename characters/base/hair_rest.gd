class_name HairRest
extends Resource
## What one mage's long hair and beard lie on: how far it is to their clothes, all around the neck
## and shoulders. Made by build_hair_rests.gd.

const REACH := 0.064

## How far each cell is from the clothes, in the pose the model was made in: a byte each, packed.
@export var field: PackedByteArray
@export var cells := Vector3i.ONE
## The box the cells fill.
@export var corner := Vector3.ZERO
@export var size := Vector3.ONE
## Hair above this height goes where the head goes, and below `rests` where the chest goes.
@export var loose := 1.4
@export var rests := 1.3
## The same for a beard. A short one stays on the chin: both are 0.
@export var beard_loose := 0.0
@export var beard_rests := 0.0

## How thick the arms are, sleeves and all: at the shoulder, the elbow and the wrist.
@export var arms := Vector3.ZERO

var _far: PackedByteArray
var _texture: ImageTexture3D


func distances() -> PackedByteArray:
	if _far.is_empty():
		_far = field.decompress(cells.x * cells.y * cells.z, FileAccess.COMPRESSION_ZSTD)
	return _far


func as_texture() -> ImageTexture3D:
	if not _texture:
		var slices: Array[Image] = []
		var slice := cells.x * cells.y
		for z in cells.z:
			slices.append(Image.create_from_data(cells.x, cells.y, false, Image.FORMAT_R8, distances().slice(z * slice, (z + 1) * slice)))
		_texture = ImageTexture3D.new()
		_texture.create(Image.FORMAT_R8, cells.x, cells.y, cells.z, false, slices)
	return _texture


## How far a point is from the clothes. Blends between cells like the graphics card.
func clothes(at: Vector3) -> float:
	var place := (at - corner) / size * Vector3(cells) - Vector3.ONE * 0.5
	var low := Vector3i(place.floor())
	var part := place - Vector3(low)
	var sum := 0.0
	var all := distances()
	for i in 8:
		var step := Vector3i(i & 1, (i >> 1) & 1, i >> 2)
		var cell := (low + step).clamp(Vector3i.ZERO, cells - Vector3i.ONE)
		var much := 1.0
		for axis in 3:
			much *= part[axis] if step[axis] else 1.0 - part[axis]
		sum += all[cell.x + cells.x * (cell.y + cells.y * cell.z)] * much
	return (sum / 127.5 - 1.0) * REACH


func way_out(at: Vector3) -> Vector3:
	var out := Vector3(0.0, 1e-8, 0.0)
	for side: Vector3 in [Vector3(1, -1, -1), Vector3(-1, -1, 1), Vector3(-1, 1, -1), Vector3(1, 1, 1)]:
		out += side * 0.006 * clothes(at + side * 0.006)
	return out.normalized()
