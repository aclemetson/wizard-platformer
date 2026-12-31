class_name MageSounds
extends Node
## Footsteps, landings and the rustle of clothes. Spells and swings bring their own sounds.

@export var mage: Mage

var _was_grounded := true
var _fall_speed := 0.0
## A level sets its mage down as it opens. That isn't a landing.
var _quiet_left := 0.6


func _ready() -> void:
	mage.stepped.connect(_on_stepped)
	mage.acted.connect(_on_acted)


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENABLED and mage: # Switched in, maybe in mid-air.
		_was_grounded = mage.is_grounded()
		_fall_speed = 0.0


func _physics_process(delta: float) -> void:
	_quiet_left -= delta
	var grounded := mage.is_grounded()
	if grounded and not _was_grounded and _fall_speed > 3.0 and _quiet_left <= 0.0:
		var weight := clampf(_fall_speed / 18.0, 0.0, 1.0)
		Sound.at(mage, &"land", lerpf(-8.0, 2.0, weight), lerpf(1.1, 0.9, weight))
		Sound.at(mage, "step_" + Surface.below(mage), 3.0)
	elif not grounded and _was_grounded and mage.velocity.y > 6.0:
		Sound.at(mage, &"jump")
	_was_grounded = grounded
	_fall_speed = -mage.velocity.y


func _on_stepped() -> void:
	Sound.at(mage, "step_" + Surface.below(mage))


func _on_acted(move: StringName) -> void:
	if move == &"dodge" or move == &"backstep":
		Sound.at(mage, &"dodge")
