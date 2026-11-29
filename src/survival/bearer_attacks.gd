class_name BearerAttacks
extends RefCounted

## When the world-bearer strikes and throws, without nodes: a blow on the
## ground after raising its arm, and a block thrown every few seconds at a
## player out of reach.

enum Attack { NONE, STRIKE, THROW }

const STRIKE_REACH: float = 2.5
const STRIKE_HEIGHT: float = 3.0
const WINDUP_SECONDS: float = 1.2
## From the start of one wind-up to the next.
const STRIKE_SECONDS: float = 3.5
const THROW_SECONDS: float = 6.0

## True while the arm is raised: the giant stands still.
var winding_up: bool = false

var _windup_left: float = 0.0
var _strike_left: float = 0.0
var _throw_left: float = THROW_SECONDS


## True when a player at [param player_feet] is within the giant's blow.
static func in_reach(giant_feet: Vector3, player_feet: Vector3) -> bool:
	var flat: Vector2 = Vector2(player_feet.x - giant_feet.x, player_feet.z - giant_feet.z)
	return flat.length() <= STRIKE_REACH and absf(player_feet.y - giant_feet.y) < STRIKE_HEIGHT


## Advances the timers; returns the attack to make now.
func update(delta: float, giant_feet: Vector3, player_feet: Vector3) -> Attack:
	_strike_left = maxf(0.0, _strike_left - delta)
	_throw_left = maxf(0.0, _throw_left - delta)
	var reach: bool = in_reach(giant_feet, player_feet)
	if winding_up:
		_windup_left -= delta
		if _windup_left > 0.0:
			return Attack.NONE
		winding_up = false
		# Stepping back while the arm is raised dodges the blow.
		return Attack.STRIKE if reach else Attack.NONE
	if reach:
		if _strike_left == 0.0:
			winding_up = true
			_windup_left = WINDUP_SECONDS
			_strike_left = STRIKE_SECONDS
		return Attack.NONE
	if _throw_left == 0.0:
		_throw_left = THROW_SECONDS
		return Attack.THROW
	return Attack.NONE


## A throw that could not happen now is tried again on the next update.
func retry_throw() -> void:
	_throw_left = 0.0
