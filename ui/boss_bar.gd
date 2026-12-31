class_name BossBar
extends CanvasLayer
## A boss's name and health along the top of the screen, with a notch where each phase ends.

@onready var _rows: Control = $Rows
@onready var _title: Label = $Rows/Title
@onready var _bar: ProgressBar = $Rows/Bar


func _ready() -> void:
	hide()


func watch(boss: Boss, title: String) -> void:
	_title.text = title
	_bar.max_value = boss.full_health()
	_bar.value = boss.health
	boss.health_changed.connect(_show_health)
	for notch in _bar.get_children():
		notch.free()
	for i in range(1, boss.phases):
		var notch := ColorRect.new()
		notch.color = Color(0.08, 0.07, 0.16)
		notch.anchor_left = float(i) / boss.phases
		notch.anchor_right = notch.anchor_left
		notch.anchor_bottom = 1.0
		notch.offset_left = -2.0
		notch.offset_right = 2.0
		notch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar.add_child(notch)
	_rows.modulate.a = 1.0
	show()


func leave() -> void:
	var tween := create_tween()
	tween.tween_property(_rows, "modulate:a", 0.0, 1.0)
	tween.tween_callback(hide)


func _show_health(health: int) -> void:
	create_tween().tween_property(_bar, "value", float(health), 0.15)
