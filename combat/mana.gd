class_name Mana
extends Node
## One mage's magic supply. It refills on its own, including while that mage is out of play.

## A spell was tried without enough mana.
signal refused

@export var maximum := 100.0
@export var regen_per_second := 25.0
## Pause after spending before the refill starts.
@export var regen_delay := 0.6

var _delay_left := 0.0

@onready var current := maximum


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # Its mage is disabled while out of play.


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	_delay_left -= delta
	if _delay_left <= 0.0:
		current = minf(current + regen_per_second * delta, maximum)


## Takes the cost and returns true, or takes nothing if there isn't enough.
func spend(cost: float) -> bool:
	if current < cost:
		refused.emit()
		return false
	current -= cost
	_delay_left = regen_delay
	return true


## For a spell that was called off.
func give_back(cost: float) -> void:
	current = minf(current + cost, maximum)
