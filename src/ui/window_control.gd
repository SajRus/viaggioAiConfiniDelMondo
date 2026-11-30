class_name WindowControl
extends Node

## Registered as the WindowKeys autoload (RF-31): F11 switches between the
## maximized window and full screen, in menus, game and paused screens alike.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## The mode F11 leads to from [param mode].
static func toggled_mode(mode: Window.Mode) -> Window.Mode:
	if mode == Window.MODE_FULLSCREEN or mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		return Window.MODE_MAXIMIZED
	return Window.MODE_FULLSCREEN


func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or key.physical_keycode != KEY_F11:
		return
	get_window().mode = toggled_mode(get_window().mode)
	get_viewport().set_input_as_handled()
