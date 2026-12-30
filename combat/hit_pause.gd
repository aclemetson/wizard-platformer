class_name HitPause
## Slows the whole game almost to a stop for an instant, so a hit feels solid.

const SLOW := 0.05

static var _latest := 0


## Duration is in real seconds. A new hit during a pause extends it.
static func play(tree: SceneTree, duration := 0.06) -> void:
	_latest += 1
	var mine := _latest
	GameSpeed.slow(&"hit", SLOW)
	await tree.create_timer(duration, true, false, true).timeout
	if mine == _latest:
		GameSpeed.restore(&"hit")
