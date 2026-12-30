extends Node3D
## A forest clearing to see the finished Ember in and try every move. Run it with F6.
## The web grows back, and nobody can wander off.

const WEB := preload("res://world/web.tscn")
const EDGE := 10.0

@onready var _party: Party = $Party


func _ready() -> void:
	# Starts face to face, closer than the arena's camera.
	_party.active.visual.rotation.y = PI
	$CameraRig.look_height = 1.15
	$CameraRig.arm.spring_length = 3.6
	$CameraRig.arm.rotation.x = -0.12
	$CameraRig/Arm/Camera.fov = 50.0
	_watch_web($Web)


func _physics_process(_delta: float) -> void:
	var mage := _party.active
	var flat := Vector2(mage.global_position.x, mage.global_position.z).limit_length(EDGE)
	mage.global_position = Vector3(flat.x, mage.global_position.y, flat.y)


func _watch_web(web: Burnable) -> void:
	web.burned.connect(_regrow.bind(web.transform))


func _regrow(at: Transform3D) -> void:
	await get_tree().create_timer(4.0, false).timeout
	var web: Burnable = WEB.instantiate()
	web.transform = at
	add_child(web)
	_watch_web(web)
