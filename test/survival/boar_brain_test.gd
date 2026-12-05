extends GdUnitTestSuite

const GROUND: int = 10
const TICK: float = 0.1
const FEET: Vector3 = Vector3(8.5, GROUND, 8.5)

var _brain: BoarBrain


func before_test() -> void:
	_brain = BoarBrain.new()
	_brain.rng.seed = 3


func _ground() -> WorldData:
	var world: WorldData = WorldData.new(1, 1)
	for z: int in ChunkData.SIZE_Z:
		for x: int in ChunkData.SIZE_X:
			for y: int in GROUND:
				world.set_block_world(x, y, z, BlockTable.STONE)
	return world


func test_the_two_forms_follow_the_design_table() -> void:
	var night: BoarBrain = BoarBrain.new(BoarBrain.Form.NIGHT)

	assert_int(_brain.form).is_equal(BoarBrain.Form.DAY)
	assert_int(_brain.health).is_equal(10)
	assert_int(night.health).is_equal(30)
	assert_int(BoarBrain.damage_of(BoarBrain.Form.DAY)).is_equal(2)
	assert_int(BoarBrain.damage_of(BoarBrain.Form.NIGHT)).is_equal(3)
	# Six blows of the stone sword at night, two by day.
	assert_int(ceili(BoarBrain.NIGHT_HEALTH / float(Combat.STONE_SWORD_DAMAGE))).is_equal(6)
	assert_int(ceili(BoarBrain.DAY_HEALTH / float(Combat.STONE_SWORD_DAMAGE))).is_equal(2)


func test_wanders_slowly_while_the_player_is_far() -> void:
	var walk: Vector3 = _brain.velocity(TICK, FEET, FEET + Vector3(12.5, 0.0, 0.0))

	assert_bool(_brain.charging).is_false()
	assert_float(walk.length()).is_equal_approx(BoarBrain.WANDER_SPEED, 0.0001)
	assert_float(walk.y).is_equal(0.0)


func test_charges_the_player_within_twelve_blocks() -> void:
	var goal: Vector3 = FEET + Vector3(0.0, 3.0, -12.0)

	var walk: Vector3 = _brain.velocity(TICK, FEET, goal)

	assert_bool(_brain.charging).is_true()
	assert_vector(walk).is_equal_approx(Vector3(0.0, 0.0, -BoarBrain.CHARGE_SPEED), Vector3.ONE * 0.0001)


func test_wandering_keeps_a_direction_for_two_to_five_seconds() -> void:
	var far: Vector3 = FEET + Vector3(40.0, 0.0, 0.0)
	var last: Vector3 = _brain.velocity(TICK, FEET, far)
	var since_change: float = 0.0
	var changes: int = 0

	for _tick: int in 300:
		var walk: Vector3 = _brain.velocity(TICK, FEET, far)
		since_change += TICK
		if not walk.is_equal_approx(last):
			assert_float(since_change).is_between(BoarBrain.WANDER_MIN_SECONDS - 0.01, BoarBrain.WANDER_MAX_SECONDS + TICK)
			since_change = 0.0
			changes += 1
		last = walk

	assert_int(changes).is_between(6, 15)


func test_strikes_only_on_contact_once_every_second_and_a_half() -> void:
	var near: Vector3 = FEET + Vector3(0.85, 0.0, 0.0)
	var apart: Vector3 = FEET + Vector3(1.2, 0.0, 0.0)

	assert_bool(_brain.strike(FEET, apart)).is_false()
	assert_bool(_brain.strike(FEET, near)).is_true()
	assert_bool(_brain.strike(FEET, near)).is_false()
	for _tick: int in 14:
		_brain.velocity(TICK, FEET, near)
	assert_bool(_brain.strike(FEET, near)).is_false()

	_brain.velocity(TICK, FEET, near)

	assert_bool(_brain.strike(FEET, near)).is_true()


func test_the_player_above_or_below_is_not_touched() -> void:
	assert_bool(BoarBrain.touches(FEET, FEET + Vector3(0.5, 1.3, 0.0))).is_false()
	assert_bool(BoarBrain.touches(FEET, FEET + Vector3(0.5, -2.0, 0.0))).is_false()
	assert_bool(BoarBrain.touches(FEET, FEET + Vector3(0.5, 0.5, 0.0))).is_true()


