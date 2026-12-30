class_name EnemySpawn
extends Marker3D
## Places an enemy here and replaces it some time after it dies.

@export var enemy_scene: PackedScene
@export var respawn_delay := 6.0


func _ready() -> void:
	_spawn()


func _spawn() -> void:
	var enemy: Node3D = enemy_scene.instantiate()
	add_child(enemy)
	enemy.died.connect(func() -> void:
		create_tween().tween_callback(_spawn).set_delay(respawn_delay))
