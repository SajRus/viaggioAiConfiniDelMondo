extends GdUnitTestSuite

const CELL: Vector3i = Vector3i(5, 10, 7)

var _mesher: ChunkMesher = ChunkMesher.new(BlockRegistry)


func _surfaces(chunk: ChunkData) -> Array[ChunkSurfaceArrays]:
	return _mesher.build_surfaces(chunk)


func test_water_has_a_surface_of_its_own_and_no_collision() -> void:
	var chunk: ChunkData = ChunkData.new()
	chunk.set_block(CELL.x, CELL.y, CELL.z, BlockTable.WATER)

	var surfaces: Array[ChunkSurfaceArrays] = _surfaces(chunk)

	assert_int(surfaces[ChunkMesher.SURFACE_WATER].face_count).is_equal(6)
	assert_int(surfaces[ChunkMesher.SURFACE_TRANSPARENT].face_count).is_equal(0)
	assert_int(surfaces[ChunkMesher.SURFACE_OPAQUE].face_count).is_equal(0)
	assert_int(ChunkCollision.build_faces(surfaces).size()).is_equal(0)


func test_water_hides_no_face_and_two_waters_share_none() -> void:
	var chunk: ChunkData = ChunkData.new()
	chunk.set_block(CELL.x, CELL.y, CELL.z, BlockTable.WATER)
	chunk.set_block(CELL.x + 1, CELL.y, CELL.z, BlockTable.WATER)
	chunk.set_block(CELL.x, CELL.y - 1, CELL.z, BlockTable.SAND)

	var surfaces: Array[ChunkSurfaceArrays] = _surfaces(chunk)

	# Two waters: 10 faces, less the one on the sand. The sand shows all six.
	assert_int(surfaces[ChunkMesher.SURFACE_WATER].face_count).is_equal(9)
	assert_int(surfaces[ChunkMesher.SURFACE_OPAQUE].face_count).is_equal(6)
	assert_int(ChunkCollision.build_faces(surfaces).size()).is_equal(6 * 6)


func test_water_beside_glass_shows_both_faces() -> void:
	var chunk: ChunkData = ChunkData.new()
	chunk.set_block(CELL.x, CELL.y, CELL.z, BlockTable.WATER)
	chunk.set_block(CELL.x + 1, CELL.y, CELL.z, BlockTable.GLASS)

	var surfaces: Array[ChunkSurfaceArrays] = _surfaces(chunk)

	assert_int(surfaces[ChunkMesher.SURFACE_WATER].face_count).is_equal(6)
	assert_int(surfaces[ChunkMesher.SURFACE_TRANSPARENT].face_count).is_equal(6)


func test_water_does_not_block_bodies() -> void:
	assert_int(BlockRegistry.collides[BlockTable.WATER]).is_equal(0)
	assert_int(BlockRegistry.occluding[BlockTable.WATER]).is_equal(0)
	assert_int(BlockRegistry.liquid[BlockTable.WATER]).is_equal(1)


func test_lakes_fill_the_valleys_up_to_the_water_level() -> void:
	var generator: TerrainGenerator = TerrainGenerator.new(1)
	var world: WorldData = WorldData.new(16, 16)
	for index: int in world.chunks.size():
		var coords: Vector2i = world.coords_of(index)
		generator.fill_chunk(world.chunks[index], coords.x, coords.y)
	var water: int = 0

	for z: int in 256:
		for x: int in 256:
			var height: int = generator.height_at(x, z)
			var wet: bool = world.get_block_world(x, TerrainGenerator.WATER_LEVEL, z) == BlockTable.WATER
			if height < TerrainGenerator.WATER_LEVEL and not generator.is_dry_column(x, z):
				assert_bool(wet).is_true()
				water += 1
			else:
				assert_bool(wet).is_false()
			assert_int(world.get_block_world(x, TerrainGenerator.WATER_LEVEL + 1, z)).is_not_equal(BlockTable.WATER)

	assert_int(water).is_greater(0)


func test_older_terrain_has_no_water() -> void:
	var generator: TerrainGenerator = TerrainGenerator.new(1, TerrainGenerator.VERSION_JOURNEY)
	var world: WorldData = WorldData.new(16, 16)
	for index: int in world.chunks.size():
		var coords: Vector2i = world.coords_of(index)
		generator.fill_chunk(world.chunks[index], coords.x, coords.y)

	for chunk: ChunkData in world.chunks:
		assert_int(chunk.blocks.count(BlockTable.WATER)).is_equal(0)


func test_shrines_and_platforms_stay_dry() -> void:
	var generator: TerrainGenerator = TerrainGenerator.new(1)

	for gem: Vector3i in generator.shrine_gems:
		assert_bool(generator.is_dry_column(gem.x, gem.z)).is_true()
	assert_bool(generator.is_dry_column(generator.arena_center.x, generator.arena_center.z)).is_true()
	assert_bool(generator.is_dry_column(generator.altar_position.x, generator.altar_position.z)).is_true()
