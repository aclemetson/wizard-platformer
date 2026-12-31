@tool
extends "res://world/kit/import_kit.gd"
## The guardian wears the kit's leaves and glyphs, but the characters' stone: the kit's grain stays
## where it is in the world, and would slide over something that walks.


func _init() -> void:
	folders = ["res://characters/base/materials/", "res://world/kit/materials/"]
