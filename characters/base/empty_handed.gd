@tool
class_name EmptyHanded
extends Node3D
## A mage for scenes: no staff, nothing in the palm, and an open right hand instead of the one that
## grips. Every mage has a <mage>_empty_handed.tscn that puts this on their model. Give it hands that
## talk with BodyLanguage.give_to(), as Talk does.

## What only belongs to a mage who is out working magic.
const LEFT_BEHIND: Array[String] = ["StaffMesh", "LanternMesh", "PalmMesh", "SproutMesh", "GripMesh"]

## How far the clothes stand out in front of the breastbone, for a hand on the heart.
@export var chest_front := 0.12
## How far the top of the thighs is above the hips' height when sitting.
@export var lap_height := 0.13
## How far the chin is below the eyes.
@export var chin_drop := 0.145
## How far a sleeve stands out from the arm, and how thick a finger is from its bone to its pad.
@export var sleeve_depth := 0.07
@export var finger_depth := 0.009
## Gestures that don't suit what they wear.
@export var shy_of: Array[StringName] = []


func _ready() -> void:
	for mesh in LEFT_BEHIND:
		var found := find_child(mesh, true, false)
		if found:
			(found as Node3D).hide()
	(find_child("FreeHandMesh", true, false) as Node3D).show()
	# Everything beside the model is a light, a flame or sparks held in a hand.
	for thing in get_children():
		if thing is Node3D and thing.name != &"Model":
			if Engine.is_editor_hint():
				thing.hide()
			else:
				thing.free()
	if not Engine.is_editor_hint() and has_node("Cloth"):
		_drop_staff_springs()


## Cloth that swings from the staff has nothing left to hang from.
func _drop_staff_springs() -> void:
	var cloth: HangingCloth = $Cloth
	cloth.chains = PackedStringArray(Array(cloth.chains).filter(func(chain: String) -> bool: return not chain.begins_with("lantern")))
