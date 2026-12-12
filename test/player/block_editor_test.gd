extends GdUnitTestSuite

const FEET_FAR_AWAY: Vector3 = Vector3(3.5, 40.0, 3.5)

var _table: BlockTable = BlockRegistry
var _mesher: ChunkMesher = ChunkMesher.new(_table)
var _world: WorldData
var _manager: ChunkManager


func before_test() -> void:
	_world = WorldData.new(1, 1)
	var node: ChunkNode = auto_free(ChunkNode.new(StandardMaterial3D.new()))
	add_child(node)
	var nodes: Array[ChunkNode] = [node]
	_manager = ChunkManager.new(_world, _mesher, nodes)
	_world.set_block_world(8, 10, 8, BlockTable.STONE)


func _hit_top() -> VoxelHit:
	return VoxelHit.new(Vector3i(8, 10, 8), Vector3i(0, 1, 0), 2.0)


func test_break_writes_air_in_the_hit_block() -> void:
	assert_int(BlockEditor.break_block(_manager, _hit_top())).is_equal(0)
	assert_int(_world.get_block_world(8, 10, 8)).is_equal(BlockTable.AIR)


func test_break_without_a_target_does_nothing() -> void:
	assert_int(BlockEditor.break_block(_manager, null)).is_equal(-1)


func test_place_writes_next_to_the_hit_face() -> void:
	assert_bool(BlockEditor.place_block(_manager, _hit_top(), BlockTable.PLANKS, FEET_FAR_AWAY)).is_true()
	assert_int(_world.get_block_world(8, 11, 8)).is_equal(BlockTable.PLANKS)


func test_place_without_a_target_does_nothing() -> void:
	assert_bool(BlockEditor.place_block(_manager, null, BlockTable.PLANKS, FEET_FAR_AWAY)).is_false()


func test_place_from_inside_a_block_is_refused() -> void:
	var inside: VoxelHit = VoxelHit.new(Vector3i(8, 10, 8), Vector3i.ZERO, 0.0)

	assert_bool(BlockEditor.place_block(_manager, inside, BlockTable.PLANKS, FEET_FAR_AWAY)).is_false()


func test_place_on_an_occupied_cell_is_refused() -> void:
	_world.set_block_world(8, 11, 8, BlockTable.SAND)

	assert_bool(BlockEditor.place_block(_manager, _hit_top(), BlockTable.PLANKS, FEET_FAR_AWAY)).is_false()
	assert_int(_world.get_block_world(8, 11, 8)).is_equal(BlockTable.SAND)


func test_place_outside_the_world_is_refused() -> void:
	_world.set_block_world(8, 63, 8, BlockTable.STONE)
	var top: VoxelHit = VoxelHit.new(Vector3i(8, 63, 8), Vector3i(0, 1, 0), 2.0)

	assert_bool(BlockEditor.place_block(_manager, top, BlockTable.PLANKS, FEET_FAR_AWAY)).is_false()


func test_place_on_the_player_feet_is_refused() -> void:
	assert_bool(BlockEditor.place_block(_manager, _hit_top(), BlockTable.PLANKS, Vector3(8.5, 11.0, 8.5))).is_false()
	assert_int(_world.get_block_world(8, 11, 8)).is_equal(BlockTable.AIR)


func test_place_on_the_player_head_is_refused() -> void:
	_world.set_block_world(8, 13, 8, BlockTable.STONE)
	var underside: VoxelHit = VoxelHit.new(Vector3i(8, 13, 8), Vector3i(0, -1, 0), 2.0)

	assert_bool(BlockEditor.place_block(_manager, underside, BlockTable.PLANKS, Vector3(8.5, 11.0, 8.5))).is_false()


func test_place_right_next_to_the_player_is_allowed() -> void:
	assert_bool(BlockEditor.place_block(_manager, _hit_top(), BlockTable.PLANKS, Vector3(9.31, 11.0, 8.5))).is_true()


func test_block_overlapped_by_a_player_edge_is_refused() -> void:
	assert_bool(BlockEditor.place_block(_manager, _hit_top(), BlockTable.PLANKS, Vector3(9.29, 11.0, 8.5))).is_false()


func test_a_torch_stands_on_a_top_face_and_leans_on_a_side_face() -> void:
	var sides: Array[Vector3i] = [Vector3i(0, 0, 1), Vector3i(-1, 0, 0), Vector3i(0, 0, -1), Vector3i(1, 0, 0)]
	var leaning: Array[int] = [
		BlockTable.TORCH_NORTH, BlockTable.TORCH_EAST, BlockTable.TORCH_SOUTH, BlockTable.TORCH_WEST,
	]

	assert_bool(BlockEditor.place_block(_manager, _hit_top(), BlockTable.TORCH, FEET_FAR_AWAY)).is_true()
	assert_int(_world.get_block_world(8, 11, 8)).is_equal(BlockTable.TORCH)
	for side: int in sides.size():
		var hit: VoxelHit = VoxelHit.new(Vector3i(8, 10, 8), sides[side], 2.0)
		assert_bool(BlockEditor.place_block(_manager, hit, BlockTable.TORCH, FEET_FAR_AWAY)).is_true()
		var cell: Vector3i = Vector3i(8, 10, 8) + sides[side]
		# The wall is on the side of the stone: south of a torch north of it, and so on.
		assert_int(_world.get_block_world(cell.x, cell.y, cell.z)).is_equal(leaning[side])


