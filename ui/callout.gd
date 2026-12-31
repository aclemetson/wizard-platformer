class_name Callout
extends CanvasLayer
## A short line one of the mages calls out while playing, wherever they are. A new one replaces
## the last.

@export var shown_for := 4.5

var _tween: Tween

@onready var _line: Control = $Line
@onready var _who: Label = $Line/Who
@onready var _words: Label = $Line/Words


func _ready() -> void:
	_line.modulate.a = 0.0


func say(mage: Mage, words: String) -> void:
	_who.text = mage.name
	_who.modulate = mage.theme_color
	_words.text = words
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_line, "modulate:a", 1.0, 0.2)
	_tween.tween_interval(shown_for)
	_tween.tween_property(_line, "modulate:a", 0.0, 0.5)


func clear() -> void:
	if _tween:
		_tween.kill()
	_line.modulate.a = 0.0


func is_showing() -> bool:
	return _line.modulate.a > 0.0
