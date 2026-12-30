class_name Growable
extends Node3D
## Soil that sprouts into a vine. Its leaves are platforms any mage can jump up.

signal grown

@export var grow_time := 0.9

@onready var _sprout: Node3D = $Sprout
@onready var _stalk: Node3D = $Stalk
@onready var _leaves: Array[Node] = $Leaves.get_children()


func _ready() -> void:
	_stalk.hide()
	for leaf: Node3D in _leaves:
		leaf.hide()
		leaf.get_node("Collision").disabled = true


func grow() -> void:
	if not is_in_group("growable"):
		return
	remove_from_group("growable")
	_sprout.hide()
	_stalk.show()
	_stalk.scale = Vector3(1.0, 0.01, 1.0)
	var top: float = _leaves.map(func(leaf: Node3D) -> float: return leaf.position.y).max()
	var tween := create_tween().set_parallel()
	tween.tween_property(_stalk, "scale", Vector3.ONE, grow_time)
	for leaf: Node3D in _leaves:
		tween.tween_callback(_open_leaf.bind(leaf)).set_delay(grow_time * leaf.position.y / top)
	tween.chain().tween_callback(grown.emit)


func _open_leaf(leaf: Node3D) -> void:
	leaf.show()
	leaf.get_node("Collision").set_deferred("disabled", false)
	var mesh: Node3D = leaf.get_node("Mesh")
	mesh.scale = Vector3.ONE * 0.01
	create_tween().tween_property(mesh, "scale", Vector3.ONE, 0.25).set_trans(
		Tween.TRANS_BACK
	).set_ease(Tween.EASE_OUT)
