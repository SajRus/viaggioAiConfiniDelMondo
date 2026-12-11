extends GdUnitTestSuite

const FLOOR_TOP: int = 10
const TOLERANCE: float = 0.02

var _table: BlockTable = BlockRegistry
var _mesher: ChunkMesher = ChunkMesher.new(_table)
var _world: WorldData
var _chunk_node: ChunkNode
var _player: Player
var _entered_block: bool = false


func before_test() -> void:
	_world = WorldData.new(1, 1)
	for z: int in ChunkData.SIZE_Z:
		for x: int in ChunkData.SIZE_X:
			for y: int in FLOOR_TOP:
				_world.set_block_world(x, y, z, BlockTable.STONE)
	_chunk_node = auto_free(ChunkNode.new(StandardMaterial3D.new()))
	add_child(_chunk_node)
	var scene: PackedScene = load("res://src/player/player.tscn")
	_player = auto_free(scene.instantiate())
	_entered_block = false


func _build_and_spawn(feet: Vector3) -> void:
	_chunk_node.rebuild(_mesher, _world.chunks[0])
	add_child(_player)
	_player.global_position = feet
	await get_tree().physics_frame


func _run_ticks(ticks: int) -> void:
	for _tick: int in ticks:
		await get_tree().physics_frame
		if VoxelAudit.box_overlaps_solid(_world, _table, Player.box_at(_player.global_position, TOLERANCE)):
			_entered_block = true


func _add_wall(x: int, height: int, id: int = BlockTable.STONE) -> void:
	for z: int in ChunkData.SIZE_Z:
		for y: int in range(FLOOR_TOP, FLOOR_TOP + height):
			_world.set_block_world(x, y, z, id)


func test_player_lands_on_the_floor() -> void:
	await _build_and_spawn(Vector3(8.5, 14.0, 8.5))

	await _run_ticks(90)

	assert_float(_player.global_position.y).is_equal_approx(FLOOR_TOP, 0.02)
	assert_bool(_player.is_on_floor()).is_true()
	assert_bool(_entered_block).is_false()


func test_wall_stops_the_player() -> void:
	_add_wall(12, 4)
	await _build_and_spawn(Vector3(9.5, FLOOR_TOP + 0.1, 8.5))
	_player.wish_move = Vector2.RIGHT

	await _run_ticks(90)

	assert_float(_player.global_position.x).is_between(11.5, 11.72)
	assert_bool(_entered_block).is_false()


func test_standing_on_a_block_corner_does_not_jitter() -> void:
	_world.set_block_world(8, FLOOR_TOP, 8, BlockTable.STONE)
	await _build_and_spawn(Vector3(7.75, FLOOR_TOP + 1.05, 7.75))
	await _run_ticks(30)
	var settled: Vector3 = _player.global_position

	await _run_ticks(120)

	assert_float(settled.y).is_equal_approx(FLOOR_TOP + 1.0, 0.02)
	assert_vector(_player.global_position).is_equal_approx(settled, Vector3.ONE * 0.005)
	assert_bool(_player.is_on_floor()).is_true()


func test_jump_clears_one_block() -> void:
	_add_wall(10, 1)
	await _build_and_spawn(Vector3(8.5, FLOOR_TOP + 0.1, 8.5))
	_player.wish_move = Vector2.RIGHT
	_player.wish_jump = true

	await _run_ticks(60)

	assert_float(_player.global_position.x).is_greater(11.0)
	assert_bool(_entered_block).is_false()


func test_jump_does_not_clear_two_blocks() -> void:
	_add_wall(10, 2)
	await _build_and_spawn(Vector3(8.5, FLOOR_TOP + 0.1, 8.5))
	_player.wish_move = Vector2.RIGHT
	_player.wish_jump = true

	await _run_ticks(90)

	assert_float(_player.global_position.x).is_less(9.75)
	assert_bool(_entered_block).is_false()


## The jump rises about 1.54 blocks at 60 ticks, over the 1.5 of a fence: Sajmir
## chose to let the player jump fences. Boars never try.
func test_jump_clears_a_fence() -> void:
	_add_wall(10, 1, BlockTable.FENCE)
	await _build_and_spawn(Vector3(8.5, FLOOR_TOP + 0.1, 8.5))
	_player.wish_move = Vector2.RIGHT
	_player.wish_jump = true

	await _run_ticks(90)

	assert_float(_player.global_position.x).is_greater(11.0)
	assert_bool(_entered_block).is_false()


