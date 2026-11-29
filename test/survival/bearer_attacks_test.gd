extends GdUnitTestSuite

const TICK: float = 1.0 / 60.0
const GIANT: Vector3 = Vector3(10.0, 10.0, 10.0)
const NEAR: Vector3 = Vector3(12.0, 10.0, 10.0)
const FAR: Vector3 = Vector3(30.0, 10.0, 10.0)


## Updates for [param seconds]; returns the attacks made, in order.
func _run(attacks: BearerAttacks, seconds: float, player_feet: Vector3) -> Array[BearerAttacks.Attack]:
	var made: Array[BearerAttacks.Attack] = []
	for _tick: int in roundi(seconds / TICK):
		var attack: BearerAttacks.Attack = attacks.update(TICK, GIANT, player_feet)
		if attack != BearerAttacks.Attack.NONE:
			made.append(attack)
	return made


func test_reach_is_flat_distance_and_a_limited_height() -> void:
	assert_bool(BearerAttacks.in_reach(GIANT, NEAR)).is_true()
	assert_bool(BearerAttacks.in_reach(GIANT, GIANT + Vector3(1.5, 0.0, 1.9))).is_true()
	assert_bool(BearerAttacks.in_reach(GIANT, GIANT + Vector3(2.0, 0.0, 1.6))).is_false()
	assert_bool(BearerAttacks.in_reach(GIANT, GIANT + Vector3(1.0, 2.9, 0.0))).is_true()
	assert_bool(BearerAttacks.in_reach(GIANT, GIANT + Vector3(1.0, 3.0, 0.0))).is_false()


func test_a_near_player_is_struck_after_the_wind_up() -> void:
	var attacks: BearerAttacks = BearerAttacks.new()

	attacks.update(TICK, GIANT, NEAR)
	var raised: bool = attacks.winding_up
	var early: Array[BearerAttacks.Attack] = _run(attacks, BearerAttacks.WINDUP_SECONDS - TICK * 3.0, NEAR)
	var on_time: Array[BearerAttacks.Attack] = _run(attacks, TICK * 4.0, NEAR)

	assert_bool(raised).is_true()
	assert_array(early).is_empty()
	assert_array(on_time).is_equal([BearerAttacks.Attack.STRIKE] as Array[BearerAttacks.Attack])
	assert_bool(attacks.winding_up).is_false()


func test_blows_come_every_two_and_a_half_seconds() -> void:
	var attacks: BearerAttacks = BearerAttacks.new()

	var made: Array[BearerAttacks.Attack] = _run(attacks, BearerAttacks.STRIKE_SECONDS * 3.0 + 0.5, NEAR)

	assert_int(made.size()).is_equal(3)
	assert_bool(made.has(BearerAttacks.Attack.THROW)).is_false()


func test_stepping_back_during_the_wind_up_dodges_the_blow() -> void:
	var attacks: BearerAttacks = BearerAttacks.new()
	attacks.update(TICK, GIANT, NEAR)

	var made: Array[BearerAttacks.Attack] = _run(attacks, BearerAttacks.WINDUP_SECONDS, GIANT + Vector3(3.0, 0.0, 0.0))

	assert_array(made).is_empty()
	assert_bool(attacks.winding_up).is_false()


func test_a_far_player_gets_a_block_every_six_seconds() -> void:
	var attacks: BearerAttacks = BearerAttacks.new()

	var first: Array[BearerAttacks.Attack] = _run(attacks, BearerAttacks.THROW_SECONDS - 0.1, FAR)
	var second: Array[BearerAttacks.Attack] = _run(attacks, 0.2, FAR)
	var later: Array[BearerAttacks.Attack] = _run(attacks, BearerAttacks.THROW_SECONDS, FAR)

	assert_array(first).is_empty()
	assert_array(second).is_equal([BearerAttacks.Attack.THROW] as Array[BearerAttacks.Attack])
	assert_array(later).is_equal([BearerAttacks.Attack.THROW] as Array[BearerAttacks.Attack])


func test_a_throw_waits_while_the_player_is_in_reach() -> void:
	var attacks: BearerAttacks = BearerAttacks.new()
	_run(attacks, BearerAttacks.THROW_SECONDS + 1.0, NEAR)

	var made: Array[BearerAttacks.Attack] = _run(attacks, TICK * 2.0, FAR)

	assert_array(made).is_equal([BearerAttacks.Attack.THROW] as Array[BearerAttacks.Attack])


func test_a_retried_throw_comes_on_the_next_update() -> void:
	var attacks: BearerAttacks = BearerAttacks.new()

	attacks.retry_throw()

	assert_int(attacks.update(TICK, GIANT, FAR)).is_equal(BearerAttacks.Attack.THROW)
