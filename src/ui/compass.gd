class_name Compass
extends RefCounted

## The line at the top left (RF-32): where the player looks and stands.

const HEADINGS: PackedStringArray = [
	"Nord", "Nord-est", "Est", "Sud-est", "Sud", "Sud-ovest", "Ovest", "Nord-ovest",
]


## One of the 8 headings for a player turned by [param yaw]: 0 looks north,
## along -Z, and a positive yaw turns left.
static func heading(yaw: float) -> String:
	var clockwise: float = wrapf(-yaw, 0.0, TAU)
	return HEADINGS[roundi(clockwise / TAU * HEADINGS.size()) % HEADINGS.size()]


## "Nord-est · 140, 31, 98": the heading and the block of the feet, then
## "· in volo" while [param flying].
static func text(yaw: float, feet: Vector3, flying: bool = false) -> String:
	var cell: Vector3i = Vector3i(feet.floor())
	var line: String = "%s · %d, %d, %d" % [heading(yaw), cell.x, cell.y, cell.z]
	return line + " · in volo" if flying else line
