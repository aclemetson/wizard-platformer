extends Node3D
## Test arena. Puts the active mage back at the start after a fall or a defeat.

@export var fall_limit := -12.0

@onready var party: Party = $Party
@onready var camera_rig: CameraRig = $CameraRig
@onready var spawn: Marker3D = $Spawn


func _ready() -> void:
	party.defeated.connect(_on_defeated)


func _physics_process(_delta: float) -> void:
	if party.active.global_position.y < fall_limit:
		_return_to_start()


func _on_defeated() -> void:
	party.restore_health()
	_return_to_start()


func _return_to_start() -> void:
	party.active.teleport(spawn.global_position)
	camera_rig.snap_to_target()
