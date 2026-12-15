extends GdUnitTestSuite

## Steps of a sixteenth of a second add up exactly.
const STEP: float = 0.0625

var _air: Air
var _health: Health


func before_test() -> void:
	_air = Air.new()
	_health = Health.new()


func _play(seconds: float, head_under_water: bool) -> void:
	for _step: int in roundi(seconds / STEP):
		_air.update(STEP, head_under_water, _health)


func test_air_lasts_ten_seconds() -> void:
	_play(0.5, true)
	assert_int(_air.points).is_equal(10)

	_play(0.5, true)
	assert_int(_air.points).is_equal(9)

	_play(9.0, true)
	assert_int(_air.points).is_equal(0)
	assert_int(_health.points).is_equal(Health.MAX)


func test_without_air_two_points_of_health_are_lost_every_second() -> void:
	_play(11.0, true)
	assert_int(_health.points).is_equal(Health.MAX - 2)

	_play(2.0, true)
	assert_int(_health.points).is_equal(Health.MAX - 6)


func test_drowning_kills_once() -> void:
	var deaths: Array[int] = [0]
	_health.died.connect(func() -> void: deaths[0] += 1)

	_play(25.0, true)

	assert_bool(_health.is_dead()).is_true()
	assert_int(deaths[0]).is_equal(1)


func test_air_comes_back_in_two_seconds_and_not_past_the_maximum() -> void:
	_play(10.0, true)

	_play(1.0, false)
	assert_int(_air.points).is_between(4, 5)

	_play(1.0625, false)
	assert_int(_air.points).is_equal(Air.MAX)

	_play(5.0, false)
	assert_int(_air.points).is_equal(Air.MAX)
	assert_int(_health.points).is_equal(Health.MAX)


func test_surfacing_stops_the_drowning() -> void:
	_play(11.0, true)

	_play(5.0, false)

	assert_int(_health.points).is_equal(Health.MAX - 2)


func test_a_dive_starts_from_a_whole_second() -> void:
	_play(0.75, true)
	_play(0.25, false)

	_play(0.75, true)

	assert_int(_air.points).is_equal(Air.MAX)


func test_restore_fills_the_air_and_changes_are_announced() -> void:
	var shown: Array[int] = []
	_air.changed.connect(func(points: int) -> void: shown.append(points))

	_play(2.0, true)
	_air.restore()
	_air.restore()

	assert_array(shown).is_equal([9, 8, 10] as Array[int])
