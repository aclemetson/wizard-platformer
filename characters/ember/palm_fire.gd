extends Node
## The flame in Ember's left hand. It burns full when standing, streams low when moving, and is
## what gets thrown: a cast empties the hand, then it lights again.

@export var mage: Mage
@export var model: Node3D

var _relight := 0.0

@onready var _flame: Flame = model.get_node("PalmFlame")


func _ready() -> void:
	MageAnimator.hold(_flame, model, "hand_L")
	mage.acted.connect(_on_acted)


func _process(delta: float) -> void:
	_relight -= delta
	var wanted := 1.0
	if _relight > 0.0:
		wanted = 0.0
	elif mage.is_dashing():
		wanted = 1.6
	elif not mage.is_grounded() or Vector2(mage.velocity.x, mage.velocity.z).length() > 1.0:
		wanted = 0.75
	_flame.strength = lerpf(_flame.strength, wanted, 1.0 - exp((-30.0 if wanted == 0.0 else -9.0) * delta))


func _on_acted(move: StringName) -> void:
	_relight = 0.35 if move == &"cast" else 0.0
