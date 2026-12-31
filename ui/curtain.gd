class_name Curtain
extends CanvasLayer
## Fades to black, loads the next scene behind it, and opens again.

const FADE := 0.35

static var _only: Curtain

var is_busy := false

@onready var _black: ColorRect = $Black
@onready var _bar: ProgressBar = $Black/Bar


func _ready() -> void:
	_only = self
	hide()


static func go(path: String) -> void:
	if not _only.is_busy:
		_only._change_to(path)


func _change_to(path: String) -> void:
	is_busy = true
	show()
	_bar.value = 0.0
	_bar.modulate.a = 0.0
	ResourceLoader.load_threaded_request(path)
	await create_tween().tween_property(_black, "modulate:a", 1.0, FADE).from(0.0).finished
	create_tween().tween_property(_bar, "modulate:a", 1.0, 0.4).set_delay(0.4)
	var progress := []
	while ResourceLoader.load_threaded_get_status(path, progress) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_bar.value = progress[0]
		await get_tree().process_frame
	var scene := ResourceLoader.load_threaded_get(path) as PackedScene
	if scene:
		_bar.value = 1.0
		get_tree().paused = false
		get_tree().change_scene_to_packed(scene)
		# The first frames build shaders and settle the camera.
		for i in 6:
			await get_tree().process_frame
	else:
		push_error("Couldn't load " + path)
	await create_tween().tween_property(_black, "modulate:a", 0.0, FADE * 1.5).finished
	hide()
	is_busy = false
