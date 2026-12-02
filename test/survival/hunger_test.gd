extends GdUnitTestSuite

var _hunger: Hunger
var _health: Health


func before_test() -> void:
	_hunger = Hunger.new()
	_health = Health.new()


## Advances the hunger in steps of one second.
func _play(seconds: int) -> void:
	for _second: int in seconds:
		_hunger.update(1.0, _health)


func test_starts_full() -> void:
	assert_int(_hunger.points).is_equal(20)
	assert_bool(_hunger.is_full()).is_true()


func test_loses_one_point_every_thirty_seconds() -> void:
	_play(29)
	assert_int(_hunger.points).is_equal(20)

	_play(1)
	assert_int(_hunger.points).is_equal(19)

	_play(30 * 19)
	assert_int(_hunger.points).is_equal(0)


func test_regeneration_needs_ten_points() -> void:
	_hunger.restore(10)
	assert_bool(_hunger.allows_regen()).is_true()

	_hunger.restore(9)

	assert_bool(_hunger.allows_regen()).is_false()


func test_health_regenerates_only_when_allowed() -> void:
	_health.damage(5)

	_health.update(8.0, false)
	assert_int(_health.points).is_equal(15)

	_health.update(8.0, true)
	assert_int(_health.points).is_equal(17)


func test_empty_hunger_takes_a_point_every_eight_seconds() -> void:
	_hunger.restore(0)

	_play(7)
	assert_int(_health.points).is_equal(20)

	_play(1)
	assert_int(_health.points).is_equal(19)

	_play(8)
	assert_int(_health.points).is_equal(18)


func test_starving_stops_at_one_point_of_health() -> void:
	_hunger.restore(0)
	var deaths: Array[int] = [0]
	_health.died.connect(func() -> void: deaths[0] += 1)

	_play(8 * 30)

	assert_int(_health.points).is_equal(1)
	assert_bool(_health.is_dead()).is_false()
	assert_int(deaths[0]).is_equal(0)


func test_no_starving_while_there_is_food_left() -> void:
	_hunger.restore(1)

	_play(29)

	assert_int(_health.points).is_equal(20)


func test_nothing_changes_once_dead() -> void:
	_health.damage(Health.MAX)

	_play(60)

	assert_int(_hunger.points).is_equal(20)


func test_eating_fills_up_to_the_maximum() -> void:
	_hunger.restore(10)

	assert_bool(_hunger.eat(ItemTable.APPLE)).is_true()
	assert_int(_hunger.points).is_equal(14)
	assert_bool(_hunger.eat(ItemTable.BOAR_MEAT)).is_true()
	assert_int(_hunger.points).is_equal(20)


func test_cannot_eat_when_full_or_what_is_not_food() -> void:
	assert_bool(_hunger.eat(ItemTable.APPLE)).is_false()

	_hunger.restore(5)

	assert_bool(_hunger.eat(BlockTable.DIRT)).is_false()
	assert_bool(_hunger.eat(ItemTable.NONE)).is_false()
	assert_int(_hunger.points).is_equal(5)


func test_changes_are_announced() -> void:
	var shown: Array[int] = []
	_hunger.changed.connect(func(points: int) -> void: shown.append(points))

	_play(30)
	_hunger.eat(ItemTable.APPLE)
	_hunger.restore(3)

	assert_array(shown).is_equal([19, 20, 3] as Array[int])


func test_restore_clamps_and_restarts_the_wait() -> void:
	_play(20)
	_hunger.restore(25)
	assert_int(_hunger.points).is_equal(20)

	_play(20)

	assert_int(_hunger.points).is_equal(20)
