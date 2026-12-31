class_name TalkCamera
extends Camera3D
## Films a conversation. Talk tells it whom to show and how; it finds a clear place to stand on the
## same side of the two people talking as the master camera, so nobody seems to swap places, and it is
## never quite still.

## How a kind of shot is framed: distance, how far below the eyes it aims, and the lens in degrees.
const FRAMES := {
	&"close": [1.30, 0.055, 27.0],
	&"medium": [1.85, 0.20, 34.0],
}
## Metres per second towards the subject, normally and for a push in.
const DRIFT := 0.018
const PUSH := 0.085

## The faces of everybody who can be in a shot or in the way of one.
var faces: Array[MageFace] = []
## Everything is filmed from the side of the talk where this stands.
var master: Vector3

var subject: MageFace
var _place := Vector3.ZERO
var _way := Vector3.ZERO
var _aim := Vector3.ZERO
var _aim_goal := Vector3.ZERO
var _follows: Array[MageFace] = []
var _drop := 0.0
var _speed := DRIFT
var _age := 0.0


func _init() -> void:
	near = 0.05
	fov = 34.0


## One person, turned to `other`.
func show_one(who: MageFace, other: MageFace, kind := &"medium", pushes := false) -> void:
	var eyes := who.eye_position()
	var chest := _flat(who.model.global_basis.z)
	var ahead := chest
	if other:
		# They face each other, but nobody looks over their own shoulder.
		var way := _flat(other.eye_position() - eyes)
		ahead = ahead.rotated(Vector3.UP, clampf(ahead.signed_angle_to(way, Vector3.UP), -0.9, 0.9))
	var best := Vector3.ZERO
	var best_score := -INF
	for angle: float in [0.45, -0.45, 0.7, -0.7, 0.2, -0.2]:
		var place: Vector3 = eyes + ahead.rotated(Vector3.UP, angle) * FRAMES[kind][0] + Vector3.UP * 0.05
		var score := -absf(absf(angle) - 0.45)
		# Better on the wrong side than behind somebody's ear.
		score -= maxf(chest.angle_to(ahead.rotated(Vector3.UP, angle)) - 0.95, 0.0) * 8.0
		if other and _same_side(eyes, other.eye_position(), place):
			score += 2.0
		if _blocked(place, eyes, [who]):
			score -= 5.0
		if score > best_score:
			best_score = score
			best = place
	_begin(best, [who], FRAMES[kind][1], FRAMES[kind][2], pushes)


## Past somebody's shoulder.
func show_over(shoulder: MageFace, who: MageFace, pushes := false) -> void:
	var from := shoulder.eye_position()
	var eyes := who.eye_position()
	var way := _flat(eyes - from)
	var best := Vector3.ZERO
	var best_score := -INF
	for aside: float in [0.6, -0.6]:
		var place := from - way * 0.62 + way.cross(Vector3.UP) * aside + Vector3.UP * 0.12
		var score := 0.0
		if _same_side(eyes, from, place):
			score += 2.0
		if _blocked(place, eyes, [who, shoulder]):
			score -= 5.0
		if score > best_score:
			best_score = score
			best = place
	_begin(best, [who], 0.10, 30.0, pushes)


## Two people at once.
func show_two(one: MageFace, other: MageFace, pushes := false) -> void:
	var a := one.eye_position()
	var b := other.eye_position()
	var middle := (a + b) / 2.0
	var across := _flat(b - a).cross(Vector3.UP)
	var far := maxf((a.distance_to(b) / 2.0 + 0.42) / tan(deg_to_rad(31.0)), 1.5)
	var best := Vector3.ZERO
	var best_score := -INF
	var facing := _flat(one.model.global_basis.z + other.model.global_basis.z)
	for side: float in [1.0, -1.0]:
		for angle: float in [0.0, 0.3, -0.3]:
			var way := (across * side).rotated(Vector3.UP, angle)
			var place := middle + way * far + Vector3.UP * 0.08
			var score := way.dot(facing) * 2.0 - absf(angle)
			if _blocked(place, a, [one, other]) or _blocked(place, b, [one, other]):
				score -= 5.0
			if score > best_score:
				best_score = score
				best = place
	_begin(best, [one, other], 0.16, 36.0, pushes)


## What a camera in the scene sees.
func show_from(camera: Camera3D, pushes := false) -> void:
	_begin(camera.global_position, [], 0.0, camera.fov, pushes)
	_aim = camera.global_position - camera.global_basis.z * 4.0
	_aim_goal = _aim
	_way = -camera.global_basis.z
	_film(0.0)


## Whether somebody is in the picture, and not just a corner of it.
func shows(who: MageFace) -> bool:
	return current and is_position_in_frustum(who.eye_position() + Vector3.DOWN * 0.1) \
		and not _blocked(global_position, who.eye_position(), [who, subject])


func _process(delta: float) -> void:
	if current:
		_film(delta)


func _begin(place: Vector3, who: Array[MageFace], drop: float, lens_degrees: float, pushes: bool) -> void:
	_place = place
	_follows = who
	subject = who[0] if who else null
	_drop = drop
	fov = lens_degrees
	_speed = PUSH if pushes else DRIFT
	_age = 0.0
	_aim = _middle()
	_way = (_aim - place).normalized()
	if attributes is CameraAttributesPractical:
		# The room behind them goes soft.
		(attributes as CameraAttributesPractical).dof_blur_far_distance = place.distance_to(_aim) + 0.7 if who else 7.0
	make_current()
	_film(0.0)


func _middle() -> Vector3:
	var middle := Vector3.ZERO
	for who in _follows:
		middle += who.eye_position() / _follows.size()
	return middle + Vector3.DOWN * _drop


func _film(delta: float) -> void:
	_age += delta
	if _follows:
		_aim_goal = _middle()
	# Whoever holds the camera follows a moment later.
	_aim = _aim.lerp(_aim_goal, 1.0 - exp(-1.6 * delta))
	# It eases into the move, and never comes too near.
	var moved := _speed * (_age - 0.6 * (1.0 - exp(-_age / 0.6)))
	global_position = _place + _way * minf(moved, 0.6)
	look_at(_aim)
	rotate_object_local(Vector3.RIGHT, (sin(_age * 0.83) + sin(_age * 1.37 + 1.0) * 0.6) * 0.0014)
	rotate_object_local(Vector3.UP, (sin(_age * 0.61 + 2.0) + sin(_age * 1.13) * 0.6) * 0.0016)


func _same_side(a: Vector3, b: Vector3, place: Vector3) -> bool:
	return (b - a).cross(place - a).y * (b - a).cross(master - a).y > 0.0


## Whether anybody's head or shoulders are between the camera and what it films, or right beside it.
func _blocked(place: Vector3, target: Vector3, except: Array) -> bool:
	for face in faces:
		if face in except:
			continue
		var head := face.eye_position()
		var near_points := Geometry3D.get_closest_points_between_segments(place, target, head + Vector3.UP * 0.15, head + Vector3.DOWN * 0.5)
		if near_points[0].distance_to(near_points[1]) < 0.27 or place.distance_to(head) < 0.6:
			return true
	return false


static func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z).normalized()
