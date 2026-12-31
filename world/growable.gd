class_name Growable
extends Node3D
## Soil that sprouts into a vine. Its leaves are platforms any mage can jump up.

signal grown

@export var grow_time := 0.9
@export var burst_scene: PackedScene

@onready var _sprout: Node3D = $Sprout
@onready var _stalk: Node3D = $Stalk
@onready var _leaves: Array[Node] = $Leaves.get_children()


func _ready() -> void:
	_stalk.hide()
	for leaf: Node3D in _leaves:
		leaf.hide()
		leaf.get_node("Collision").disabled = true


## Grown on an earlier visit.
func restore() -> void:
	remove_from_group("growable")
	_sprout.hide()
	_stalk.show()
	for leaf: Node3D in _leaves:
		leaf.show()
		leaf.get_node("Collision").disabled = false


func grow() -> void:
	if not is_in_group("growable"):
		return
	remove_from_group("growable")
	_sprout.hide()
	_stalk.show()
	_stalk.scale = Vector3(0.3, 0.01, 0.3)
	_burst(global_position)
	Sound.at(self, &"grow")
	var top: float = _leaves.map(func(leaf: Node3D) -> float: return leaf.position.y).max()
	var tween := create_tween().set_parallel()
	tween.tween_property(_stalk, "scale", Vector3.ONE, grow_time)
	# It winds its way up.
	tween.tween_property(_stalk, "rotation:y", 0.0, grow_time * 1.3).from(-2.5).set_ease(Tween.EASE_OUT).set_trans(
		Tween.TRANS_QUAD)
	for leaf: Node3D in _leaves:
		tween.tween_callback(_open_leaf.bind(leaf)).set_delay(grow_time * leaf.position.y / top)
	tween.chain().tween_callback(grown.emit)


func _open_leaf(leaf: Node3D) -> void:
	leaf.show()
	leaf.get_node("Collision").set_deferred("disabled", false)
	_burst(leaf.global_position)
	for part: Node3D in [leaf.get_node("Branch"), leaf.get_node("Mesh")]:
		part.scale = Vector3.ONE * 0.01
		create_tween().tween_property(part, "scale", Vector3.ONE, 0.25).set_trans(
			Tween.TRANS_BACK
		).set_ease(Tween.EASE_OUT)


func _burst(at: Vector3) -> void:
	var burst: Node3D = burst_scene.instantiate()
	add_child(burst)
	burst.global_position = at
