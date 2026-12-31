class_name ProjectionView
extends CanvasLayer
## What the player sees while they walk a decoy: the world dims to violet, the steps that are left,
## and a ring on the ground where it will stand.

const LEFT := Color(0.86, 0.7, 1.0)
const USED := Color(0.08, 0.07, 0.16, 0.7)
const PIP := Vector2(20, 9)
const PIP_GAP := 5.0

## Set by the caster.
var steps := 13

var _left := 0.0

@onready var _pips: Control = %Pips
@onready var _hint: Label = %Hint
@onready var _mark: MeshInstance3D = $Mark


func _ready() -> void:
	_left = steps
	_pips.draw.connect(_draw_pips)
	_mark.hide()
	create_tween().tween_property($Dim, "modulate:a", 1.0, 0.2).from(0.0)
	_hint.text = "%s: leave it here      %s: call it off" % [
		Settings.name_of(Settings.key_for(&"ability")), Settings.name_of(Settings.key_for(&"special"))]


func show_state(left: float, decoy: Decoy) -> void:
	_left = left
	_pips.queue_redraw()
	_mark.show()
	_mark.global_position = decoy.footing + Vector3.UP * 0.06
	_mark.rotate_y(0.03)


func _draw_pips() -> void:
	var from := -Vector2(steps * (PIP.x + PIP_GAP) - PIP_GAP, 0.0) / 2.0 + _pips.size / 2.0
	for i in steps:
		var box := Rect2(from + Vector2(i * (PIP.x + PIP_GAP), 0.0), PIP)
		_pips.draw_rect(box, USED)
		box.size.x *= clampf(_left - i, 0.0, 1.0)
		_pips.draw_rect(box, LEFT)
