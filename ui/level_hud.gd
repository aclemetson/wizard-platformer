extends CanvasLayer
## Counts the level's crystals, names each area on the way in, and says when it is done.

@export var level: Level

const GEM := Color(0.4, 0.92, 1.0)
const EMPTY := Color(0.08, 0.07, 0.16, 0.6)

var _title: Tween

@onready var _count: Label = $Counter/Count
@onready var _icon: Control = $Counter/Icon
@onready var _banner: Label = $Banner
@onready var _under: Label = $Banner/Under


func _ready() -> void:
	_banner.modulate.a = 0.0
	_icon.draw.connect(_draw_gem)
	level.crystals_changed.connect(_show_count)
	level.area_entered.connect(func(area: LevelArea) -> void: _say(area.title, "", 1.8))
	level.finished.connect(func(found: int, total: int) -> void:
		_say("Level complete!", "%d of %d crystals found" % [found, total], 8.0))


func _show_count(found: int, total: int) -> void:
	$Counter.visible = total > 0 # Some places have nothing to collect.
	_count.text = "%d / %d" % [found, total]
	if found > 0:
		_icon.pivot_offset = _icon.size / 2.0
		create_tween().tween_property(_icon, "scale", Vector2.ONE, 0.5).from(Vector2.ONE * 1.9).set_trans(
			Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _say(text: String, under: String, seconds: float) -> void:
	if text.is_empty():
		return
	_banner.text = text
	_under.text = under
	if _title:
		_title.kill()
	_title = create_tween()
	_title.tween_property(_banner, "modulate:a", 1.0, 0.4)
	_title.tween_interval(seconds)
	_title.tween_property(_banner, "modulate:a", 0.0, 0.8)


func _draw_gem() -> void:
	var middle := _icon.size / 2.0
	var tall := middle.y
	var points: PackedVector2Array = [Vector2(0, -tall), Vector2(tall * 0.55, -tall * 0.3), Vector2(tall * 0.55, tall * 0.35),
		Vector2(0, tall), Vector2(-tall * 0.55, tall * 0.35), Vector2(-tall * 0.55, -tall * 0.3)]
	for i in points.size():
		points[i] += middle
	_icon.draw_colored_polygon(points, GEM)
	_icon.draw_colored_polygon([points[0], points[1], points[2], points[3]], GEM.darkened(0.28))
	points.append(points[0])
	_icon.draw_polyline(points, EMPTY, 3.0, true)
