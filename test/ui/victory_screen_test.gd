extends GdUnitTestSuite


func after_test() -> void:
	get_tree().paused = false


func test_time_is_written_in_minutes_and_seconds_under_an_hour() -> void:
	assert_str(VictoryScreen.format_time(0)).is_equal("0 min 00 s")
	assert_str(VictoryScreen.format_time(725)).is_equal("12 min 05 s")
	assert_str(VictoryScreen.format_time(3599)).is_equal("59 min 59 s")


func test_hours_appear_from_an_hour_up() -> void:
	assert_str(VictoryScreen.format_time(3600)).is_equal("1 h 00 min 00 s")
	assert_str(VictoryScreen.format_time(3725)).is_equal("1 h 02 min 05 s")
	assert_str(VictoryScreen.format_time(36000 + 59)).is_equal("10 h 00 min 59 s")


func test_opening_shows_the_time_and_stops_the_game_until_continue() -> void:
	var scene: PackedScene = load("res://src/ui/victory_screen.tscn")
	var screen: VictoryScreen = auto_free(scene.instantiate())
	add_child(screen)
	var continues: Array[int] = [0]
	screen.continue_requested.connect(func() -> void: continues[0] += 1)
	assert_bool(screen.visible).is_false()

	screen.open(725)

	assert_bool(screen.visible).is_true()
	assert_bool(get_tree().paused).is_true()
	assert_str((screen.get_node("%Time") as Label).text).is_equal("Tempo di gioco: 12 min 05 s")
	(screen.get_node("%Continue") as Button).pressed.emit()
	assert_int(continues[0]).is_equal(1)
	screen.close()
	assert_bool(screen.visible).is_false()
	assert_bool(get_tree().paused).is_false()