func test_walking_does_not_cross_a_fence() -> void:
	_add_wall(10, 1, BlockTable.FENCE)
	await _build_and_spawn(Vector3(8.5, FLOOR_TOP + 0.1, 8.5))
	_player.wish_move = Vector2.RIGHT

	await _run_ticks(90)

	assert_float(_player.global_position.x).is_less(9.75)
	assert_bool(_entered_block).is_false()


func test_the_player_walks_through_torches() -> void:
	_add_wall(10, 2, BlockTable.TORCH)
	await _build_and_spawn(Vector3(8.5, FLOOR_TOP + 0.1, 8.5))
	_player.wish_move = Vector2.RIGHT

	await _run_ticks(60)

	assert_float(_player.global_position.x).is_greater(11.0)


func test_the_player_stands_on_a_fence_half_a_block_up() -> void:
	_add_wall(10, 1, BlockTable.FENCE)
	await _build_and_spawn(Vector3(10.5, FLOOR_TOP + 2.0, 8.5))

	await _run_ticks(60)

	assert_float(_player.global_position.y).is_equal_approx(FLOOR_TOP + 1.5, 0.02)
	assert_bool(_player.is_on_floor()).is_true()


func test_player_fits_under_a_two_block_ceiling() -> void:
	for z: int in ChunkData.SIZE_Z:
		for x: int in range(10, 13):
			_world.set_block_world(x, FLOOR_TOP + 2, z, BlockTable.STONE)
	await _build_and_spawn(Vector3(8.5, FLOOR_TOP + 0.1, 8.5))
	_player.wish_move = Vector2.RIGHT

	await _run_ticks(60)

	assert_float(_player.global_position.x).is_greater(12.5)
	assert_bool(_entered_block).is_false()


func test_player_does_not_fit_under_a_one_block_ceiling() -> void:
	for z: int in ChunkData.SIZE_Z:
		for x: int in range(10, 13):
			_world.set_block_world(x, FLOOR_TOP + 1, z, BlockTable.STONE)
	await _build_and_spawn(Vector3(8.5, FLOOR_TOP + 0.1, 8.5))
	_player.wish_move = Vector2.RIGHT

	await _run_ticks(60)

	assert_float(_player.global_position.x).is_less(9.75)
	assert_bool(_entered_block).is_false()


func test_rebuilt_collision_removes_the_block_under_the_player() -> void:
	_world.set_block_world(8, FLOOR_TOP, 8, BlockTable.STONE)
	await _build_and_spawn(Vector3(8.5, FLOOR_TOP + 1.05, 8.5))
	await _run_ticks(30)
	assert_float(_player.global_position.y).is_equal_approx(FLOOR_TOP + 1.0, 0.02)

	_world.set_block_world(8, FLOOR_TOP, 8, BlockTable.AIR)
	_chunk_node.rebuild(_mesher, _world.chunks[0])
	await _run_ticks(45)

	assert_float(_player.global_position.y).is_equal_approx(FLOOR_TOP, 0.02)


func test_rebuilt_collision_adds_a_new_wall() -> void:
	await _build_and_spawn(Vector3(8.5, FLOOR_TOP + 0.1, 8.5))
	await _run_ticks(10)

	_add_wall(12, 4)
	_chunk_node.rebuild(_mesher, _world.chunks[0])
	_player.wish_move = Vector2.RIGHT
	await _run_ticks(90)

	assert_float(_player.global_position.x).is_between(11.5, 11.72)
	assert_bool(_entered_block).is_false()


func test_long_fall_at_top_speed_does_not_pass_through_the_floor() -> void:
	await _build_and_spawn(Vector3(8.5, ChunkData.SIZE_Y - 2.0, 8.5))

	await _run_ticks(180)

	assert_float(_player.global_position.y).is_equal_approx(FLOOR_TOP, 0.02)
	assert_bool(_entered_block).is_false()


