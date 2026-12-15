extends GdUnitTestSuite

## Swimming (RF-41) in a pool of stone: water for x < BANK, then the bank.

const FLOOR_TOP: int = 10
const DEPTH: int = 4
const SURFACE: int = FLOOR_TOP + DEPTH
const BANK: int = 10

var _world: FlatWorld
var _player: Player
var _falls: Array[float] = []


func before_test() -> void:
	_world = FlatWorld.new(self, 1, FLOOR_TOP)
	var scene: PackedScene = load("res://src/player/player.tscn")
	_player = auto_free(scene.instantiate())
	_player.blocks = _world.data
	_falls = []
	_player.landed.connect(func(height: float) -> void: _falls.append(height))


func after_test() -> void:
	_world.free_nodes()


## Fills the pool up to SURFACE; the bank rises [param bank_height] above it.
func _spawn_in_pool(feet: Vector3, bank_height: int = 0) -> void:
	for z: int in ChunkData.SIZE_Z:
		for x: int in ChunkData.SIZE_X:
			var top: int = SURFACE if x < BANK else SURFACE + bank_height
			for y: int in range(FLOOR_TOP, top):
				_world.data.set_block_world(x, y, z, BlockTable.WATER if x < BANK else BlockTable.STONE)
	_world.rebuild()
	add_child(_player)
	_player.teleport(feet)
	await get_tree().physics_frame


func _run_ticks(ticks: int) -> void:
	for _tick: int in ticks:
		await get_tree().physics_frame


func test_the_player_sinks_slowly_and_rises_with_the_jump() -> void:
	await _spawn_in_pool(Vector3(5.5, FLOOR_TOP + 2.0, 8.5))
	await _run_ticks(5)
	var start: float = _player.global_position.y

	await _run_ticks(30)
	var sunk: float = _player.global_position.y
	_player.wish_jump = true
	await _run_ticks(30)

	assert_float(start - sunk).is_equal_approx(1.0, 0.1)
	assert_float(_player.global_position.y - sunk).is_equal_approx(2.0, 0.15)


func test_the_player_walks_slowly_on_the_bottom() -> void:
	await _spawn_in_pool(Vector3(2.5, FLOOR_TOP + 0.1, 8.5))
	await _run_ticks(15)
	var start: float = _player.global_position.x
	_player.wish_move = Vector2.RIGHT

	await _run_ticks(60)

	assert_float(_player.global_position.x - start).is_equal_approx(3.0, 0.15)
	assert_float(_player.global_position.y).is_equal_approx(FLOOR_TOP, 0.02)


func test_a_fall_into_water_does_no_harm() -> void:
	await _spawn_in_pool(Vector3(5.5, ChunkData.SIZE_Y - 2.0, 8.5))

	await _run_ticks(240)

	assert_bool(_player.is_on_floor()).is_true()
	assert_bool(_player.in_water).is_true()
	assert_array(_falls).is_empty()


func test_one_block_of_water_breaks_a_fall_at_top_speed() -> void:
	_world.data.set_block_world(8, FLOOR_TOP, 8, BlockTable.WATER)
	add_child(_player)
	_player.teleport(Vector3(8.5, ChunkData.SIZE_Y - 2.0, 8.5))

	await _run_ticks(180)

	assert_float(_player.global_position.y).is_equal_approx(FLOOR_TOP, 0.02)
	assert_array(_falls).is_empty()


func test_a_fall_is_measured_from_where_the_swim_ends() -> void:
	await _spawn_in_pool(Vector3(5.5, SURFACE - 1.0, 8.5))
	await _run_ticks(5)
	for y: int in range(FLOOR_TOP, SURFACE):
		for z: int in ChunkData.SIZE_Z:
			for x: int in BANK:
				_world.data.set_block_world(x, y, z, BlockTable.AIR)
	var height: float = _player.global_position.y - FLOOR_TOP

	await _run_ticks(60)

	assert_int(_falls.size()).is_equal(1)
	assert_float(_falls[0]).is_equal_approx(height, 0.1)


func test_the_player_climbs_a_bank_level_with_the_water() -> void:
	await _spawn_in_pool(Vector3(7.5, FLOOR_TOP + 1.0, 8.5))
	_player.wish_move = Vector2.RIGHT
	_player.wish_jump = true

	await _run_ticks(120)
	_player.wish_jump = false
	_player.wish_move = Vector2.ZERO
	await _run_ticks(60)

	assert_float(_player.global_position.x).is_greater(BANK)
	assert_float(_player.global_position.y).is_equal_approx(SURFACE, 0.02)


func test_the_player_climbs_a_bank_one_block_above_the_water() -> void:
	await _spawn_in_pool(Vector3(7.5, FLOOR_TOP + 1.0, 8.5), 1)
	_player.wish_move = Vector2.RIGHT
	_player.wish_jump = true

	await _run_ticks(120)
	_player.wish_jump = false
	_player.wish_move = Vector2.ZERO
	await _run_ticks(60)

	assert_float(_player.global_position.x).is_greater(BANK)
	assert_float(_player.global_position.y).is_equal_approx(SURFACE + 1.0, 0.02)


func test_a_bank_two_blocks_above_the_water_is_too_high() -> void:
	await _spawn_in_pool(Vector3(7.5, FLOOR_TOP + 1.0, 8.5), 2)
	_player.wish_move = Vector2.RIGHT
	_player.wish_jump = true

	await _run_ticks(180)

	assert_float(_player.global_position.x).is_less(BANK)


func test_flight_ignores_the_water() -> void:
	await _spawn_in_pool(Vector3(2.5, FLOOR_TOP + 1.0, 8.5))
	_player.can_fly = true
	_player.set_flying(true)
	_player.wish_move = Vector2.RIGHT

	await _run_ticks(30)

	assert_float(_player.global_position.x).is_equal_approx(2.5 + PlayerMotion.FLY_SPEED * 0.5, 0.3)
	assert_float(_player.global_position.y).is_equal_approx(FLOOR_TOP + 1.0, 0.05)
