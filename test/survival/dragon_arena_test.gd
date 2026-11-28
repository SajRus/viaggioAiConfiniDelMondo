extends GdUnitTestSuite

const TICK: float = 1.0 / 60.0
const HALF: int = 7
const TOP: Vector3i = Vector3i(8, 10, 8)
const ON_ARENA: Vector3 = Vector3(10.5, 11.0, 6.5)
const LIMIT_TICKS: int = 60 * 60

var _data: WorldData
var _inventory: Inventory
var _prey: Node3D
var _arena: DragonArena


func before_test() -> void:
	_data = WorldData.new(1, 1)
	for z: int in range(TOP.z - HALF, TOP.z + HALF + 1):
		for x: int in range(TOP.x - HALF, TOP.x + HALF + 1):
			_data.set_block_world(x, TOP.y, z, BlockTable.ARENA_STONE)
	_data.set_block_world(TOP.x + 1, TOP.y, TOP.z, BlockTable.PLANKS)
	_inventory = Inventory.new()
	_prey = auto_free(Node3D.new())
	add_child(_prey)
	_prey.global_position = Vector3(0.5, 20.0, 0.5)
	_arena = auto_free(DragonArena.new())
	add_child(_arena)
	_arena.setup(_data, TOP, HALF, _inventory, _prey)


## Steps the prey onto the arena and waits for the dragon.
func _wake() -> Dragon:
	_prey.global_position = ON_ARENA
	await get_tree().physics_frame
	await get_tree().physics_frame
	return _arena.dragon


func _land(dragon: Dragon) -> void:
	for _tick: int in LIMIT_TICKS:
		if dragon.brain.state == DragonBrain.State.LANDED:
			return
		dragon.brain.update(TICK, _prey.global_position)


func _defeat(dragon: Dragon) -> void:
	_land(dragon)
	dragon.take_hit(DragonBrain.MAX_HEALTH)


func test_only_arena_stone_inside_the_square_counts_as_the_arena() -> void:
	assert_bool(_arena.is_on_arena(ON_ARENA)).is_true()
	assert_bool(_arena.is_on_arena(Vector3(TOP.x - HALF + 0.1, 11.0, TOP.z + HALF + 0.9))).is_true()
	# Planks built on the arena, the stone seen from below, a block too far.
	assert_bool(_arena.is_on_arena(Vector3(TOP.x + 1.5, 11.0, TOP.z + 0.5))).is_false()
	assert_bool(_arena.is_on_arena(Vector3(10.5, 9.0, 6.5))).is_false()
	assert_bool(_arena.is_on_arena(Vector3(10.5, 13.0, 6.5))).is_false()
	_data.set_block_world(0, TOP.y, 0, BlockTable.ARENA_STONE)
	assert_bool(_arena.is_on_arena(Vector3(0.5, 11.0, 0.5))).is_false()


func test_an_arena_that_was_never_set_up_never_wakes() -> void:
	var idle: DragonArena = auto_free(DragonArena.new())
	add_child(idle)

	assert_bool(idle.is_on_arena(ON_ARENA)).is_false()


func test_the_dragon_sleeps_until_the_player_steps_on_the_arena() -> void:
	await get_tree().physics_frame
	assert_object(_arena.dragon).is_null()

	var dragon: Dragon = await _wake()

	assert_object(dragon).is_not_null()
	assert_bool(dragon.is_in_group(Boss.GROUP)).is_true()
	assert_int(dragon.brain.health).is_equal(DragonBrain.MAX_HEALTH)
	assert_bool(dragon.brain.is_inside_flight_volume(dragon.brain.position)).is_true()


func test_the_dragon_flies_over_this_arena() -> void:
	var dragon: Dragon = await _wake()

	_land(dragon)

	assert_vector(dragon.brain.position).is_equal_approx(ON_ARENA, Vector3.ONE * 0.0001)
	assert_bool(dragon.is_hittable()).is_true()
	assert_bool(dragon.hitbox().has_point(ON_ARENA + Vector3.UP)).is_true()


func test_a_dive_on_the_player_is_passed_on() -> void:
	var blows: Array[int] = []
	_arena.hit_player.connect(func(damage: int, _push: Vector3) -> void: blows.append(damage))
	var dragon: Dragon = await _wake()

	_land(dragon)

	assert_array(blows).is_equal([DragonBrain.DIVE_DAMAGE] as Array[int])


func test_the_defeated_dragon_leaves_the_border_gem_and_never_comes_back() -> void:
	var defeats: Array[int] = [0]
	_arena.dragon_defeated.connect(func() -> void: defeats[0] += 1)
	var dragon: Dragon = await _wake()

	_defeat(dragon)
	await get_tree().create_timer(Dragon.FLASH_SECONDS * 2.0).timeout

	assert_bool(_arena.defeated).is_true()
	assert_int(defeats[0]).is_equal(1)
	assert_int(_inventory.count_of(ItemTable.BORDER_GEM)).is_equal(1)
	assert_bool(is_instance_valid(dragon)).is_false()
	assert_object(_arena.dragon).is_null()
	await get_tree().physics_frame
	assert_object(_arena.dragon).is_null()


func test_with_a_full_inventory_the_gem_waits_for_a_free_slot() -> void:
	for slot: int in Inventory.SLOTS:
		_inventory.items[slot] = BlockTable.DIRT
		_inventory.counts[slot] = ItemTable.stack_limit(BlockTable.DIRT)
	var dragon: Dragon = await _wake()

	_defeat(dragon)
	await get_tree().physics_frame
	assert_int(_inventory.count_of(ItemTable.BORDER_GEM)).is_equal(0)
	_inventory.remove(BlockTable.DIRT, ItemTable.stack_limit(BlockTable.DIRT))
	await get_tree().physics_frame
	await get_tree().physics_frame

	assert_int(_inventory.count_of(ItemTable.BORDER_GEM)).is_equal(1)


func test_calming_the_dragon_wakes_it_again_at_full_health() -> void:
	var dragon: Dragon = await _wake()
	_land(dragon)
	dragon.take_hit(10)

	_arena.calm()
	await get_tree().physics_frame
	var again: Dragon = await _wake()

	assert_bool(is_instance_valid(dragon)).is_false()
	assert_object(again).is_not_null()
	assert_int(again.brain.health).is_equal(DragonBrain.MAX_HEALTH)
	assert_int(get_tree().get_nodes_in_group(Boss.GROUP).size()).is_equal(1)
