class_name GuardianHints
extends Node
## The mages call out what they notice about the guardian. The mage who can open it speaks up soon
## after a phase begins, and says it outright if nobody has managed after a while.
## Practice lines, like the pub's: change them freely.

## Per phase: who, what they notice, and what they say when it takes too long.
const LINES: Array[Array] = [
	["Ember", "Those vines are bone dry. They'd go up like kindling!", "Burn all three knots: one in front, one on each side of its back!"],
	["Thicket", "It lowers its head before it runs. Watch its feet.", "When its feet glow green, call me. My roots will trip it."],
	["Aria", "That blight is pouring out of its heart. I can cleanse it.", "Let me clear a way through the blight. When its heart shines gold, I'll purify it!"],
]
const BOUNCED := ["Mortis", "We are hitting a rock. The rock is winning. Open it first."]
const OPENED := ["Wraith", "It's wide open! Everybody hit it!"]
const WON := ["Thicket", "The tree is fine. I checked."]
const FIRST_AFTER := 2.5
const PLAIN_AFTER := 20.0
const BOUNCES := 5

@export var fight: BossFight
@export var party: Party
@export var callout: Callout

var _phase := 0
var _time := 0.0
var _said := 0
var _bounces := 0
var _cheered := false


func _ready() -> void:
	fight.started.connect(_on_started)
	fight.won.connect(_on_won)


func _physics_process(delta: float) -> void:
	if not _phase or not fight.is_on() or fight.boss.state in [&"open", &"change", &"wake"]:
		return
	_time += delta
	var line := LINES[_phase - 1]
	if _said == 0 and _time > FIRST_AFTER:
		_said = 1
		_say(line[0], line[1])
	elif _time > PLAIN_AFTER:
		_time = 0.0
		_said = 1
		_say(line[0], line[2])


func _on_started(boss: Boss) -> void:
	callout.clear()
	_bounces = 0
	_on_phase(boss.phase)
	boss.phase_changed.connect(_on_phase)
	boss.bounced.connect(_on_bounced)
	(boss as Guardian).opened.connect(_on_opened)


func _on_won() -> void:
	_phase = 0
	callout.clear()
	await get_tree().create_timer(3.0, false).timeout
	if not _phase: # Not if another fight has begun.
		_say(WON[0], WON[1])


func _on_phase(phase: int) -> void:
	_phase = phase
	_time = 0.0
	_said = 0


func _on_opened() -> void:
	_time = 0.0
	_said = 1 # They know how now.
	if not _cheered:
		_cheered = true
		_say(OPENED[0], OPENED[1])


func _on_bounced() -> void:
	_bounces += 1
	if _bounces == BOUNCES and not callout.is_showing():
		_say(BOUNCED[0], BOUNCED[1])
	elif _bounces > BOUNCES * 3:
		_bounces = 0


func _say(who: String, words: String) -> void:
	callout.say(party.get_node(who), words)
