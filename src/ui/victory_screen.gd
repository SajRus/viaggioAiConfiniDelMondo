class_name VictoryScreen
extends Control

## The end of the journey (RF-30): the time it took, then back to the world.

signal continue_requested

@onready var _time: Label = %Time
@onready var _continue: Button = %Continue


## "12 min 05 s", or "1 h 02 min 05 s" from an hour up.
static func format_time(seconds: int) -> String:
	var hours: int = floori(seconds / 3600.0)
	var minutes: int = floori(seconds / 60.0) % 60
	if hours > 0:
		return "%d h %02d min %02d s" % [hours, minutes, seconds % 60]
	return "%d min %02d s" % [minutes, seconds % 60]


func _ready() -> void:
	_continue.pressed.connect(continue_requested.emit)
	visible = false


func open(play_seconds: int) -> void:
	_time.text = "Tempo di gioco: %s" % format_time(play_seconds)
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