func test_blows_wear_it_down_and_a_defeated_boar_strikes_no_more() -> void:
	assert_int(_brain.take_hit(5)).is_equal(5)
	assert_int(_brain.take_hit(0)).is_equal(0)

	assert_int(_brain.take_hit(9)).is_equal(5)

	assert_int(_brain.health).is_equal(0)
	assert_int(_brain.take_hit(5)).is_equal(0)
	assert_bool(_brain.strike(FEET, FEET + Vector3(0.85, 0.0, 0.0))).is_false()


func test_jumps_a_step_of_one_block() -> void:
	var world: WorldData = _ground()
	world.set_block_world(9, GROUND, 8, BlockTable.STONE)

	assert_bool(BoarBrain.wants_jump(world, FEET, Vector3.RIGHT)).is_true()
	assert_bool(BoarBrain.wants_jump(world, FEET, Vector3.LEFT)).is_false()
	assert_bool(BoarBrain.wants_jump(world, FEET, Vector3.ZERO)).is_false()


func test_a_wall_of_two_blocks_or_a_low_ceiling_stops_it() -> void:
	var world: WorldData = _ground()
	world.set_block_world(9, GROUND, 8, BlockTable.STONE)
	world.set_block_world(9, GROUND + 1, 8, BlockTable.STONE)
	world.set_block_world(7, GROUND, 8, BlockTable.STONE)
	world.set_block_world(8, GROUND + 2, 8, BlockTable.STONE)

	assert_bool(BoarBrain.wants_jump(world, FEET, Vector3.RIGHT)).is_false()
	assert_bool(BoarBrain.wants_jump(world, FEET, Vector3.LEFT)).is_false()


func test_a_fence_stops_it_and_a_torch_does_not() -> void:
	var world: WorldData = _ground()
	world.set_block_world(9, GROUND, 8, BlockTable.FENCE)
	world.set_block_world(7, GROUND, 8, BlockTable.TORCH)

	assert_bool(BoarBrain.wants_jump(world, FEET, Vector3.RIGHT)).is_false()
	assert_bool(BoarBrain.wants_jump(world, FEET, Vector3.LEFT)).is_false()
	assert_array(GiantPlanner.solid_cells(world, BoarBrain.body_box(FEET + Vector3.LEFT))).is_empty()


func test_a_tamed_boar_follows_beyond_four_blocks_and_stops_within_three() -> void:
	var player: Vector3 = FEET + Vector3(4.5, 0.0, 0.0)

	var walk: Vector3 = _brain.tamed_velocity(TICK, FEET, player, Vector3.INF)
	assert_vector(walk).is_equal_approx(Vector3(BoarBrain.CHARGE_SPEED, 0.0, 0.0), Vector3.ONE * 0.0001)

	# Between three and four blocks it keeps walking, then stops.
	assert_bool(_brain.tamed_velocity(TICK, FEET + Vector3(1.0, 0.0, 0.0), player, Vector3.INF) != Vector3.ZERO).is_true()
	assert_vector(_brain.tamed_velocity(TICK, FEET + Vector3(1.6, 0.0, 0.0), player, Vector3.INF)).is_equal(Vector3.ZERO)
	assert_vector(_brain.tamed_velocity(TICK, FEET + Vector3(1.0, 0.0, 0.0), player, Vector3.INF)).is_equal(Vector3.ZERO)


func test_a_tamed_boar_charges_its_enemy_and_strikes_it() -> void:
	var player: Vector3 = FEET + Vector3(10.0, 0.0, 0.0)
	var enemy: Vector3 = FEET + Vector3(0.0, 0.0, -6.0)

	var walk: Vector3 = _brain.tamed_velocity(TICK, FEET, player, enemy)

	assert_bool(_brain.charging).is_true()
	assert_vector(walk).is_equal_approx(Vector3(0.0, 0.0, -BoarBrain.CHARGE_SPEED), Vector3.ONE * 0.0001)
	assert_bool(_brain.strike_boar(FEET, enemy)).is_false()
	assert_bool(_brain.strike_boar(FEET, FEET + Vector3(0.95, 0.0, 0.0))).is_true()
	assert_bool(_brain.strike_boar(FEET, FEET + Vector3(0.95, 0.0, 0.0))).is_false()
