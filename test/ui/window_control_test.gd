extends GdUnitTestSuite


func test_f11_goes_to_full_screen_from_any_window() -> void:
	for mode: Window.Mode in [Window.MODE_WINDOWED, Window.MODE_MAXIMIZED, Window.MODE_MINIMIZED]:
		assert_int(WindowControl.toggled_mode(mode)).is_equal(Window.MODE_FULLSCREEN)


func test_f11_leaves_full_screen_for_the_maximized_window() -> void:
	for mode: Window.Mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]:
		assert_int(WindowControl.toggled_mode(mode)).is_equal(Window.MODE_MAXIMIZED)


func test_the_window_starts_maximized_and_f11_works_while_paused() -> void:
	assert_int(ProjectSettings.get_setting("display/window/size/mode")).is_equal(Window.MODE_MAXIMIZED)
	var keys: Node = get_tree().root.get_node("WindowKeys")
	assert_object(keys).is_instanceof(WindowControl)
	assert_int(keys.process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)
