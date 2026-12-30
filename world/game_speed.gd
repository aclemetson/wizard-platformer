class_name GameSpeed
## The only place that sets Engine.time_scale. Each reason for slowing down is kept by name and
## the slowest wins, so a hit pause ending can't cancel the wheel's slow motion.

static var _slowed: Dictionary[StringName, float] = {}


static func slow(reason: StringName, scale: float) -> void:
	_slowed[reason] = scale
	_apply()


static func restore(reason: StringName) -> void:
	_slowed.erase(reason)
	_apply()


static func _apply() -> void:
	var slowest := 1.0
	for scale: float in _slowed.values():
		slowest = minf(slowest, scale)
	Engine.time_scale = slowest
