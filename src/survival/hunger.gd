class_name Hunger
extends RefCounted

## Hunger (RF-27): it drains with time, food fills it, and an empty stomach
## wears health down to one point, never to death.

signal changed(points: int)

const MAX: int = 20
const DRAIN_SECONDS: float = 30.0
## Health comes back only from this many points up.
const REGEN_MIN: int = 10
const STARVE_SECONDS: float = 8.0

var points: int = MAX

var _drain_time: float = 0.0
var _starve_time: float = 0.0


func allows_regen() -> bool:
	return points >= REGEN_MIN


func is_full() -> bool:
	return points == MAX


## One frame of play: drains a point every [constant DRAIN_SECONDS] and, while
## empty, takes a point of [param health] every [constant STARVE_SECONDS].
func update(delta: float, health: Health) -> void:
	if health.is_dead():
		return
	_drain_time += delta
	while _drain_time >= DRAIN_SECONDS:
		_drain_time -= DRAIN_SECONDS
		if points > 0:
			points -= 1
			changed.emit(points)
	if points > 0:
		_starve_time = 0.0
		return
	_starve_time += delta
	while _starve_time >= STARVE_SECONDS:
		_starve_time -= STARVE_SECONDS
		if health.points > 1:
			health.damage(1)


## Eats one [param item]; false when it is not food or the hunger is full.
func eat(item: int) -> bool:
	var value: int = ItemTable.food_points(item)
	if value == 0 or is_full():
		return false
	points = mini(MAX, points + value)
	changed.emit(points)
	return true


func restore(value: int = MAX) -> void:
	points = clampi(value, 0, MAX)
	_drain_time = 0.0
	_starve_time = 0.0
	changed.emit(points)
