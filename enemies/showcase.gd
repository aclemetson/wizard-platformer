extends "res://characters/base/showcase.gd"
## A clearing to fight the enemies in, with all five mages. Run showcase.tscn with F6.
## Z, X and C bring one kind each, V all three. Beaten ones come back.

const KINDS: Array[PackedScene] = [
	preload("res://enemies/gloop/gloop.tscn"),
	preload("res://enemies/puffcap/puffcap.tscn"),
	preload("res://enemies/rootback/rootback.tscn"),
]
const KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C]
const SPOTS: Array[Vector3] = [Vector3(0, 0.1, -5), Vector3(-5.5, 0.1, -5.5), Vector3(4.5, 0.1, -6.5)]
const RESPAWN := 3.0

var _spawns: Array[EnemySpawn] = []


func _ready() -> void:
	super()
	_party.active.visual.rotation.y = 0.0
	$CameraRig.arm.spring_length = 5.5
	$CameraRig.arm.rotation.x = -0.3
	$CameraRig/Arm/Camera.fov = 60.0
	_party.defeated.connect(_start_over)
	_wall_off()
	bring([0])


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.physical_keycode == KEY_V:
		bring([0, 1, 2])
	elif event.physical_keycode in KEYS:
		bring([KEYS.find(event.physical_keycode)])


## Clears the field and brings these kinds.
func bring(kinds: Array) -> void:
	for spawn in _spawns:
		spawn.queue_free()
	_spawns.clear()
	for kind: int in kinds:
		var spawn := EnemySpawn.new()
		spawn.enemy_scene = KINDS[kind]
		spawn.respawn_delay = RESPAWN
		spawn.position = SPOTS[kind] if kinds.size() > 1 else SPOTS[0]
		add_child(spawn)
		_spawns.append(spawn)


func _start_over() -> void:
	_party.restore_health()
	_party.active.teleport(Vector3(0, 0.1, 5))


## Keeps charging enemies in. The camera passes through it.
func _wall_off() -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = 4
	for i in 24:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(3.2, 4, 0.5)
		shape.position = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0) * (EDGE + 0.9) + Vector3.UP * 2.0
		shape.rotation.y = TAU * i / 24.0
		wall.add_child(shape)
	add_child(wall)
