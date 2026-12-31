class_name SceneMusic
extends Node
## Put this in a scene to have music there. It carries on into the next scene if that one wants
## the same, and fades out if it doesn't.

@export var stream: AudioStream


func _ready() -> void:
	Sound.music(stream)


func _exit_tree() -> void:
	if Sound.current_music() == stream:
		Sound.music(null)
