extends GdUnitTestSuite


func test_yaw_zero_looks_north_and_a_positive_yaw_turns_left() -> void:
	assert_str(Compass.heading(0.0)).is_equal("Nord")
	assert_str(Compass.heading(PI * 0.5)).is_equal("Ovest")
	assert_str(Compass.heading(-PI * 0.5)).is_equal("Est")
	assert_str(Compass.heading(PI)).is_equal("Sud")


func test_diagonals_and_turns_beyond_a_full_circle() -> void:
	assert_str(Compass.heading(-PI * 0.25)).is_equal("Nord-est")
	assert_str(Compass.heading(PI * 0.75)).is_equal("Sud-ovest")
	assert_str(Compass.heading(TAU * 3.0 + PI * 0.25)).is_equal("Nord-ovest")
	assert_str(Compass.heading(-TAU - PI * 0.75)).is_equal("Sud-est")


func test_each_heading_covers_an_eighth_of_the_circle() -> void:
	var eighth: float = TAU / 8.0
	assert_str(Compass.heading(-eighth * 0.49)).is_equal("Nord")
	assert_str(Compass.heading(-eighth * 0.51)).is_equal("Nord-est")
	assert_str(Compass.heading(eighth * 0.49)).is_equal("Nord")


func test_the_heading_matches_the_direction_the_player_walks() -> void:
	for step: int in 16:
		var yaw: float = step * TAU / 16.0 + 0.01
		var forward: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, yaw)
		var heading: String = Compass.heading(yaw)
		if heading.begins_with("Nord"):
			assert_float(forward.z).is_less(0.0)
		if heading.begins_with("Sud"):
			assert_float(forward.z).is_greater(0.0)
		if heading == "Est" or heading.ends_with("-est"):
			assert_float(forward.x).is_greater(0.0)
		if heading == "Ovest" or heading.ends_with("-ovest"):
			assert_float(forward.x).is_less(0.0)


func test_text_shows_the_block_of_the_feet() -> void:
	assert_str(Compass.text(0.0, Vector3(140.7, 31.0, 98.2))).is_equal("Nord · 140, 31, 98")
	assert_str(Compass.text(PI, Vector3(0.5, 12.99, 255.5))).is_equal("Sud · 0, 12, 255")


func test_the_line_says_when_the_player_flies() -> void:
	assert_str(Compass.text(0.0, Vector3(140.5, 31.0, 98.5), true)).is_equal("Nord · 140, 31, 98 · in volo")
	assert_str(Compass.text(0.0, Vector3(140.5, 31.0, 98.5))).is_equal("Nord · 140, 31, 98")
