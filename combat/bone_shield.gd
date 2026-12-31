class_name BoneShield
extends Node3D
## Old bones circling a mage. A hit breaks one of them instead of hurting him.

const HELPER := preload("res://combat/bones/helper.glb")
const PARTS: Array[String] = ["Skull", "LegL", "ArmL", "LegR", "ArmR"]
const CRUMBLE := preload("res://combat/bones/crumble_burst.tscn")
const SHARD := preload("res://combat/bone_shard.tscn")

@export var lifetime := 7.0
## They rattle for this long before they fall.
@export var warning_time := 1.5
@export var radius := 0.95
@export var height := 0.95
@export var turns_per_second := 0.55
## One blow can touch a mage for several ticks. It only costs one bone.
@export var blow_time := 0.6
@export var fling_range := 9.0

var _bones: Array[Node3D] = []
var _angle := 0.0
var _grown := 0.0
var _blow_left := 0.0


func _ready() -> void:
	var helper: Node = HELPER.instantiate()
	for part in PARTS:
		var piece: MeshInstance3D = helper.find_child(part, true, false).duplicate()
		var bone := Node3D.new()
		# Hung by its middle, so it tumbles about itself.
		var size := 0.85 if part == "Skull" else 1.7
		piece.transform = Transform3D(Basis.from_scale(Vector3.ONE * size), -piece.get_aabb().get_center() * size)
		piece.layers = 2
		bone.add_child(piece)
		add_child(bone)
		_bones.append(bone)
	helper.free()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	lifetime -= delta
	_blow_left -= delta
	if lifetime <= 0.0:
		crumble()
		return
	_grown = move_toward(_grown, 1.0, delta * 3.2)
	_angle += TAU * turns_per_second * delta
	var out := ease(_grown, 0.4)
	var rattle := 0.05 if lifetime < warning_time else 0.0
	for i in _bones.size():
		var angle := _angle + TAU * i / _bones.size()
		var bob := 0.12 * sin(_angle * 2.0 + i * 1.7)
		_bones[i].position = Vector3(cos(angle) * radius * out, lerpf(-0.4, height, out) + bob, sin(angle) * radius * out) \
			+ Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * rattle
		_bones[i].rotation = Vector3(_angle * 1.3 + i, -angle, 0.5 * sin(_angle + i))


func is_up() -> bool:
	return is_physics_processing()


## Takes a hit. False once there is nothing left to take it with.
func absorb() -> bool:
	if _blow_left > 0.0:
		return true
	if not is_up() or _bones.is_empty():
		return false
	_blow_left = blow_time
	var broken: Node3D = _bones.pop_back()
	_puff(broken.global_position)
	Sound.at(self, &"bone_break")
	broken.queue_free()
	HitPause.play(get_tree())
	return true


## Every bone goes for somebody in reach, and the rest fly straight outwards.
func fling() -> void:
	var targets := get_tree().get_nodes_in_group("damageable").filter(func(target: Node3D) -> bool:
		return target.global_position.distance_to(global_position) < fling_range \
			and not (target is Enemy and target.is_charmed()))
	targets.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	for i in _bones.size():
		var bone := _bones[i]
		var shard: BoneShard = SHARD.instantiate()
		var direction := bone.global_position - global_position
		direction.y = 0.0
		if targets:
			var target: Node3D = targets[i % targets.size()]
			var marker: Node3D = target.get_node_or_null("AimPoint")
			direction = (marker if marker else target).global_position - bone.global_position
			if not marker:
				direction.y += 0.4
		shard.direction = direction.normalized()
		# From above his shoulder, not from behind something he is standing beside.
		shard.position = get_parent().get_parent().to_local(bone.global_position)
		get_parent().get_parent().add_child(shard)
		shard.show_bone(bone)
	_end()


func crumble() -> void:
	if not is_up():
		return
	for bone in _bones:
		_puff(bone.global_position)
	_end()


func _end() -> void:
	_bones.clear()
	set_physics_process(false)
	queue_free()


func _puff(at: Vector3) -> void:
	var world := get_parent().get_parent() as Node3D
	var burst: Node3D = CRUMBLE.instantiate()
	burst.position = world.to_local(at)
	burst.scale = Vector3.ONE * 0.5
	world.add_child.call_deferred(burst)
