extends GdUnitTestSuite

var _sun: DirectionalLight3D
var _environment: WorldEnvironment
var _day_night: DayNight


func before_test() -> void:
	_sun = auto_free(DirectionalLight3D.new())
	_environment = auto_free(WorldEnvironment.new())
	_environment.environment = Environment.new()
	_day_night = auto_free(DayNight.new())
	_day_night.sun = _sun
	_day_night.world_environment = _environment


func test_full_day_has_full_white_light() -> void:
	_day_night.cycle = DayCycle.new(400.0)

	_day_night.apply()

	assert_float(_sun.light_energy).is_equal(1.0)
	assert_object(_sun.light_color).is_equal(Color.WHITE)
	assert_float(_environment.environment.ambient_light_energy).is_equal(1.0)
	assert_float(_environment.environment.background_energy_multiplier).is_equal(1.0)


func test_night_drops_to_a_tenth_with_a_blue_tint() -> void:
	_day_night.cycle = DayCycle.new(1000.0)

	_day_night.apply()

	assert_float(_sun.light_energy).is_equal_approx(DayNight.NIGHT_LIGHT, 0.0001)
	assert_object(_sun.light_color).is_equal(DayNight.NIGHT_COLOR)
	assert_float(_environment.environment.ambient_light_energy).is_equal_approx(DayNight.NIGHT_LIGHT, 0.0001)
	assert_float(_environment.environment.background_energy_multiplier).is_equal_approx(DayNight.NIGHT_LIGHT, 0.0001)


func test_the_light_shines_from_the_sun_towards_the_ground() -> void:
	_day_night.cycle = DayCycle.new(390.0)

	_day_night.apply()

	var shining: Vector3 = -_sun.basis.z
	assert_vector(shining).is_equal_approx(-_day_night.cycle.light_direction(), Vector3.ONE * 0.0001)
	assert_float(shining.y).is_less(-0.9)


func test_advancing_moves_the_clock_and_relights() -> void:
	_day_night.cycle = DayCycle.new(DayCycle.DUSK_START)

	_day_night.advance(30.0)

	assert_float(_day_night.cycle.seconds).is_equal_approx(750.0, 0.0001)
	assert_float(_sun.light_energy).is_equal_approx(lerpf(DayNight.NIGHT_LIGHT, 1.0, 0.5), 0.0001)
