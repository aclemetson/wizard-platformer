extends CanvasLayer
## Shows the party's health and the active mage's name and mana. The bar flashes when a spell can't be paid for.

@export var party: Party

const HEALTH_FULL := Color(0.95, 0.3, 0.35)
const HEALTH_EMPTY := Color(0.08, 0.07, 0.16, 0.75)

var _flash: Tween

@onready var _name_label: Label = $Panel/Rows/MageName
@onready var _pips: HBoxContainer = $Panel/Rows/Health
@onready var _bar: ProgressBar = $Panel/Rows/ManaBar


func _ready() -> void:
	party.switched.connect(_show_mage)
	for mage in party.mages:
		mage.mana.refused.connect(_on_refused)
	_show_mage(party.active)
	for i in party.max_health:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(28, 14)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pips.add_child(pip)
	party.health_changed.connect(_show_health)
	_show_health(party.health)


func _process(_delta: float) -> void:
	_bar.value = party.active.mana.current


func _show_mage(mage: Mage) -> void:
	_name_label.text = mage.name
	_name_label.modulate = mage.theme_color
	_bar.max_value = mage.mana.maximum
	_bar.value = mage.mana.current


func _show_health(health: int) -> void:
	for i in _pips.get_child_count():
		_pips.get_child(i).color = HEALTH_FULL if i < health else HEALTH_EMPTY


func _on_refused() -> void:
	if _flash:
		_flash.kill()
	_bar.modulate = Color(1.0, 0.35, 0.35)
	_flash = create_tween()
	_flash.tween_property(_bar, "modulate", Color.WHITE, 0.35)
