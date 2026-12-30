extends CanvasLayer
## Shows the active mage's name and mana. The bar flashes when a spell can't be paid for.

@export var party: Party

var _flash: Tween

@onready var _name_label: Label = $Panel/Rows/MageName
@onready var _bar: ProgressBar = $Panel/Rows/ManaBar


func _ready() -> void:
	party.switched.connect(_show_mage)
	for mage in party.mages:
		mage.mana.refused.connect(_on_refused)
	_show_mage(party.active)


func _process(_delta: float) -> void:
	_bar.value = party.active.mana.current


func _show_mage(mage: Mage) -> void:
	_name_label.text = mage.name
	_name_label.modulate = mage.theme_color
	_bar.max_value = mage.mana.maximum
	_bar.value = mage.mana.current


func _on_refused() -> void:
	if _flash:
		_flash.kill()
	_bar.modulate = Color(1.0, 0.35, 0.35)
	_flash = create_tween()
	_flash.tween_property(_bar, "modulate", Color.WHITE, 0.35)
