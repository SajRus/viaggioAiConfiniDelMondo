extends GdUnitTestSuite

const GROUND: int = 10
const ALTAR: Vector3i = Vector3i(24, GROUND, 24)

var _world: FlatWorld
var _prey: Node3D
var _spawner: BearerSpawner


func before_test() -> void:
	_world = FlatWorld.new(self, 3, GROUND)
	_prey = auto_free(Node3D.new())
	add_child(_prey)
	_prey.global_position = Vector3(24.5, GROUND, 30.5)
	_spawner = auto_free(BearerSpawner.new())
	add_child(_spawner)
	_spawner.setup(_world.data, _world.manager, _prey)


func after_test() -> void:
	_world.free_nodes()


func test_nothing_comes_out_before_the_gems_are_placed() -> void:
	await get_tree().physics_frame

	assert_object(_spawner.bearer).is_null()


func test_the_giant_comes_out_north_of_the_altar() -> void:
	_spawner.summon(ALTAR)

	assert_bool(_spawner.summoned).is_true()
	assert_object(_spawner.bearer).is_not_null()
	assert_vector(_spawner.bearer.feet()).is_equal(Vector3(24.5, GROUND, 22.5))
	assert_bool(_spawner.bearer.hitbox().intersects(AABB(Vector3(ALTAR), Vector3.ONE))).is_false()


func test_a_second_summon_brings_no_second_giant() -> void:
	_spawner.summon(ALTAR)
	var first: WorldBearer = _spawner.bearer

	_spawner.summon(ALTAR)

	assert_object(_spawner.bearer).is_same(first)
	assert_int(get_tree().get_nodes_in_group(Boss.GROUP).size()).is_equal(1)


func test_after_the_player_dies_it_comes_back_only_near_the_altar() -> void:
	_spawner.summon(ALTAR)
	var first: WorldBearer = _spawner.bearer
	first.take_hit(10)

	_spawner.calm()
	_prey.global_position = Vector3(24.5, GROUND, 24.5 + BearerSpawner.RETURN_DISTANCE + 3.0)
	await get_tree().physics_frame
	assert_object(_spawner.bearer).is_null()
	assert_bool(is_instance_valid(first)).is_false()

	_prey.global_position = Vector3(24.5, GROUND, 24.5 + BearerSpawner.RETURN_DISTANCE - 3.0)
	await get_tree().physics_frame

	assert_object(_spawner.bearer).is_not_null()
	assert_int(_spawner.bearer.health).is_equal(WorldBearer.MAX_HEALTH)


func test_once_defeated_it_never_comes_back() -> void:
	var defeats: Array[int] = [0]
	_spawner.bearer_defeated.connect(func() -> void: defeats[0] += 1)
	_spawner.summon(ALTAR)

	_spawner.bearer.take_hit(WorldBearer.MAX_HEALTH)
	await get_tree().create_timer(WorldBearer.FLASH_SECONDS * 2.0).timeout
	await get_tree().physics_frame

	assert_bool(_spawner.defeated).is_true()
	assert_int(defeats[0]).is_equal(1)
	assert_object(_spawner.bearer).is_null()
	assert_array(get_tree().get_nodes_in_group(Boss.GROUP)).is_empty()
