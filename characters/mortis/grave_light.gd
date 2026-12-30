extends Node
## Mortis's ghost fire: it burns in the skull he carries and in the lantern on his crook. Both
## flare when he raises or commands the dead.

@export var mage: Mage
@export var model: Node3D

var _flare := 0.0

@onready var _palm: Flame = model.get_node("PalmFlame")
@onready var _lantern: Flame = model.get_node("LanternFlame")


func _ready() -> void:
	MageAnimator.hold(_palm, model, "palm")
	MageAnimator.hold(_lantern, model, "lantern")
	mage.acted.connect(_on_acted)


func _process(delta: float) -> void:
	_flare = move_toward(_flare, 0.0, delta)
	var blend := 1.0 - exp((-20.0 if _flare > 0.0 else -4.0) * delta)
	_palm.strength = lerpf(_palm.strength, 1.7 if _flare > 0.0 else 1.0, blend)
	_lantern.strength = lerpf(_lantern.strength, 1.35 if _flare > 0.0 else 1.0, blend)


func _on_acted(move: StringName) -> void:
	if move in [&"cast", &"send"]:
		_flare = 0.45
