extends GdUnitTestSuite

const TICK: float = 1.0 / 60.0


func test_standing_on_floor_cancels_vertical_speed() -> void:
	var velocity: Vector3 = PlayerMotion.next_velocity(Vector3.DOWN, Vector3.ZERO, true, false, TICK)

	assert_float(velocity.y).is_equal(0.0)


func test_gravity_accelerates_in_the_air() -> void:
	var velocity: Vector3 = PlayerMotion.next_velocity(Vector3.ZERO, Vector3.ZERO, false, false, TICK)

	assert_float(velocity.y).is_equal_approx(-PlayerMotion.GRAVITY * TICK, 0.0001)


func test_falling_speed_is_limited() -> void:
	var fast: Vector3 = Vector3.DOWN * PlayerMotion.TERMINAL_SPEED
	var velocity: Vector3 = PlayerMotion.next_velocity(fast, Vector3.ZERO, false, false, TICK)

	assert_float(velocity.y).is_equal(-PlayerMotion.TERMINAL_SPEED)


func test_jump_needs_the_floor() -> void:
	var grounded: Vector3 = PlayerMotion.next_velocity(Vector3.ZERO, Vector3.ZERO, true, true, TICK)
	var airborne: Vector3 = PlayerMotion.next_velocity(Vector3.ZERO, Vector3.ZERO, false, true, TICK)

	assert_float(grounded.y).is_equal_approx(PlayerMotion.JUMP_SPEED, 0.0001)
	assert_float(airborne.y).is_less(0.0)


func test_horizontal_speed_follows_the_direction() -> void:
	var velocity: Vector3 = PlayerMotion.next_velocity(Vector3.ZERO, Vector3.RIGHT, true, false, TICK)

	assert_float(velocity.x).is_equal(PlayerMotion.WALK_SPEED)
	assert_float(velocity.z).is_equal(0.0)


func test_flight_moves_at_twice_the_walk_without_gravity() -> void:
	var still: Vector3 = PlayerMotion.fly_velocity(Vector3.FORWARD, 0, 30.0)
	var rising: Vector3 = PlayerMotion.fly_velocity(Vector3.ZERO, 1, 30.0)
	var sinking: Vector3 = PlayerMotion.fly_velocity(Vector3.ZERO, -1, 30.0)

	assert_vector(still).is_equal(Vector3(0.0, 0.0, -PlayerMotion.WALK_SPEED * 2.0))
	assert_float(rising.y).is_equal(PlayerMotion.FLY_CLIMB_SPEED)
	assert_float(sinking.y).is_equal(-PlayerMotion.FLY_CLIMB_SPEED)


func test_flight_rises_no_higher_than_the_ceiling() -> void:
	assert_float(PlayerMotion.fly_velocity(Vector3.ZERO, 1, PlayerMotion.FLY_CEILING).y).is_equal(0.0)
	assert_float(PlayerMotion.fly_velocity(Vector3.ZERO, -1, PlayerMotion.FLY_CEILING).y).is_less(0.0)
	assert_float(PlayerMotion.FLY_CEILING).is_equal(ChunkData.SIZE_Y + 16.0)


func test_swimming_is_slow_sinks_and_rises_with_the_jump() -> void:
	var sinking: Vector3 = PlayerMotion.swim_velocity(Vector3.RIGHT, false)
	var rising: Vector3 = PlayerMotion.swim_velocity(Vector3.ZERO, true)

	assert_vector(sinking).is_equal(Vector3(3.0, -2.0, 0.0))
	assert_vector(rising).is_equal(Vector3(0.0, 4.0, 0.0))
