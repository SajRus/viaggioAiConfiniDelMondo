extends GdUnitTestSuite


func test_the_nearest_flames_come_first() -> void:
	var points: PackedVector3Array = [
		Vector3(10, 0, 0), Vector3(1, 0, 0), Vector3(5, 0, 0), Vector3(-2, 0, 0), Vector3(7, 0, 0),
	]

	assert_array(Array(TorchLights.nearest_flames(points, Vector3.ZERO, 3))).is_equal([1, 3, 2])
	assert_array(Array(TorchLights.nearest_flames(points, Vector3.ZERO, 10))).is_equal([1, 3, 2, 4, 0])
	assert_array(Array(TorchLights.nearest_flames(points, Vector3.ZERO, 0))).is_empty()


func test_only_sixteen_of_two_hundred_torches_are_lit() -> void:
	var world: WorldData = WorldData.new(2, 2)
	for row: int in 10:
		for column: int in 20:
			world.set_block_world(column, 20 + row, 3, BlockTable.TORCH)
	var lights: TorchLights = auto_free(TorchLights.new())
	add_child(lights)

	lights.find_torches(world)
	lights.update(Vector3(0.5, 20.5, 3.5))

	assert_int(lights.flames.size()).is_equal(200)
	assert_int(lights.lit_count()).is_equal(TorchLights.MAX_LIT)
	var distances: PackedFloat32Array = PackedFloat32Array()
	for flame: Vector3 in lights.flames:
		distances.append(flame.distance_to(Vector3(0.5, 20.5, 3.5)))
	distances.sort()
	for light: Node in lights.get_children():
		var omni: OmniLight3D = light as OmniLight3D
		assert_bool(omni.shadow_enabled).is_false()
		assert_float(omni.omni_range).is_equal(8.0)
		if omni.visible:
			var distance: float = omni.position.distance_to(Vector3(0.5, 20.5, 3.5))
			assert_float(distance).is_less_equal(distances[TorchLights.MAX_LIT - 1] + 0.0001)


func test_wall_flames_lean_out_of_the_wall() -> void:
	var cell: Vector3i = Vector3i(4, 9, 6)

	assert_vector(TorchLights.flame_of(cell, BlockTable.TORCH)).is_equal_approx(Vector3(4.5, 9.6, 6.5), Vector3.ONE * 0.001)
	assert_float(TorchLights.flame_of(cell, BlockTable.TORCH_NORTH).z).is_less(6.5)
	assert_float(TorchLights.flame_of(cell, BlockTable.TORCH_SOUTH).z).is_greater(6.5)
	assert_float(TorchLights.flame_of(cell, BlockTable.TORCH_EAST).x).is_greater(4.5)
	assert_float(TorchLights.flame_of(cell, BlockTable.TORCH_WEST).x).is_less(4.5)


func test_placed_and_broken_torches_follow_the_edits() -> void:
	var world: WorldData = WorldData.new(1, 1)
	var node: ChunkNode = auto_free(ChunkNode.new(StandardMaterial3D.new()))
	add_child(node)
	var nodes: Array[ChunkNode] = [node]
	var manager: ChunkManager = ChunkManager.new(world, ChunkMesher.new(BlockRegistry), nodes)
	var lights: TorchLights = auto_free(TorchLights.new())
	add_child(lights)
	lights.find_torches(world)
	manager.block_changed.connect(lights.on_block_changed)

	manager.set_block(3, 10, 3, BlockTable.TORCH)
	manager.set_block(5, 10, 3, BlockTable.TORCH_EAST)
	lights.update(Vector3(4.0, 11.0, 3.0))
	assert_int(lights.lit_count()).is_equal(2)

	manager.set_block(3, 10, 3, BlockTable.AIR)
	manager.set_block(5, 10, 3, BlockTable.STONE)
	lights.update(Vector3(4.0, 11.0, 3.0))

	assert_array(lights.cells).is_empty()
	assert_int(lights.lit_count()).is_equal(0)
