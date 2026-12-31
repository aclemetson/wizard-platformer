extends Node3D
## The ruined court where the temple guardian sleeps, with all five mages. Run guardian_arena.tscn
## with F6, or pick it on the title screen. Z, X and C start the first, second and third phase.
## After a defeat it goes on with the phase that was reached (`keeps_phase` on Fight).

## Nobody gets over the kerb.
const EDGE := 15.0
const WALL_PARTS := 32
const KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C]
## The light of each phase: sun, how strong it is, fog, and the light in the shade.
const MOODS: Array[Array] = [
	[Color(1.0, 0.86, 0.62), 2.1, Color(0.62, 0.66, 0.46), Color(0.56, 0.68, 0.62)],
	[Color(1.0, 0.62, 0.42), 1.9, Color(0.62, 0.36, 0.30), Color(0.62, 0.50, 0.56)],
	[Color(0.72, 0.60, 1.0), 1.4, Color(0.30, 0.20, 0.42), Color(0.50, 0.44, 0.72)],
]

var _mood: Tween

@onready var _party: Party = $Party
@onready var _fight: BossFight = $Fight
@onready var _entry: Marker3D = $Entry
@onready var _sun: DirectionalLight3D = $Sun
@onready var _environment: Environment = $Environment.environment


func _ready() -> void:
	_wall_off()
	$CameraRig.arm.spring_length = 7.0
	$CameraRig.arm.rotation.x = -0.24
	$CameraRig.look_height = 1.9
	$CameraRig/Arm/Camera.fov = 65.0
	_party.defeated.connect(_enter)
	_fight.started.connect(_on_started)
	_fight.won.connect(_on_won)
	_enter()
	_fight.start(1, true)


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


func _on_started(boss: Boss) -> void:
	_set_mood(boss.phase, 0.5)
	boss.phase_changed.connect(_set_mood.bind(2.0))


func _on_won() -> void:
	_party.restore_health()
	Sound.ui(&"level_done")
	_set_mood(1, 4.0)


func _set_mood(phase: int, seconds: float) -> void:
	if _mood:
		_mood.kill()
	$Light/Shafts.visible = phase == 1
	var mood := MOODS[phase - 1]
	_mood = create_tween().set_parallel()
	_mood.tween_property(_sun, "light_color", mood[0], seconds)
	_mood.tween_property(_sun, "light_energy", mood[1], seconds)
	_mood.tween_property(_environment, "fog_light_color", mood[2], seconds)
	_mood.tween_property(_environment, "ambient_light_color", mood[3], seconds)


## A wall nobody sees, high enough to stop a jump. The camera passes through it.
func _wall_off() -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = 4
	for i in WALL_PARTS:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(3.2, 8.0, 1.0)
		var angle := TAU * i / WALL_PARTS
		shape.position = Vector3.FORWARD.rotated(Vector3.UP, angle) * (EDGE + 0.5) + Vector3.UP * 4.0
		shape.rotation.y = angle
		wall.add_child(shape)
	add_child(wall)
