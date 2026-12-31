class_name Vanish
extends Node
## A dodge makes Wraith fade out for a moment. Enemies lose her and go for a decoy, if there is
## one. Anything she does brings her back, and she can't do it again right away.

const LOOK := preload("res://combat/illusion/illusion.tres")
const SMOKE := preload("res://combat/illusion/smoke_burst.tscn")

@export var mage: Mage
@export var model: Node3D
@export var duration := 1.3
@export var cooldown := 2.6
## How much of her is left to see, for the player's sake.
@export_range(0.0, 1.0) var faintest := 0.3

var _left := 0.0
var _cooldown_left := 0.0
var _look: ShaderMaterial = LOOK.duplicate()
var _worn: Dictionary[MeshInstance3D, Material] = {}


func _ready() -> void:
	mage.acted.connect(_on_acted)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED:
		_appear(false)


func _physics_process(delta: float) -> void:
	_cooldown_left -= delta
	if not mage.is_unseen:
		return
	_left -= delta
	# Gone at once, back gradually.
	_look.set_shader_parameter(&"solid", lerpf(1.0, faintest, clampf(_left / 0.3, 0.0, 1.0)))
	if _left <= 0.0:
		_appear(false)


func _on_acted(move: StringName) -> void:
	if move != &"dodge" and move != &"backstep":
		_appear(true)
	elif _cooldown_left <= 0.0:
		_disappear()


func _disappear() -> void:
	_cooldown_left = cooldown
	_left = duration
	mage.is_unseen = true
	_look.set_shader_parameter(&"solid", faintest)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		_worn[mesh] = mesh.material_override
		mesh.material_override = _look
	_puff()


func _appear(with_smoke: bool) -> void:
	if not mage.is_unseen:
		return
	mage.is_unseen = false
	for mesh in _worn:
		mesh.material_override = _worn[mesh]
	_worn.clear()
	if with_smoke:
		_puff()


func _puff() -> void:
	var smoke: Node3D = SMOKE.instantiate()
	smoke.position = mage.position
	mage.get_parent().add_child(smoke)
