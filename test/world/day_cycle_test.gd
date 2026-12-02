extends GdUnitTestSuite


func _at(seconds: float) -> DayCycle:
	return DayCycle.new(seconds)


func test_a_new_world_starts_in_the_morning() -> void:
	var cycle: DayCycle = DayCycle.new()

	assert_float(cycle.seconds).is_equal(60.0)
	assert_float(cycle.daylight()).is_equal(1.0)
	assert_bool(cycle.is_night()).is_false()


func test_thirteen_minutes_of_day_and_seven_of_night() -> void:
	assert_int(DayCycle.LENGTH).is_equal(20 * 60)
	assert_float(DayCycle.NIGHT_START).is_equal(13 * 60.0)
	assert_float(_at(400.0).daylight()).is_equal(1.0)
	assert_float(_at(1000.0).daylight()).is_equal(0.0)


func test_dawn_and_dusk_last_a_minute_each() -> void:
	assert_float(_at(0.0).daylight()).is_equal(0.0)
	assert_float(_at(30.0).daylight()).is_equal_approx(0.5, 0.0001)
	assert_float(_at(60.0).daylight()).is_equal(1.0)
	assert_float(_at(720.0).daylight()).is_equal(1.0)
	assert_float(_at(750.0).daylight()).is_equal_approx(0.5, 0.0001)
	assert_float(_at(780.0).daylight()).is_equal(0.0)


func test_night_runs_from_mid_dusk_to_mid_dawn() -> void:
	assert_bool(_at(749.0).is_night()).is_false()
	assert_bool(_at(751.0).is_night()).is_true()
	assert_bool(_at(1199.0).is_night()).is_true()
	assert_bool(_at(29.0).is_night()).is_true()
	assert_bool(_at(31.0).is_night()).is_false()


func test_the_clock_wraps_into_the_next_day() -> void:
	var cycle: DayCycle = _at(1190.0)

	cycle.advance(25.0)

	assert_float(cycle.seconds).is_equal_approx(15.0, 0.0001)
	assert_float(_at(-10.0).seconds).is_equal_approx(1190.0, 0.0001)


func test_the_sun_rises_east_passes_south_and_sets_west() -> void:
	var rise: Vector3 = _at(0.0).light_direction()
	var noon: Vector3 = _at(390.0).light_direction()
	var sunset: Vector3 = _at(779.9).light_direction()

	assert_float(rise.x).is_greater(0.9)
	assert_float(rise.y).is_equal_approx(0.0, 0.0001)
	assert_float(noon.y).is_greater(0.9)
	assert_float(noon.z).is_greater(0.0)
	assert_float(sunset.x).is_less(-0.9)
	for seconds: float in [100.0, 390.0, 700.0, 900.0, 1100.0]:
		assert_float(_at(seconds).light_direction().y).is_greater(0.0)
		assert_float(_at(seconds).light_direction().length()).is_equal_approx(1.0, 0.0001)


func test_the_moon_crosses_the_sky_during_the_night() -> void:
	assert_float(_at(780.0).light_direction().x).is_greater(0.9)
	assert_float(_at(990.0).light_direction().y).is_greater(0.9)
	assert_float(_at(1199.9).light_direction().x).is_less(-0.9)
