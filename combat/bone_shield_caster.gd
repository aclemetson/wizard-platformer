class_name BoneShieldCaster
extends Node
## First press: bones come up out of the ground and circle the mage. Each one takes a hit for him.
## Second press flings what is left of them at whoever is near, for free.

@export var mage: Mage
@export var shield_scene: PackedScene
@export var mana_cost := 35.0
## Too soon after raising it, a press does nothing, so a double tap doesn't waste it.
@export var hold_time := 0.45

var _shield: BoneShield
var _held_for := 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED and is_instance_valid(_shield):
		_shield.crumble()


func _physics_process(delta: float) -> void:
	_held_for += delta


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ability") or not mage.is_active:
		return
	if is_instance_valid(_shield) and _shield.is_up():
		if _held_for >= hold_time:
			_shield.fling()
			Sound.at(mage, &"whoosh")
			mage.acted.emit(&"send")
	elif mage.mana.spend(mana_cost):
		_raise()


func _raise() -> void:
	_held_for = 0.0
	_shield = shield_scene.instantiate()
	mage.add_child(_shield)
	mage.guard = _shield
	mage.acted.emit(&"ward")
	Sound.at(mage, &"bones", 2.0)
