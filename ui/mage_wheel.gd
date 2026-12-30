class_name MageWheel
extends Control
## Hold the switch button to open, point at a mage with the mouse or right stick, let go to
## switch. A quick tap goes to the next mage without opening. Time crawls while it is open.

## How slow the game runs while the wheel is open.
@export_range(0.01, 1.0) var slow_motion := 0.15
## Holding longer than this opens the wheel. Real seconds.
@export var hold_time := 0.2
## Mouse travel needed before anyone is picked, and the most it counts, in pixels.
@export var dead_zone := 35.0
@export var pointer_limit := 110.0

const INNER_RADIUS := 85.0
const OUTER_RADIUS := 215.0
const PICKED_GROWTH := 22.0
const GAP := 0.035
const BLOCKED: Array[StringName] = [&"attack", &"special", &"ability", &"switch_previous"]
const BACK_COLOR := Color(0.08, 0.07, 0.16, 0.82)
const MANA_COLOR := Color(0.35, 0.6, 1.0)

## Set by the HUD.
var party: Party
var is_open := false

var _holding := false
var _held_for := 0.0
var _pointer := Vector2.ZERO
var _grown := 0.0


func _ready() -> void:
	hide()


func _exit_tree() -> void:
	GameSpeed.restore(&"wheel")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel()


func _process(delta: float) -> void:
	var real_delta := delta / Engine.time_scale
	if _holding and not is_open:
		_held_for += real_delta
		if _held_for >= hold_time:
			_open()
	if is_open:
		_grown = minf(_grown + real_delta * 8.0, 1.0)
		var stick := Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
		if stick.length() > 0.5:
			_pointer = stick.normalized() * pointer_limit
		queue_redraw()


# Before the camera and the spells see it, so they don't react while the wheel is open.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("switch_character"):
		_holding = true
		_held_for = 0.0
		get_viewport().set_input_as_handled()
	elif event.is_action_released("switch_character"):
		_let_go()
	elif is_open:
		if event is InputEventMouseMotion:
			_pointer = (_pointer + event.screen_relative).limit_length(pointer_limit)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("release_mouse"):
			cancel()
			get_viewport().set_input_as_handled()
		elif BLOCKED.any(func(action: StringName) -> bool: return event.is_action(action)):
			get_viewport().set_input_as_handled()


## Closes without switching. Letting go of the button afterwards does nothing.
func cancel() -> void:
	_holding = false
	_close()


## The mage pointed at, or null.
func picked() -> Mage:
	if _pointer.length() < dead_zone:
		return null
	var slice := TAU / party.mages.size()
	var turn := fposmod(_pointer.angle() + PI / 2.0 + slice / 2.0, TAU)
	return party.mages[int(turn / slice) % party.mages.size()]


func _let_go() -> void:
	if not _holding:
		return
	_holding = false
	if not is_open:
		party.switch_to_next()
		return
	var choice := picked()
	_close()
	if choice:
		party.switch_to(choice)


func _open() -> void:
	is_open = true
	_pointer = Vector2.ZERO
	_grown = 0.0
	party.camera_rig.look_enabled = false
	GameSpeed.slow(&"wheel", slow_motion)
	show()


func _close() -> void:
	if not is_open:
		return
	is_open = false
	party.camera_rig.look_enabled = true
	GameSpeed.restore(&"wheel")
	hide()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.05, 0.35 * _grown))
	var centre := size / 2.0
	var grow := lerpf(0.8, 1.0, ease(_grown, 0.4))
	draw_set_transform(centre, 0.0, Vector2.ONE * grow)
	var slice := TAU / party.mages.size()
	var choice := picked()
	for i in party.mages.size():
		var mage := party.mages[i]
		_draw_wedge(mage, i * slice - PI / 2.0, slice, mage == choice)
	draw_circle(_pointer * (INNER_RADIUS - 20.0) / pointer_limit, 6.0, Color.WHITE)


func _draw_wedge(mage: Mage, middle: float, slice: float, is_picked: bool) -> void:
	var outer := OUTER_RADIUS + (PICKED_GROWTH if is_picked else 0.0)
	var from := middle - slice / 2.0 + GAP
	var to := middle + slice / 2.0 - GAP
	var points := PackedVector2Array()
	for step in 17:
		points.append(Vector2.from_angle(lerpf(from, to, step / 16.0)) * outer)
	for step in 17:
		points.append(Vector2.from_angle(lerpf(to, from, step / 16.0)) * INNER_RADIUS)
	draw_colored_polygon(points, mage.theme_color.darkened(0.35) if is_picked else BACK_COLOR)
	if mage == party.active: # A bright inner rim marks who is in play.
		draw_arc(Vector2.ZERO, INNER_RADIUS + 4.0, from, to, 24, mage.theme_color, 8.0)

	var spot := Vector2.from_angle(middle) * (INNER_RADIUS + outer) / 2.0
	var font := get_theme_default_font()
	var text_color := Color.WHITE if is_picked else mage.theme_color
	var text_at := spot + Vector2(-70.0, 2.0)
	draw_string_outline(font, text_at, mage.name, HORIZONTAL_ALIGNMENT_CENTER, 140.0, 24, 6, BACK_COLOR)
	draw_string(font, text_at, mage.name, HORIZONTAL_ALIGNMENT_CENTER, 140.0, 24, text_color)
	var bar := Rect2(spot + Vector2(-38.0, 14.0), Vector2(76.0, 8.0))
	draw_rect(bar, Color(0.0, 0.0, 0.0, 0.6))
	bar.size.x *= mage.mana.current / mage.mana.maximum
	draw_rect(bar, MANA_COLOR)
