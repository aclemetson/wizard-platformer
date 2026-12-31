class_name StaffTrail
extends MeshInstance3D
## The streak of light a staff leaves as it swings, so each strike's path is easy to read.
## Kept relative to the mage, so running doesn't bend it.

const LIFE := 0.13
## How far down the staff the streak reaches, in metres from the tip.
const WIDTH := 0.42
## Curve pieces between two frames, so a fast swing still looks round.
const SMOOTHING := 5

@export var mage: Mage

var _delay := 0.0
var _left := 0.0
var _points: Array[Vector3] = [] # Tip and inner edge, in turn.
var _ages: Array[float] = []
var _ribbon := ImmediateMesh.new()


func _ready() -> void:
	mesh = _ribbon


func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED:
		_left = 0.0
		_clear()


## Draws the swing that lands after this many seconds, for as long as it takes.
func sweep(windup: float, seconds := 0.14) -> void:
	_clear()
	_delay = windup - 0.05
	_left = seconds


func _process(delta: float) -> void:
	if _left <= 0.0 and _ages.is_empty():
		return
	for i in _ages.size():
		_ages[i] += delta
	while not _ages.is_empty() and _ages[0] > LIFE:
		_ages.pop_front()
		_points.pop_front()
		_points.pop_front()
	_delay -= delta
	if _delay <= 0.0 and _left > 0.0:
		_left -= delta
		var tip := mage.staff_tip.global_transform
		var into := mage.global_transform.affine_inverse()
		_points.append(into * tip.origin)
		_points.append(into * (tip.origin - tip.basis.y.normalized() * WIDTH))
		_ages.append(0.0)
	_draw()


func _clear() -> void:
	_points.clear()
	_ages.clear()
	_ribbon.clear_surfaces()


func _draw() -> void:
	_ribbon.clear_surfaces()
	if _ages.size() < 2:
		return
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var last := _ages.size() - 1
	for i in last:
		for piece in SMOOTHING + (1 if i == last - 1 else 0):
			var t := float(piece) / SMOOTHING
			var fade := 1.0 - lerpf(_ages[i], _ages[i + 1], t) / LIFE
			for edge in 2:
				var color := mage.theme_color.lerp(Color.WHITE, 0.35 * fade)
				color.a = fade * (0.75 if edge == 0 else 0.0)
				_ribbon.surface_set_color(color)
				_ribbon.surface_add_vertex(_curve(edge, i, last, t))
	_ribbon.surface_end()


func _curve(edge: int, i: int, last: int, t: float) -> Vector3:
	var a := _points[i * 2 + edge]
	var b := _points[i * 2 + 2 + edge]
	return a.cubic_interpolate(b, _points[maxi(i - 1, 0) * 2 + edge],
		_points[mini(i + 2, last) * 2 + edge], t)
