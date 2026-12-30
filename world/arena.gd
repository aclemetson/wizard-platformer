extends Node3D
## Test arena. Puts the mage back at the start after a fall off the edge.

@export var fall_limit := -12.0

@onready var mage: Mage = $Ember
@onready var camera_rig: CameraRig = $CameraRig
@onready var spawn: Marker3D = $Spawn


func _physics_process(_delta: float) -> void:
	if mage.global_position.y < fall_limit:
		mage.teleport(spawn.global_position)
		camera_rig.snap_to_target()
