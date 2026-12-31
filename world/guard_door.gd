class_name GuardDoor
extends SinkingDoor
## Opens once every enemy guarding it is beaten. Their spawns need a respawn_delay of 0.

@export var guards: Array[EnemySpawn] = []


func _physics_process(_delta: float) -> void:
	if not is_open and guards.all(func(guard: EnemySpawn) -> bool: return guard.is_beaten):
		open()
