extends GdUnitTestSuite

const GROUND: int = 10
const CHUNKS: int = 6
const CENTER: Vector3 = Vector3(48.5, GROUND + 1, 48.5)

var _world: FlatWorld
var _prey: Node3D
var _cycle: DayCycle
var _inventory: Inventory
var _spawner: BoarSpawner


func before_test() -> void:
	_world = FlatWorld.new(self, CHUNKS, GROUND)
	var side: int = CHUNKS * ChunkData.SIZE_X
	for z: int in side:
		for x: int in side:
			_world.data.set_block_world(x, GROUND - 1, z, BlockTable.GRASS)
	_world.rebuild()
	_prey = auto_free(Node3D.new())
	add_child(_prey)
	_prey.global_position = Vector3(48.5, GROUND, 48.5)
	_cycle = DayCycle.new()
	_inventory = Inventory.new()
	_spawner = auto_free(BoarSpawner.new())
	_spawner.rng.seed = 11
	add_child(_spawner)
	_spawner.setup(_world.data, _prey, _cycle, _inventory)


func after_test() -> void:
	_world.free_nodes()


## Runs the spawner's clock for [param seconds] in one step.
func _wait(seconds: float) -> void:
	_spawner.call("_physics_process", seconds)


func test_boars_come_out_on_grass_between_24_and_40_blocks() -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 7

	for _boar: int in 50:
		var cell: Vector3i = BoarSpawner.spawn_cell(_world.data, CENTER, random)
		assert_that(cell).is_not_equal(BoarSpawner.NO_CELL)
		assert_int(_world.data.get_block_world(cell.x, cell.y, cell.z)).is_equal(BlockTable.GRASS)
		var middle: Vector3 = Vector3(cell.x + 0.5, cell.y, cell.z + 0.5)
		assert_float(BoarSpawner.flat_distance(middle, CENTER)).is_between(23.0, 41.0)


func test_never_on_anything_but_grass() -> void:
	var stone: WorldData = WorldData.new(CHUNKS, CHUNKS)
	for z: int in CHUNKS * ChunkData.SIZE_Z:
		for x: int in CHUNKS * ChunkData.SIZE_X:
			stone.set_block_world(x, GROUND, z, BlockTable.ARENA_STONE)

	assert_that(BoarSpawner.spawn_cell(stone, CENTER, RandomNumberGenerator.new())).is_equal(BoarSpawner.NO_CELL)


func test_one_boar_every_ten_seconds_up_to_eight() -> void:
	_wait(BoarSpawner.SPAWN_SECONDS - 0.5)
	assert_int(_spawner.boars.size()).is_equal(0)

	_wait(0.5)
	assert_int(_spawner.boars.size()).is_equal(1)
	for _turn: int in 12:
		_wait(BoarSpawner.SPAWN_SECONDS)

	assert_int(_spawner.boars.size()).is_equal(BoarSpawner.MAX_BOARS)
	assert_int(_spawner.get_child_count()).is_equal(BoarSpawner.MAX_BOARS)


func test_no_boar_comes_out_during_a_boss_fight() -> void:
	_spawner.blocked = true

	_wait(BoarSpawner.SPAWN_SECONDS * 3.0)

	assert_int(_spawner.boars.size()).is_equal(0)


func test_the_form_follows_the_hour_of_the_spawn() -> void:
	var day: Boar = _spawner.spawn()
	_cycle.seconds = 900.0
	var night: Boar = _spawner.spawn()
	_cycle.seconds = 60.0

	assert_int(day.brain.form).is_equal(BoarBrain.Form.DAY)
	assert_int(night.brain.form).is_equal(BoarBrain.Form.NIGHT)
	await get_tree().physics_frame
	assert_int(night.brain.form).is_equal(BoarBrain.Form.NIGHT)


func test_a_boar_left_beyond_64_blocks_goes_away() -> void:
	var near: Boar = _spawner.spawn_at(CENTER + Vector3(60.0, 0.0, 0.0), BoarBrain.Form.DAY)
	var far: Boar = _spawner.spawn_at(CENTER + Vector3(0.0, 0.0, -65.0), BoarBrain.Form.DAY)

	_wait(0.0)

	assert_array(_spawner.boars).is_equal([near] as Array[Boar])
	assert_bool(far.is_queued_for_deletion()).is_true()


func test_a_defeated_boar_leaves_its_meat() -> void:
	var boar: Boar = _spawner.spawn()

	boar.take_hit(BoarBrain.DAY_HEALTH)

	assert_int(_inventory.count_of(ItemTable.BOAR_MEAT)).is_equal(1)
	assert_array(_spawner.boars).is_empty()


