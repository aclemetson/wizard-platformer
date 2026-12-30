class_name Spore
extends Node3D
## Sails in a high arc to a marked spot and bursts there. Slow enough to walk out of the way.
## Aria's light knocks it out of the air.

const POOF := preload("res://enemies/effects/spore_burst.tscn")
const FIZZLE := preload("res://enemies/effects/spore_fizzle.tscn")

@export var flight_time := 1.15
@export var arc_height := 2.2
@export var radius := 1.4
@export var push := 7.0

var from := Vector3.ZERO
var to := Vector3.ZERO
var damage := 1
## Thrown by a charmed one.
var hits_enemies := false

var _time := 0.0

@onready var _ball: Node3D = $Ball
@onready var _mark: MeshInstance3D = $Mark


func _ready() -> void:
	# Someone in the air is still aimed at on the ground below them.
	var ground := _ray(to + Vector3.UP * 0.5, to + Vector3.DOWN * 6.0)
	if ground:
		to = ground.position
	_mark.top_level = true
	_mark.global_position = to + Vector3.UP * 0.05
	_mark.scale = Vector3.ONE * 0.01
	create_tween().tween_property(_mark, "scale", Vector3.ONE * radius, flight_time * 0.5).set_trans(
		Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	global_position = from
	reset_physics_interpolation()


func _process(delta: float) -> void:
	_ball.rotation += Vector3(3.0, 2.0, 0.0) * delta
	_ball.scale = Vector3.ONE * (1.0 + 0.12 * sin(_time * 18.0))
	_mark.set_instance_shader_parameter(&"strength", 0.45 + 0.4 * sin(_time * _time * 14.0))


func _physics_process(delta: float) -> void:
	_time += delta
	var t := minf(_time / flight_time, 1.0)
	var next := from.lerp(to, t) + Vector3.UP * arc_height * 4.0 * t * (1.0 - t)
	var wall := _ray(global_position, next)
	if wall:
		global_position = wall.position
		_land()
		return
	global_position = next
	if t >= 1.0:
		_land()


## Knocked away before it could land.
func swat() -> void:
	_leave(FIZZLE)


func _land() -> void:
	for body: Node3D in get_tree().get_nodes_in_group("enemies" if hits_enemies else "mages"):
		var offset := body.global_position - global_position
		if absf(offset.y) > 1.5 or not body.can_process() or (body is Enemy and body.is_charmed()):
			continue
		offset.y = 0.0
		if offset.length() < radius:
			body.take_damage(damage, offset.normalized() * push + Vector3.UP * 4.0)
	_leave(POOF)


func _leave(burst_scene: PackedScene) -> void:
	var burst: Node3D = burst_scene.instantiate()
	burst.position = position
	get_parent().add_child(burst)
	queue_free()


func _ray(start: Vector3, end: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start, end, 1))
