extends GdUnitTestSuite

const GROUND: int = 10
const START: Vector3 = Vector3(8.5, GROUND, 24.5)

var _world: FlatWorld
var _prey: Node3D
var _bearer: WorldBearer


func before_test() -> void:
	_world = FlatWorld.new(self, 3, GROUND)
	_prey = auto_free(Node3D.new())
	add_child(_prey)


func after_test() -> void:
	_world.free_nodes()


func _bring_out(prey_feet: Vector3) -> void:
	_prey.global_position = prey_feet
	_bearer = auto_free(WorldBearer.new())
	_bearer.setup(_world.data, _world.manager, START, _prey)
	add_child(_bearer)


func _run_ticks(ticks: int) -> void:
	for _tick: int in ticks:
		await get_tree().physics_frame
		_world.manager.flush()


func _thrown_blocks() -> int:
	var count: int = 0
	for child: Node in _bearer.get_children():
		if child is ThrownBlock:
			count += 1
	return count


func test_starts_at_full_health_and_can_always_be_hit() -> void:
	_bring_out(Vector3(8.5, GROUND, 4.5))

	assert_int(_bearer.health).is_equal(WorldBearer.MAX_HEALTH)
	assert_bool(_bearer.is_in_group(Boss.GROUP)).is_true()
	assert_bool(_bearer.is_hittable()).is_true()
	assert_bool(_bearer.hitbox().has_point(START + Vector3.UP * 2.0)).is_true()


func test_walks_at_the_player_across_open_ground() -> void:
	_bring_out(Vector3(8.5, GROUND, 4.5))

	await _run_ticks(120)

	assert_float(_bearer.feet().z).is_between(START.z - 8.0, START.z - 5.0)
	assert_float(_bearer.feet().y).is_equal_approx(GROUND, 0.02)


func test_breaks_a_wall_in_its_way() -> void:
	for x: int in range(4, 13):
		for y: int in range(GROUND, GROUND + 3):
			_world.data.set_block_world(x, y, 21, BlockTable.PLANKS)
	_world.rebuild()
	_bring_out(Vector3(8.5, GROUND, 4.5))

	await _run_ticks(360)

	assert_int(_world.data.get_block_world(8, GROUND + 1, 21)).is_equal(BlockTable.AIR)
	assert_float(_bearer.feet().z).is_less(21.0)


func test_stops_next_to_the_player_and_strikes() -> void:
	var blows: Array[int] = []
	_bring_out(START + Vector3(0.0, 0.0, -2.0))
	_bearer.hit_player.connect(func(damage: int, push: Vector3) -> void:
		blows.append(damage)
		assert_float(push.y).is_equal(WorldBearer.STRIKE_PUSH_LIFT)
		assert_float(push.z).is_equal_approx(-WorldBearer.STRIKE_PUSH_SPEED, 0.0001)
	)

	await _run_ticks(roundi(BearerAttacks.WINDUP_SECONDS * 60.0) + 10)

	assert_array(blows).is_equal([WorldBearer.STRIKE_DAMAGE] as Array[int])
	assert_float(_bearer.feet().z).is_equal_approx(START.z, 0.05)


func test_tears_the_block_behind_it_and_throws_it() -> void:
	_bring_out(Vector3(8.5, GROUND, 4.5))
	_bearer.attacks.retry_throw()

	await _run_ticks(2)

	assert_int(_thrown_blocks()).is_equal(1)
	assert_int(_world.data.surface_height(8, 26)).is_equal(GROUND - 2)


func test_never_tears_the_altar() -> void:
	_world.data.set_block_world(8, GROUND, 26, BlockTable.ALTAR)
	_bring_out(Vector3(8.5, GROUND, 4.5))
	_bearer.attacks.retry_throw()

	await _run_ticks(2)

	assert_int(_thrown_blocks()).is_equal(0)
	assert_int(_world.data.get_block_world(8, GROUND, 26)).is_equal(BlockTable.ALTAR)


func test_the_last_blow_defeats_it_and_it_frees_itself() -> void:
	var defeats: Array[int] = [0]
	_bring_out(Vector3(8.5, GROUND, 4.5))
	_bearer.defeated.connect(func() -> void: defeats[0] += 1)

	assert_int(_bearer.take_hit(5)).is_equal(5)
	assert_int(_bearer.take_hit(WorldBearer.MAX_HEALTH)).is_equal(WorldBearer.MAX_HEALTH - 5)
	assert_int(_bearer.take_hit(5)).is_equal(0)
	assert_bool(_bearer.is_hittable()).is_false()
	await get_tree().create_timer(WorldBearer.FLASH_SECONDS * 2.0).timeout

	assert_int(defeats[0]).is_equal(1)
	assert_bool(is_instance_valid(_bearer)).is_false()
