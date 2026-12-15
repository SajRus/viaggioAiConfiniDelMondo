class_name PlayerMotion
extends RefCounted

const WALK_SPEED: float = 5.0
const JUMP_SPEED: float = 8.4
const GRAVITY: float = 24.0
const TERMINAL_SPEED: float = 40.0
## Creative flight (RF-10): twice the walk, and no gravity.
const FLY_SPEED: float = 10.0
const FLY_CLIMB_SPEED: float = 6.0
## The feet rise no higher: 16 blocks above the highest block that can be placed.
const FLY_CEILING: float = 80.0
## Swimming (RF-41).
const SWIM_SPEED: float = 3.0
const SWIM_SINK_SPEED: float = 2.0
const SWIM_RISE_SPEED: float = 4.0


static func next_velocity(
	current: Vector3, direction: Vector3, on_floor: bool, wants_jump: bool, delta: float
) -> Vector3:
	var vertical: float = current.y
	if on_floor:
		vertical = JUMP_SPEED if wants_jump else 0.0
	else:
		vertical = maxf(vertical - GRAVITY * delta, -TERMINAL_SPEED)
	return Vector3(direction.x * WALK_SPEED, vertical, direction.z * WALK_SPEED)


## The velocity in water: slower than the walk, sinking unless
## [param wants_rise]. The speed of a fall is lost at once.
static func swim_velocity(direction: Vector3, wants_rise: bool) -> Vector3:
	var vertical: float = SWIM_RISE_SPEED if wants_rise else -SWIM_SINK_SPEED
	return Vector3(direction.x * SWIM_SPEED, vertical, direction.z * SWIM_SPEED)


## The velocity in flight: [param climb] is 1 to rise, -1 to sink and 0 to
## keep the height. At [constant FLY_CEILING] the player rises no more.
static func fly_velocity(direction: Vector3, climb: int, feet_y: float) -> Vector3:
	var vertical: float = climb * FLY_CLIMB_SPEED
	if climb > 0 and feet_y >= FLY_CEILING:
		vertical = 0.0
	return Vector3(direction.x * FLY_SPEED, vertical, direction.z * FLY_SPEED)
