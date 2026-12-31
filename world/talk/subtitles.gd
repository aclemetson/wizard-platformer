class_name Subtitles
extends CanvasLayer
## What a cutscene lays over the picture: black bars, the words being said, fades and skipping.

## Longer sentences are shown in parts, and nothing after a long silence is shown before it.
const LONGEST := 74
const LONG_SILENCE := 0.5

@onready var _words: Label = %Said
@onready var _name: Label = %Who
@onready var _black: ColorRect = %Black
@onready var _skip: ProgressBar = %Skip
@onready var _bars: Array[ColorRect] = [%Top, %Bottom]

var _parts: Array = []
var _shown := -1


func _ready() -> void:
	clear()
	_skip.modulate.a = 0.0


func open(seconds: float) -> void:
	_black.color.a = 1.0
	create_tween().tween_property(_black, "color:a", 0.0, seconds)


func close(seconds: float) -> void:
	clear()
	var tween := create_tween()
	tween.tween_property(_black, "color:a", 1.0, seconds)
	await tween.finished


func say(who: String, color: Color, line: String, silences := {}) -> void:
	_name.text = who
	_name.add_theme_color_override("font_color", color)
	_parts = _split(line, silences)
	_shown = -1
	follow(0)


## Shows the part of the line that the speaker has got to.
func follow(spoken: int) -> void:
	var at := 0
	while at + 1 < _parts.size() and spoken > _parts[at + 1][0]:
		at += 1
	if at != _shown and _parts:
		_shown = at
		_words.text = _parts[at][1]


func clear() -> void:
	_parts = []
	_words.text = ""
	_name.text = ""


func said() -> String:
	return _words.text


## How long the skip button has been held, from 0 to 1.
func show_skip(share: float) -> void:
	_skip.value = share
	_skip.modulate.a = move_toward(_skip.modulate.a, 1.0 if share > 0.0 else 0.0, 0.08)


## A line in parts that fit, as [where it starts, words]. They break at silences and where a sentence ends.
static func _split(line: String, silences: Dictionary) -> Array:
	var parts := []
	var from := 0
	for i in range(1, line.length() + 1):
		var sentence_ends := i < line.length() and line[i] == " " and line[i - 1] in ".!?"
		var waits: bool = silences.get(i, 0.0) >= LONG_SILENCE
		if i == line.length() or waits or (sentence_ends and _next_stop(line, i + 1) - from > LONGEST):
			_add_part(parts, line, from, i)
			from = i
	return parts


static func _next_stop(line: String, from: int) -> int:
	for i in range(from, line.length()):
		if line[i] in ".!?":
			return i + 1
	return line.length()


## Halves what is too long, at a comma if there is one near the middle.
static func _add_part(parts: Array, line: String, from: int, to: int) -> void:
	if to - from > LONGEST:
		var middle := (from + to) / 2.0
		var best := -1
		var best_off := INF
		for i in range(from + 8, to - 8):
			if line[i] == " ":
				var off := absf(i - middle) - (14.0 if line[i - 1] == "," else 0.0)
				if off < best_off:
					best_off = off
					best = i
		if best > 0:
			_add_part(parts, line, from, best)
			_add_part(parts, line, best + 1, to)
			return
	parts.append([from, line.substr(from, to - from).strip_edges()])
