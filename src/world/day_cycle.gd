class_name DayCycle
extends RefCounted

## The time of day (RF-11), without nodes: 13 minutes of day and 7 of night,
## with a minute of dawn and one of dusk. Second 0 is the start of dawn.

const LENGTH: int = 1200
const DAWN_END: float = 60.0
const DUSK_START: float = 720.0
const NIGHT_START: float = 780.0
## A new world starts in the morning, a minute after dawn.
const START: float = 60.0
## The sun and the moon lean towards the south, along +Z.
const SOUTH_TILT: float = 0.35

## Seconds since the start of dawn, from 0 up to [constant LENGTH].
var seconds: float = START


func _init(start: float = START) -> void:
	seconds = wrapf(start, 0.0, LENGTH)


func advance(delta: float) -> void:
	seconds = wrapf(seconds + delta, 0.0, LENGTH)


## Daylight from 0, at night, to 1, in full day.
func daylight() -> float:
	if seconds < DAWN_END:
		return seconds / DAWN_END
	if seconds < DUSK_START:
		return 1.0
	if seconds < NIGHT_START:
		return 1.0 - (seconds - DUSK_START) / (NIGHT_START - DUSK_START)
	return 0.0


## Night is when daylight is under half: from mid dusk to mid dawn.
func is_night() -> bool:
	return daylight() < 0.5


## Unit vector towards the light: the sun by day, the moon by night. Both rise
## in the east, +X, and set in the west.
func light_direction() -> Vector3:
	var angle: float = 0.0
	if seconds < NIGHT_START:
		angle = PI * seconds / NIGHT_START
	else:
		angle = PI * (seconds - NIGHT_START) / (LENGTH - NIGHT_START)
	return Vector3(cos(angle), sin(angle), SOUTH_TILT).normalized()