func test_a_torch_does_not_hang_under_a_block_nor_lean_on_a_torch() -> void:
	var below: VoxelHit = VoxelHit.new(Vector3i(8, 10, 8), Vector3i.DOWN, 2.0)
	_world.set_block_world(5, 10, 5, BlockTable.TORCH)
	var beside_torch: VoxelHit = VoxelHit.new(Vector3i(5, 10, 5), Vector3i(1, 0, 0), 2.0)
	var on_torch: VoxelHit = VoxelHit.new(Vector3i(5, 10, 5), Vector3i.UP, 2.0)

	assert_bool(BlockEditor.place_block(_manager, below, BlockTable.TORCH, FEET_FAR_AWAY)).is_false()
	assert_bool(BlockEditor.place_block(_manager, beside_torch, BlockTable.TORCH, FEET_FAR_AWAY)).is_false()
	assert_bool(BlockEditor.place_block(_manager, on_torch, BlockTable.TORCH, FEET_FAR_AWAY)).is_false()
	assert_int(_world.get_block_world(8, 9, 8)).is_equal(BlockTable.AIR)


func test_a_torch_goes_where_the_player_stands_but_a_fence_does_not() -> void:
	var feet_on_top: Vector3 = Vector3(8.5, 11.0, 8.5)

	assert_bool(BlockEditor.place_block(_manager, _hit_top(), BlockTable.FENCE, feet_on_top)).is_false()
	assert_bool(BlockEditor.place_block(_manager, _hit_top(), BlockTable.TORCH, feet_on_top)).is_true()


func test_a_fence_is_refused_under_a_player_half_a_block_above_it() -> void:
	var feet_above: Vector3 = Vector3(8.5, 12.4, 8.5)

	assert_bool(BlockEditor.place_block(_manager, _hit_top(), BlockTable.FENCE, feet_above)).is_false()
	assert_bool(BlockEditor.place_block(_manager, _hit_top(), BlockTable.PLANKS, feet_above)).is_true()


func test_breaking_a_block_takes_the_torches_it_held() -> void:
	_world.set_block_world(8, 11, 8, BlockTable.TORCH)
	_world.set_block_world(8, 10, 7, BlockTable.TORCH_SOUTH)
	_world.set_block_world(9, 10, 8, BlockTable.TORCH_WEST)
	# Not held by the stone: it leans on another stone, to its west.
	_world.set_block_world(7, 10, 8, BlockTable.TORCH_WEST)
	_world.set_block_world(6, 10, 8, BlockTable.STONE)

	assert_int(BlockEditor.break_block(_manager, _hit_top())).is_equal(3)

	assert_int(_world.get_block_world(8, 11, 8)).is_equal(BlockTable.AIR)
	assert_int(_world.get_block_world(8, 10, 7)).is_equal(BlockTable.AIR)
	assert_int(_world.get_block_world(9, 10, 8)).is_equal(BlockTable.AIR)
	assert_int(_world.get_block_world(7, 10, 8)).is_equal(BlockTable.TORCH_WEST)


func test_a_block_placed_in_water_replaces_it() -> void:
	_world.set_block_world(8, 11, 8, BlockTable.WATER)

	assert_bool(BlockEditor.place_block(_manager, _hit_top(), BlockTable.PLANKS, FEET_FAR_AWAY)).is_true()
	assert_int(_world.get_block_world(8, 11, 8)).is_equal(BlockTable.PLANKS)


func test_a_torch_is_not_placed_in_water() -> void:
	_world.set_block_world(8, 11, 8, BlockTable.WATER)

	assert_bool(BlockEditor.place_block(_manager, _hit_top(), BlockTable.TORCH, FEET_FAR_AWAY)).is_false()
	assert_int(_world.get_block_world(8, 11, 8)).is_equal(BlockTable.WATER)


func test_water_is_placed_even_where_the_player_stands() -> void:
	var feet_on_top: Vector3 = Vector3(8.5, 11.0, 8.5)

	assert_bool(BlockEditor.place_block(_manager, _hit_top(), BlockTable.WATER, feet_on_top)).is_true()
	assert_int(_world.get_block_world(8, 11, 8)).is_equal(BlockTable.WATER)
