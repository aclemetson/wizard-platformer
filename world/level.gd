class_name Level
extends Node3D
## Runs a level: counts its crystals, opens the gate, and brings the party back to the area they
## last entered after a fall or a defeat. Taking the Goal crystal finishes it.

signal crystals_changed(found: int, total: int)
signal area_entered(area: LevelArea)
signal finished(found: int, total: int)

@export var fall_limit := -8.0
@export var goal: Crystal
@export var gate: CrystalGate

var found := 0
var total := 0
var area: LevelArea

var _mood: Tween

@onready var party: Party = $Party
@onready var camera_rig: CameraRig = $CameraRig
@onready var _start: Marker3D = $Start
@onready var _environment: Environment = $Environment.environment


func _ready() -> void:
	party.defeated.connect(_on_defeated)
	for crystal: Crystal in find_children("*", "Crystal", true, false):
		if crystal == goal:
			crystal.collected.connect(func() -> void: finished.emit(found, total))
		else:
			total += 1
			crystal.collected.connect(_on_collected)
	for place: LevelArea in find_children("*", "LevelArea", true, false):
		place.body_entered.connect(_on_entered.bind(place))
	party.active.teleport(_start.global_position)
	camera_rig.rotation.y = _start.rotation.y
	camera_rig.snap_to_target()
	crystals_changed.emit.call_deferred(found, total)


func _physics_process(_delta: float) -> void:
	if party.active.global_position.y < fall_limit:
		_return_to_area()


func _on_collected() -> void:
	found += 1
	crystals_changed.emit(found, total)
	if gate:
		gate.show_found(found)


func _on_entered(body: Node3D, place: LevelArea) -> void:
	if body is not Mage or place == area:
		return
	area = place
	area_entered.emit(area)
	if _mood:
		_mood.kill()
	_mood = create_tween().set_parallel()
	_mood.tween_property(_environment, "fog_light_color", area.fog_color, 1.5)
	_mood.tween_property(_environment, "fog_density", area.fog_density, 1.5)
	_mood.tween_property(_environment, "ambient_light_energy", area.ambient_energy, 1.5)


func _on_defeated() -> void:
	party.restore_health()
	_return_to_area()


func _return_to_area() -> void:
	var place: Node3D = area.get_node("Return") if area else _start
	party.active.teleport(place.global_position)
	camera_rig.rotation.y = place.global_rotation.y
	camera_rig.snap_to_target()