func test_blows_are_passed_on() -> void:
	var blows: Array[int] = []
	_spawner.hit_player.connect(func(damage: int, _push: Vector3) -> void: blows.append(damage))
	_spawner.spawn_at(_prey.global_position + Vector3(0.8, 0.0, 0.0), BoarBrain.Form.NIGHT)

	await get_tree().physics_frame
	await get_tree().physics_frame

	assert_array(blows).is_equal([BoarBrain.NIGHT_DAMAGE] as Array[int])


func test_calm_takes_every_boar_away() -> void:
	for _boar: int in 3:
		_spawner.spawn()

	_spawner.calm()

	assert_array(_spawner.boars).is_empty()
	assert_int(_spawner.get_child_count()).is_equal(0)


func test_without_setup_nothing_comes_out() -> void:
	var idle: BoarSpawner = auto_free(BoarSpawner.new())
	add_child(idle)

	idle.call("_physics_process", BoarSpawner.SPAWN_SECONDS * 2.0)

	assert_object(idle.spawn()).is_null()
	assert_int(idle.get_child_count()).is_equal(0)


func test_up_to_four_boars_are_tamed_and_stop_counting_as_wild() -> void:
	var wild: Array[Boar] = []
	for _boar: int in 5:
		wild.append(_spawner.spawn())

	for boar: int in 4:
		assert_bool(_spawner.tame(wild[boar])).is_true()

	assert_bool(_spawner.tame(wild[4])).is_false()
	assert_bool(_spawner.tame(wild[0])).is_false()
	assert_int(_spawner.pets.size()).is_equal(BoarSpawner.MAX_PETS)
	assert_array(_spawner.boars).is_equal([wild[4]] as Array[Boar])
	assert_bool(wild[0].tamed).is_true()


func test_tamed_boars_stay_after_a_death_and_come_back_from_afar() -> void:
	var pet: Boar = _spawner.restore_pet(CENTER + Vector3(0.0, 0.0, 70.0), BoarBrain.Form.NIGHT)
	_spawner.spawn()

	_spawner.calm()
	_wait(0.0)

	assert_array(_spawner.boars).is_empty()
	assert_array(_spawner.pets).is_equal([pet] as Array[Boar])
	assert_float(BoarSpawner.flat_distance(pet.feet(), _prey.global_position)).is_less(2.0)
	assert_int(pet.brain.form).is_equal(BoarBrain.Form.NIGHT)
	assert_bool(pet.tamed).is_true()


func test_each_wild_boar_near_the_player_gets_the_nearest_tamed_boar() -> void:
	var player: Vector3 = _prey.global_position
	var west: Boar = _spawner.restore_pet(player + Vector3(-3.0, 0.0, 0.0), BoarBrain.Form.DAY)
	var east: Boar = _spawner.restore_pet(player + Vector3(3.0, 0.0, 0.0), BoarBrain.Form.DAY)
	var near_east: Boar = _spawner.spawn_at(player + Vector3(8.0, 0.0, 0.0), BoarBrain.Form.DAY)
	var far_east: Boar = _spawner.spawn_at(player + Vector3(9.5, 0.0, 1.0), BoarBrain.Form.DAY)
	var far_away: Boar = _spawner.spawn_at(player + Vector3(-14.0, 0.0, 0.0), BoarBrain.Form.DAY)

	_spawner.assign_defenders()

	assert_object(east.enemy).is_same(near_east)
	assert_object(west.enemy).is_null()
	assert_bool(far_east != null and far_away != null).is_true()


func test_a_wild_boar_defeated_by_a_tamed_one_leaves_its_meat() -> void:
	var pet: Boar = _spawner.restore_pet(_prey.global_position, BoarBrain.Form.NIGHT)
	var wild: Boar = _spawner.spawn_at(_prey.global_position + Vector3(0.95, 0.0, 0.0), BoarBrain.Form.DAY)
	pet.enemy = wild

	for _blow: int in 5:
		wild.take_hit(BoarBrain.damage_of(pet.brain.form))

	assert_int(_inventory.count_of(ItemTable.BOAR_MEAT)).is_equal(1)


func test_tamed_boars_coming_back_take_different_places() -> void:
	var far: Vector3 = CENTER + Vector3(0.0, 0.0, 40.0)
	var pets: Array[Boar] = []
	for pet: int in BoarSpawner.MAX_PETS:
		pets.append(_spawner.restore_pet(far, BoarBrain.Form.DAY))

	_wait(0.0)

	for pet: int in pets.size():
		for other: int in range(pet + 1, pets.size()):
			assert_float(pets[pet].feet().distance_to(pets[other].feet())).is_greater(1.0)
