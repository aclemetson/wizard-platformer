class_name BossFight
extends Node3D
## Brings a boss to this spot and starts the fight over when the party is beaten.
## Everything a boss leaves behind goes with it.

signal started(boss: Boss)
signal won

@export var boss_scene: PackedScene
@export var title := ""
@export var party: Party
@export var bar: BossBar
## Plays while the fight is on.
@export var music: AudioStream
## A new try starts at the phase that was reached, for testing. Otherwise it starts from the beginning.
@export var keeps_phase := false

var boss: Boss

var _stage: Node3D


func _ready() -> void:
	party.defeated.connect(_on_defeated)


func start(phase := 1, asleep := false) -> void:
	stop()
	# Bursts and spores are placed by world position, so the stage stays at the world's middle.
	_stage = Node3D.new()
	_stage.top_level = true
	add_child(_stage)
	_stage.global_transform = Transform3D.IDENTITY
	boss = boss_scene.instantiate()
	boss.phase = phase
	if asleep:
		boss.asleep = true
	boss.position = global_position
	boss.rotation.y = global_rotation.y
	_stage.add_child(boss)
	boss.died.connect(_on_died)
	bar.watch(boss, title)
	if music:
		Sound.music(music)
	started.emit(boss)


func _exit_tree() -> void:
	if music and Sound.current_music() == music:
		Sound.music(null)


func stop() -> void:
	if _stage:
		# It stays until the end of the tick, and would push the next one through the floor.
		if is_instance_valid(boss):
			boss.collision_layer = 0
		_stage.queue_free()
	_stage = null
	boss = null


func is_on() -> bool:
	return is_instance_valid(boss) and boss.health > 0


func _on_defeated() -> void:
	if is_on():
		start(boss.phase if keeps_phase else 1)


func _on_died() -> void:
	bar.leave()
	if Sound.current_music() == music:
		Sound.music(null)
	won.emit()