func test_a_push_knocks_the_player_back_and_fades() -> void:
	await _build_and_spawn(Vector3(8.5, FLOOR_TOP + 0.1, 8.5))
	await _run_ticks(10)

	_player.push(Vector3(-9.0, 6.0, 0.0))
	await _run_ticks(5)
	var lifted: float = _player.global_position.y
	await _run_ticks(85)

	assert_float(lifted).is_greater(FLOOR_TOP + 0.3)
	# The push fades in half a second: about 2.25 blocks.
	assert_float(_player.global_position.x).is_between(5.5, 7.0)
	assert_float(_player.global_position.y).is_equal_approx(FLOOR_TOP, 0.02)
	assert_float(_player.velocity.x).is_equal(0.0)
	assert_bool(_entered_block).is_false()


func test_landing_reports_the_height_fallen() -> void:
	var falls: Array[float] = []
	_player.landed.connect(func(height: float) -> void: falls.append(height))
	await _build_and_spawn(Vector3(8.5, FLOOR_TOP + 6.0, 8.5))

	await _run_ticks(90)

	assert_int(falls.size()).is_equal(1)
	assert_float(falls[0]).is_equal_approx(6.0, 0.05)
	assert_int(Health.fall_damage(falls[0])).is_equal(3)


func test_a_jump_on_flat_ground_does_no_harm() -> void:
	var falls: Array[float] = []
	_player.landed.connect(func(height: float) -> void: falls.append(height))
	await _build_and_spawn(Vector3(8.5, FLOOR_TOP + 0.1, 8.5))
	await _run_ticks(30)
	falls.clear()

	_player.wish_jump = true
	await _run_ticks(2)
	_player.wish_jump = false
	await _run_ticks(60)

	assert_int(falls.size()).is_equal(1)
	assert_float(falls[0]).is_between(1.0, 1.6)
	assert_int(Health.fall_damage(falls[0])).is_equal(0)


func test_teleport_does_not_count_as_a_fall() -> void:
	var falls: Array[float] = []
	_player.landed.connect(func(height: float) -> void: falls.append(height))
	await _build_and_spawn(Vector3(8.5, FLOOR_TOP + 0.1, 8.5))
	await _run_ticks(30)
	falls.clear()

	_player.teleport(Vector3(4.5, FLOOR_TOP, 4.5))
	await _run_ticks(10)

	for height: float in falls:
		assert_float(height).is_less(0.2)


func test_a_flying_player_rises_holds_the_height_and_stops_at_walls() -> void:
	_add_wall(12, 6)
	await _build_and_spawn(Vector3(9.5, FLOOR_TOP + 0.1, 8.5))
	_player.can_fly = true
	_player.set_flying(true)
	_player.wish_jump = true

	await _run_ticks(30)
	_player.wish_jump = false
	var height: float = _player.global_position.y
	_player.wish_move = Vector2.RIGHT
	await _run_ticks(60)

	assert_float(height).is_greater(FLOOR_TOP + 2.5)
	assert_float(_player.global_position.y).is_equal_approx(height, 0.001)
	assert_float(_player.global_position.x).is_between(11.5, 11.72)
	assert_bool(_player.flying).is_true()
	assert_bool(_entered_block).is_false()


func test_sinking_onto_the_ground_ends_the_flight() -> void:
	await _build_and_spawn(Vector3(8.5, FLOOR_TOP + 3.0, 8.5))
	_player.can_fly = true
	_player.set_flying(true)
	_player.wish_sink = true

	await _run_ticks(60)

	assert_bool(_player.flying).is_false()
	assert_float(_player.global_position.y).is_equal_approx(FLOOR_TOP, 0.02)


func test_flight_started_on_the_ground_lasts() -> void:
	await _build_and_spawn(Vector3(8.5, FLOOR_TOP + 0.1, 8.5))
	await _run_ticks(30)
	_player.can_fly = true
	_player.set_flying(true)

	await _run_ticks(30)

	assert_bool(_player.flying).is_true()


func test_without_permission_there_is_no_flight() -> void:
	await _build_and_spawn(Vector3(8.5, FLOOR_TOP + 0.1, 8.5))

	_player.set_flying(true)

	assert_bool(_player.flying).is_false()
