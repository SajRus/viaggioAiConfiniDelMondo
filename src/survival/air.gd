class_name Air
extends RefCounted

## Air (RF-42): it runs out with the head under water, then the player drowns.
## Out of the water it comes back quickly. It is not saved.

signal changed(points: int)

const MAX: int = 10
const DRAIN_SECONDS: float = 1.0
## Ten points come back in two seconds.
const REFILL_SECONDS: float = 0.2
## Health lost every [constant DRAIN_SECONDS] without air.
const DROWN_DAMAGE: int = 2

var points: int = MAX

var _time: float = 0.0
var _was_under_water: bool = false


func is_full() -> bool:
	return points == MAX


## One frame of play with the head in or out of the water: drains a point every
## [constant DRAIN_SECONDS] or, when there is none left, hurts [param health].
func update(delta: float, head_under_water: bool, health: Health) -> void:
	if health.is_dead():
		return
	if head_under_water != _was_under_water:
		_was_under_water = head_under_water
		_time = 0.0
	if not head_under_water and is_full():
		return
	_time += delta
	var step: float = DRAIN_SECONDS if head_under_water else REFILL_SECONDS
	while _time >= step:
		_time -= step
		if not head_under_water:
			_set_points(mini(MAX, points + 1))
		elif points > 0:
			_set_points(points - 1)
		else:
			health.damage(DROWN_DAMAGE)


func restore() -> void:
	_time = 0.0
	_was_under_water = false
	_set_points(MAX)


func _set_points(value: int) -> void:
	if value == points:
		return
	points = value
	changed.emit(points)
