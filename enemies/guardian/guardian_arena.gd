extends Node3D
## A bare court to try the guardian in, with all five mages. Run guardian_arena.tscn with F6.
## Z, X and C start its first, second and third phase. After a defeat it goes on with the phase
## that was reached.

const EDGE := 15.0
const WALL_PARTS := 32
const PILLAR_SPOTS: Array[Vector3] = [Vector3(8, 0, 8), Vector3(-8, 0, 8), Vector3(8, 0, -8), Vector3(-8, 0, -8)]
const KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C]

@export var stone: Material

@onready var _party: Party = $Party
@onready var _fight: BossFight = $Fight
@onready var _entry: Marker3D = $Entry


func _ready() -> void:
	for i in WALL_PARTS:
		var angle := TAU * i / WALL_PARTS
		var at := Vector3.FORWARD.rotated(Vector3.UP, angle) * (EDGE + 0.5)
		# Low to look at and high to jump at, so the camera sees over it.
		_block(at, angle, Vector3(3.1, 0.9 + 0.3 * (i % 3), 1.0), 7.0)
	for spot in PILLAR_SPOTS:
		_block(spot, PI / 4.0, Vector3(1.6, 3.2, 1.6), 3.2)
	$CameraRig.arm.spring_length = 7.0
	$CameraRig.arm.rotation.x = -0.3
	$CameraRig/Arm/Camera.fov = 65.0
	_party.defeated.connect(_enter)
	_fight.won.connect(_on_won)
	_enter()
	_fight.start()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.physical_keycode in KEYS:
		_enter()
		_fight.start(KEYS.find(event.physical_keycode) + 1)


func _enter() -> void:
	_party.restore_health()
	_party.active.teleport(_entry.global_position)
	_party.active.visual.rotation.y = 0.0
	$CameraRig.rotation.y = 0.0
	$CameraRig.snap_to_target()


func _on_won() -> void:
	_party.restore_health()


func _block(at: Vector3, angle: float, size: Vector3, solid_height: float) -> void:
	var block := StaticBody3D.new()
	block.collision_layer = 4 # The camera passes through props.
	block.position = at
	block.rotation.y = angle
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = size
	mesh.mesh.material = stone
	mesh.position.y = size.y / 2.0
	block.add_child(mesh)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(size.x, solid_height, size.z)
	shape.position.y = solid_height / 2.0
	block.add_child(shape)
	add_child(block)
