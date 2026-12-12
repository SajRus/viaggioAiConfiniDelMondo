extends GdUnitTestSuite

const CELL: Vector3i = Vector3i(5, 10, 7)
const POST_QUADS: int = 6
## Two rails per side, each without its ends, hidden in the post and the neighbor.
const SIDE_QUADS: int = 8
const BOX_CORNERS: int = 36
const FACE_CORNERS: int = 6

var _mesher: ChunkMesher = ChunkMesher.new(BlockRegistry)


func _transparent(chunk: ChunkData) -> ChunkSurfaceArrays:
	return _mesher.build_surfaces(chunk)[ChunkMesher.SURFACE_TRANSPARENT]


func _opaque(chunk: ChunkData) -> ChunkSurfaceArrays:
	return _mesher.build_surfaces(chunk)[ChunkMesher.SURFACE_OPAQUE]


func _put(chunk: ChunkData, cell: Vector3i, id: int) -> ChunkData:
	chunk.set_block(cell.x, cell.y, cell.z, id)
	return chunk


## The shaped quads of a surface, as their vertices after the cube faces.
func _shaped_vertices(surface: ChunkSurfaceArrays) -> PackedVector3Array:
	return surface.vertices.slice(surface.face_count * 4)


func test_a_standing_torch_is_a_stick_without_collision() -> void:
	var chunk: ChunkData = _put(ChunkData.new(), CELL, BlockTable.TORCH)

	var surface: ChunkSurfaceArrays = _transparent(chunk)

	assert_int(surface.face_count).is_equal(0)
	assert_int(surface.shaped_quads).is_equal(5)
	assert_int(surface.indices.size()).is_equal(5 * 6)
	assert_int(ChunkCollision.build_faces(_mesher.build_surfaces(chunk)).size()).is_equal(0)
	for vertex: Vector3 in _shaped_vertices(surface):
		assert_float(vertex.x).is_between(CELL.x + 7.0 / 16.0, CELL.x + 9.0 / 16.0)
		assert_float(vertex.y).is_between(CELL.y, CELL.y + 10.0 / 16.0)


func test_a_torch_hides_no_face_of_its_neighbors() -> void:
	var chunk: ChunkData = _put(ChunkData.new(), CELL, BlockTable.STONE)
	_put(chunk, CELL + Vector3i.UP, BlockTable.TORCH)
	_put(chunk, CELL + Vector3i.RIGHT, BlockTable.TORCH_WEST)

	assert_int(_opaque(chunk).face_count).is_equal(6)


func test_a_wall_torch_leans_away_from_its_wall() -> void:
	var chunk: ChunkData = _put(ChunkData.new(), CELL, BlockTable.TORCH_NORTH)

	var vertices: PackedVector3Array = _shaped_vertices(_transparent(chunk))

	var lowest: float = INF
	for vertex: Vector3 in vertices:
		lowest = minf(lowest, vertex.y)
		if is_equal_approx(vertex.y - CELL.y, 3.0 / 16.0):
			assert_float(vertex.z).is_between(CELL.z, CELL.z + 2.0 / 16.0)
		else:
			assert_float(vertex.z).is_between(CELL.z + 4.0 / 16.0, CELL.z + 6.0 / 16.0)
	assert_float(lowest).is_equal_approx(CELL.y + 3.0 / 16.0, 0.0001)
	assert_int(vertices.size()).is_equal(6 * 4)


func test_a_lone_fence_is_a_post_with_a_box_one_and_a_half_high() -> void:
	var chunk: ChunkData = _put(ChunkData.new(), CELL, BlockTable.FENCE)

	var surface: ChunkSurfaceArrays = _transparent(chunk)
	var collision: PackedVector3Array = ChunkCollision.build_faces(_mesher.build_surfaces(chunk))

	assert_int(surface.shaped_quads).is_equal(POST_QUADS)
	assert_int(collision.size()).is_equal(BOX_CORNERS)
	var low: Vector3 = Vector3.INF
	var high: Vector3 = -Vector3.INF
	for corner: Vector3 in collision:
		low = low.min(corner)
		high = high.max(corner)
	assert_vector(low).is_equal(Vector3(CELL))
	assert_vector(high).is_equal(Vector3(CELL) + Vector3(1.0, 1.5, 1.0))


