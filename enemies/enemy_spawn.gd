class_name EnemySpawn
extends Marker3D
## Places an enemy here and replaces it some time after it dies.

signal beaten

@export var enemy_scene: PackedScene
## 0 for one that stays beaten.
@export var respawn_delay := 6.0

## Its enemy stands still and unseen while the mage is further away than this. 0 is never.
@export var sleeps_beyond := 0.0

var is_beaten := false

var _enemy: Node3D


func _ready() -> void:
	_spawn()


func _physics_process(_delta: float) -> void:
	if sleeps_beyond <= 0.0 or not is_instance_valid(_enemy) or Engine.get_physics_frames() % 15:
		return
	var awake := get_tree().get_nodes_in_group("mages").any(func(mage: Node3D) -> bool:
		return mage.can_process() and mage.global_position.distance_to(_enemy.global_position) < sleeps_beyond)
	_enemy.visible = awake
	_enemy.process_mode = Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_DISABLED


## Beaten on an earlier visit.
func restore() -> void:
	is_beaten = true
	_enemy.queue_free()


func _spawn() -> void:
	is_beaten = false
	_enemy = enemy_scene.instantiate()
	add_child(_enemy)
	_enemy.died.connect(_on_died)


func _on_died() -> void:
	is_beaten = true
	beaten.emit()
	if respawn_delay > 0.0:
		create_tween().tween_callback(_spawn).set_delay(respawn_delay)
