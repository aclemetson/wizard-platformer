class_name SunFlower
extends StaticBody3D
## A sleeping flower. Aria's burst of light wakes it, and it opens on what it holds: its Crystal
## child, if it has one.

signal bloomed

@export var open_time := 1.4

const OPEN_ANGLE := 1.25
const GLOW := 1.6

@onready var _petals: Array[Node] = $Visual.find_children("Petal*", "MeshInstance3D", true, false)


func _ready() -> void:
	if has_node("Crystal"):
		$Crystal.set_hidden(true)


## Woken on an earlier visit.
func restore() -> void:
	remove_from_group("lightable")
	for petal: Node3D in _petals:
		petal.quaternion = _opened(petal)
	$Glow.light_energy = GLOW
	if has_node("Crystal") and not $Crystal.is_queued_for_deletion():
		$Crystal.set_hidden(false)


func _opened(petal: Node3D) -> Quaternion:
	var outward := Vector3(petal.position.x, 0.0, petal.position.z).normalized()
	return Quaternion(Vector3.UP.cross(outward), OPEN_ANGLE)


func light_up() -> void:
	if not is_in_group("lightable"):
		return
	remove_from_group("lightable")
	bloomed.emit()
	Sound.at(self, &"bloom")
	for i in _petals.size():
		var petal: Node3D = _petals[i]
		create_tween().tween_property(petal, "quaternion", _opened(petal), open_time).set_delay(
			0.06 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_property($Glow, "light_energy", GLOW, open_time)
	if has_node("Crystal"):
		create_tween().tween_callback($Crystal.set_hidden.bind(false)).set_delay(open_time * 0.5)