func test_fences_join_each_other_and_full_blocks() -> void:
	var chunk: ChunkData = _put(ChunkData.new(), CELL, BlockTable.FENCE)
	_put(chunk, CELL + Vector3i.RIGHT, BlockTable.FENCE)
	_put(chunk, CELL + Vector3i(0, 0, 1), BlockTable.STONE)
	_put(chunk, CELL + Vector3i(0, 0, -1), BlockTable.GLASS)
	_put(chunk, CELL + Vector3i.LEFT, BlockTable.TORCH)

	var surface: ChunkSurfaceArrays = _transparent(chunk)

	# The first fence joins east and south, the second west; glass and torches get no rail.
	assert_int(surface.shaped_quads).is_equal(POST_QUADS * 2 + SIDE_QUADS * 3 + 5)


func test_fences_join_across_the_chunk_border() -> void:
	var world: WorldData = WorldData.new(2, 1)
	world.set_block_world(ChunkData.SIZE_X - 1, CELL.y, CELL.z, BlockTable.FENCE)
	world.set_block_world(ChunkData.SIZE_X, CELL.y, CELL.z, BlockTable.FENCE)

	for chunk: ChunkData in world.chunks:
		assert_int(_transparent(chunk).shaped_quads).is_equal(POST_QUADS + SIDE_QUADS)


func test_only_cube_faces_and_fence_boxes_collide() -> void:
	var chunk: ChunkData = _put(ChunkData.new(), CELL, BlockTable.GLASS)
	_put(chunk, CELL + Vector3i(3, 0, 0), BlockTable.FENCE)
	_put(chunk, CELL + Vector3i(3, 0, 1), BlockTable.FENCE)
	_put(chunk, CELL + Vector3i(6, 0, 0), BlockTable.TORCH)

	var surfaces: Array[ChunkSurfaceArrays] = _mesher.build_surfaces(chunk)

	var transparent: ChunkSurfaceArrays = surfaces[ChunkMesher.SURFACE_TRANSPARENT]
	assert_int(transparent.face_count).is_equal(6)
	assert_int(transparent.collision_index_count).is_equal(6 * 6)
	# The two fences touch: each box loses the face against the other.
	assert_int(ChunkCollision.build_faces(surfaces).size()).is_equal(6 * 6 + (BOX_CORNERS - FACE_CORNERS) * 2)


func test_fence_boxes_lose_the_faces_their_neighbors_cover() -> void:
	var chunk: ChunkData = _put(ChunkData.new(), CELL, BlockTable.STONE)
	_put(chunk, CELL + Vector3i.UP, BlockTable.FENCE)
	_put(chunk, CELL + Vector3i.UP * 2, BlockTable.FENCE)
	_put(chunk, CELL + Vector3i.UP * 2 + Vector3i.RIGHT, BlockTable.GLASS)

	var collision: PackedVector3Array = ChunkCollision.build_faces(_mesher.build_surfaces(chunk))

	# Stone and glass: six faces each, since a fence hides no face of theirs.
	# Lower fence: no top and no bottom. Upper fence: no bottom; glass covers
	# no side of it.
	assert_int(collision.size()).is_equal(FACE_CORNERS * (6 + 4 + 5 + 6))
	# The posts lose the ends hidden by the stone and by each other.
	assert_int(_transparent(chunk).shaped_quads).is_equal(POST_QUADS - 2 + POST_QUADS - 1)


func test_shaped_uvs_stay_inside_their_tile() -> void:
	var chunk: ChunkData = _put(ChunkData.new(), CELL, BlockTable.FENCE)
	_put(chunk, CELL + Vector3i.RIGHT, BlockTable.TORCH_EAST)
	_put(chunk, CELL + Vector3i(0, 0, 1), BlockTable.FENCE)
	var surface: ChunkSurfaceArrays = _transparent(chunk)
	var planks: Vector2 = BlockTable.tile_uv_origin(BlockTable.TILE_PLANKS)
	var torch: Vector2 = BlockTable.tile_uv_origin(BlockTable.TILE_TORCH)

	var corner: int = 0
	for uv: Vector2 in surface.uvs:
		var vertex: Vector3 = surface.vertices[corner]
		var origin: Vector2 = torch if vertex.x >= CELL.x + 1 else planks
		assert_bool(Rect2(origin, Vector2.ONE * BlockTable.ATLAS_TILE_UV).grow(0.00001).has_point(uv)).is_true()
		corner += 1
