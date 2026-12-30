extends Node3D
## A forest clearing to see a finished mage in and try every move. Run a mage's own
## showcase.tscn with F6. What they use up comes back, and nobody can wander off.

const EDGE := 10.0

@onready var _party: Party = $Party


func _ready() -> void:
	# Starts face to face, closer than the arena's camera.
	_party.active.visual.rotation.y = PI
	$CameraRig.look_height = 1.15
	$CameraRig.arm.spring_length = 3.6
	$CameraRig.arm.rotation.x = -0.12
	$CameraRig/Arm/Camera.fov = 50.0
	for prop_name: String in ["Web", "VinePatch", "Corruption"]:
		if has_node(prop_name):
			_watch(get_node(prop_name))


func _physics_process(_delta: float) -> void:
	var mage := _party.active
	var flat := Vector2(mage.global_position.x, mage.global_position.z).limit_length(EDGE)
	mage.global_position = Vector3(flat.x, mage.global_position.y, flat.y)


func _watch(prop: Node3D) -> void:
	var used: Signal
	if prop is Burnable:
		used = prop.burned
	elif prop is Corruption:
		used = prop.purified
	else:
		used = prop.grown
	used.connect(_put_back.bind(prop, load(prop.scene_file_path)))


## A burned web grows back, corruption creeps in again, and a vine is swapped for fresh soil
## once there was time to climb it.
func _put_back(prop: Node3D, scene: PackedScene) -> void:
	var at := prop.transform
	var wait := 12.0 if prop is Growable else 4.0
	await get_tree().create_timer(wait, false).timeout
	if is_instance_valid(prop):
		prop.queue_free()
	var fresh: Node3D = scene.instantiate()
	fresh.transform = at
	add_child(fresh)
	_watch(fresh)
