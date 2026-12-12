class_name ChunkMesher
extends RefCounted

const FACE_POS_X: int = 0
const FACE_NEG_X: int = 1
const FACE_POS_Y: int = 2
const FACE_NEG_Y: int = 3
const FACE_POS_Z: int = 4
const FACE_NEG_Z: int = 5
const FACES: int = 6

const FACE_NORMALS: PackedVector3Array = [
	Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD,
]

# Four corners per face, clockwise seen from outside: top-left, top-right,
# bottom-right, bottom-left. Godot treats clockwise triangles as front-facing.
const FACE_CORNERS: PackedVector3Array = [
	Vector3(1, 1, 1), Vector3(1, 1, 0), Vector3(1, 0, 0), Vector3(1, 0, 1),
	Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(0, 0, 1), Vector3(0, 0, 0),
	Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(0, 1, 1),
	Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, 0),
	Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 0, 1), Vector3(0, 0, 1),
	Vector3(1, 1, 0), Vector3(0, 1, 0), Vector3(0, 0, 0), Vector3(1, 0, 0),
]

const CORNER_UVS: PackedVector2Array = [
	Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1),
]

const SURFACE_OPAQUE: int = 0
const SURFACE_TRANSPARENT: int = 1
## Water, with true transparency and a material of its own.
const SURFACE_WATER: int = 2

# A visible face is recorded as one int: block index, transparency bit, face.
# A shaped block is one entry with FACE_SHAPED and the variant of its shape.
const ENTRY_FACE_MASK: int = 7
const ENTRY_TRANSPARENT_BIT: int = 8
const ENTRY_WATER_BIT: int = 16
## The bits that pick the surface of a face.
const ENTRY_SURFACE_MASK: int = ENTRY_TRANSPARENT_BIT | ENTRY_WATER_BIT
const ENTRY_INDEX_SHIFT: int = 5
const ENTRY_VARIANT_SHIFT: int = 24
const FACE_SHAPED: int = 6

## Shape variants: the standing torch, the four wall torches, then the fences,
## one for every set of sides with a rail and of covered collision faces. The
## sides are bits of the variant: a fence or a full block there gets a rail and
## hides the collision face. Above, only a fence hides it; below, a full block too.
const VARIANT_TORCH: int = 0
const VARIANT_FENCE: int = 5
const FENCE_EAST: int = 1
const FENCE_WEST: int = 2
const FENCE_SOUTH: int = 4
const FENCE_NORTH: int = 8
const FENCE_RAILS: int = 15
const FENCE_ABOVE: int = 16
const FENCE_BELOW: int = 32
const VARIANTS: int = VARIANT_FENCE + 64

const PIXEL: float = 1.0 / 16.0
const TORCH_HALF_WIDTH: float = PIXEL
const TORCH_HEIGHT: float = 10.0 * PIXEL
## A wall torch starts this high on the wall and leans this far from it at the top.
const WALL_TORCH_BASE: float = 3.0 * PIXEL
const WALL_TORCH_LEAN: float = 4.0 * PIXEL
const POST_HALF_WIDTH: float = 2.0 * PIXEL
const RAIL_HALF_WIDTH: float = PIXEL
const RAIL_HEIGHTS: PackedFloat32Array = [6.0 * PIXEL, 9.0 * PIXEL, 12.0 * PIXEL, 15.0 * PIXEL]
## Players and boars cannot step over a fence: its collision is a full cell this high.
const FENCE_COLLISION_HEIGHT: float = 1.5
const BOX_TRIANGLE_CORNERS: PackedInt32Array = [0, 1, 2, 0, 2, 3]
## Quads whose indices are copied from a list made once: more than a chunk of
## the game has without shaped blocks.
const CACHED_QUADS: int = 65536
# Block index layout from ChunkData.index_of: 16 x, then 16 z, then y.
const INDEX_X_MASK: int = ChunkData.SIZE_X - 1
const INDEX_Z_SHIFT: int = 4
const INDEX_Z_MASK: int = ChunkData.SIZE_Z - 1
const INDEX_Y_SHIFT: int = 8

var _table: BlockTable
## Atlas UV origin of every block face, at [code]id * FACES + face[/code].
var _face_uvs: PackedVector2Array = PackedVector2Array()
var _corner_uvs: PackedVector2Array = PackedVector2Array()
## The quads of every shape variant, four corners each, inside a cell: the
## quads of variant v start at quad [code]_shape_first[v][/code].
var _shape_vertices: PackedVector3Array = PackedVector3Array()
var _shape_normals: PackedVector3Array = PackedVector3Array()
## UVs inside a tile, from 0 to [constant BlockTable.ATLAS_TILE_UV].
var _shape_uvs: PackedVector2Array = PackedVector2Array()
var _shape_first: PackedInt32Array = PackedInt32Array()
var _shape_quads: PackedInt32Array = PackedInt32Array()
## The collision triangles of the fence variants inside their cell, from
## [code]_collision_first[v][/code] for [code]_collision_size[v][/code] corners.
var _fence_collision: PackedVector3Array = PackedVector3Array()
var _collision_first: PackedInt32Array = PackedInt32Array()
var _collision_size: PackedInt32Array = PackedInt32Array()
var _cached_indices: PackedInt32Array = PackedInt32Array()


func _init(table: BlockTable) -> void:
	_table = table
	for id: int in BlockTable.MAX_TYPES:
		for face: int in FACES:
			_face_uvs.append(BlockTable.tile_uv_origin(_tile_for_face(id, face)))
	for corner_uv: Vector2 in CORNER_UVS:
		_corner_uvs.append(corner_uv * BlockTable.ATLAS_TILE_UV)
	_build_shapes()
	_cached_indices.resize(CACHED_QUADS * 6)
	_write_quad_indices(_cached_indices, CACHED_QUADS)


## Returns one [ChunkSurfaceArrays] per surface: opaque first, then transparent.
func build_surfaces(chunk: ChunkData) -> Array[ChunkSurfaceArrays]:
	return surfaces_from_faces(chunk, scan_faces(chunk, 0, top_layer(chunk) + 1))


## Highest layer that holds a block, or -1 for an empty chunk.
func top_layer(chunk: ChunkData) -> int:
	var layer_size: int = ChunkData.SIZE_X * ChunkData.SIZE_Z
	var top_y: int = ChunkData.SIZE_Y - 1
	while top_y >= 0 and chunk.blocks.slice(top_y * layer_size, (top_y + 1) * layer_size).count(BlockTable.AIR) == layer_size:
		top_y -= 1
	return top_y


## Lists the visible faces of layers [param first_y] to [param end_y] excluded.
## A face shows when its neighbor does not occlude and is not the same block:
## two leaves or two panes of glass side by side share no face.
## Scanning consecutive ranges and joining the lists in order gives the same
## result as one scan. Safe on worker threads: it only reads blocks.
func scan_faces(chunk: ChunkData, first_y: int, end_y: int) -> PackedInt32Array:
	var faces: PackedInt32Array = PackedInt32Array()
	var blocks: PackedByteArray = chunk.blocks
	var solid: PackedByteArray = _table.solid
	var transparent: PackedByteArray = _table.transparent
	var occluding: PackedByteArray = _table.occluding
	var shape: PackedByteArray = _table.shape
	var liquid: PackedByteArray = _table.liquid
	var size_x: int = ChunkData.SIZE_X
	var size_y: int = ChunkData.SIZE_Y
	var size_z: int = ChunkData.SIZE_Z
	var step_z: int = size_x
	var step_y: int = size_x * size_z
	var max_x: int = size_x - 1
	var max_z: int = size_z - 1
	var border_x: int = max_x
	var border_z: int = max_z * step_z
	var pos_x: ChunkData = chunk.get_neighbor(ChunkData.SIDE_POS_X)
	var neg_x: ChunkData = chunk.get_neighbor(ChunkData.SIDE_NEG_X)
	var pos_z: ChunkData = chunk.get_neighbor(ChunkData.SIDE_POS_Z)
	var neg_z: ChunkData = chunk.get_neighbor(ChunkData.SIDE_NEG_Z)
	var has_pos_x: bool = pos_x != null
	var has_neg_x: bool = neg_x != null
	var has_pos_z: bool = pos_z != null
	var has_neg_z: bool = neg_z != null
	var pos_x_blocks: PackedByteArray = pos_x.blocks if has_pos_x else PackedByteArray()
	var neg_x_blocks: PackedByteArray = neg_x.blocks if has_neg_x else PackedByteArray()
	var pos_z_blocks: PackedByteArray = pos_z.blocks if has_pos_z else PackedByteArray()
	var neg_z_blocks: PackedByteArray = neg_z.blocks if has_neg_z else PackedByteArray()
	var index: int = first_y * step_y - 1
	var last_layer: int = size_y - 1

	for y: int in range(first_y, end_y):
		for z: int in size_z:
			for x: int in size_x:
				index += 1
				var id: int = blocks[index]
				if solid[id] == 0:
					continue
				# Buried blocks are most of a chunk and emit nothing: reject them first.
				if (
					x > 0 and x < max_x and z > 0 and z < max_z and y > 0 and y < last_layer
					and (
						occluding[blocks[index + 1]] & occluding[blocks[index - 1]]
						& occluding[blocks[index + step_z]] & occluding[blocks[index - step_z]]
						& occluding[blocks[index + step_y]] & occluding[blocks[index - step_y]]
					) != 0
				):
					continue
				var entry: int = (
					(index << ENTRY_INDEX_SHIFT) | (transparent[id] * ENTRY_TRANSPARENT_BIT) | (liquid[id] * ENTRY_WATER_BIT)
				)
				var east: int = BlockTable.AIR
				if x < max_x:
					east = blocks[index + 1]
				elif has_pos_x:
					east = pos_x_blocks[index - border_x]
				var west: int = BlockTable.AIR
				if x > 0:
					west = blocks[index - 1]
				elif has_neg_x:
					west = neg_x_blocks[index + border_x]
				var south: int = BlockTable.AIR
				if z < max_z:
					south = blocks[index + step_z]
				elif has_pos_z:
					south = pos_z_blocks[index - border_z]
				var north: int = BlockTable.AIR
				if z > 0:
					north = blocks[index - step_z]
				elif has_neg_z:
					north = neg_z_blocks[index + border_z]
				var block_shape: int = shape[id]
				if block_shape != BlockTable.SHAPE_CUBE:
					var variant: int = block_shape - BlockTable.SHAPE_TORCH
					if block_shape == BlockTable.SHAPE_FENCE:
						var above: int = blocks[index + step_y] if y < last_layer else BlockTable.AIR
						var below: int = blocks[index - step_y] if y > 0 else BlockTable.AIR
						variant = VARIANT_FENCE + (
							(FENCE_EAST if _joins_fence(east) else 0) | (FENCE_WEST if _joins_fence(west) else 0)
							| (FENCE_SOUTH if _joins_fence(south) else 0) | (FENCE_NORTH if _joins_fence(north) else 0)
							| (FENCE_ABOVE if shape[above] == BlockTable.SHAPE_FENCE else 0)
							| (FENCE_BELOW if _joins_fence(below) else 0)
						)
					faces.append(entry | FACE_SHAPED | (variant << ENTRY_VARIANT_SHIFT))
					continue
				if occluding[east] == 0 and east != id:
					faces.append(entry | FACE_POS_X)
				if occluding[west] == 0 and west != id:
					faces.append(entry | FACE_NEG_X)
				if y == size_y - 1 or (occluding[blocks[index + step_y]] == 0 and blocks[index + step_y] != id):
					faces.append(entry | FACE_POS_Y)
				if y == 0 or (occluding[blocks[index - step_y]] == 0 and blocks[index - step_y] != id):
					faces.append(entry | FACE_NEG_Y)
				if occluding[south] == 0 and south != id:
					faces.append(entry | FACE_POS_Z)
				if occluding[north] == 0 and north != id:
					faces.append(entry | FACE_NEG_Z)

	return faces


## Turns a face list from [method scan_faces] into the opaque, transparent and
## water surfaces. The quads of shaped blocks come from [param shaped_parts], built by
## [method build_shaped] on parts of the same list, or are built here without them.
func surfaces_from_faces(
	chunk: ChunkData, faces: PackedInt32Array, shaped_parts: Array[ChunkSurfaceArrays] = []
) -> Array[ChunkSurfaceArrays]:
	var parts: Array[ChunkSurfaceArrays] = shaped_parts
	if parts.is_empty():
		parts = [build_shaped(chunk, faces)]
	var surfaces: Array[ChunkSurfaceArrays] = [
		_surface_from_faces(faces, chunk.blocks, 0, []),
		_surface_from_faces(faces, chunk.blocks, ENTRY_TRANSPARENT_BIT, parts),
		_surface_from_faces(faces, chunk.blocks, ENTRY_SURFACE_MASK, []),
	]
	return surfaces


func build_mesh(chunk: ChunkData) -> ArrayMesh:
	return mesh_from_surfaces(build_surfaces(chunk))


## The mesh of the non-empty [param surfaces], each with the material of the
## same index in [param materials] when it is given.
static func mesh_from_surfaces(surfaces: Array[ChunkSurfaceArrays], materials: Array[Material] = []) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	for index: int in surfaces.size():
		var surface: ChunkSurfaceArrays = surfaces[index]
		if surface.face_count + surface.shaped_quads > 0:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface.to_mesh_arrays())
			if index < materials.size():
				mesh.surface_set_material(mesh.get_surface_count() - 1, materials[index])
	return mesh


## Writes the faces of one surface into arrays sized once, instead of growing
## them, then appends the quads of the shaped blocks. [param kind] is the
## surface bits of the faces taken. Only the cube faces of solid blocks count
## for the collision: torches and water have none, fences get a taller box.
func _surface_from_faces(
	faces: PackedInt32Array, blocks: PackedByteArray, kind: int, shaped_parts: Array[ChunkSurfaceArrays]
) -> ChunkSurfaceArrays:
	var selected: PackedInt32Array = PackedInt32Array()
	for entry: int in faces:
		if entry & ENTRY_SURFACE_MASK == kind and entry & ENTRY_FACE_MASK != FACE_SHAPED:
			selected.append(entry)
	var count: int = selected.size()
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	vertices.resize(count * 4)
	normals.resize(count * 4)
	uvs.resize(count * 4)
	for face_number: int in count:
		var entry: int = selected[face_number]
		var face: int = entry & ENTRY_FACE_MASK
		var index: int = entry >> ENTRY_INDEX_SHIFT
		var origin: Vector3 = Vector3(
			index & INDEX_X_MASK, index >> INDEX_Y_SHIFT, (index >> INDEX_Z_SHIFT) & INDEX_Z_MASK
		)
		var normal: Vector3 = FACE_NORMALS[face]
		var uv_origin: Vector2 = _face_uvs[blocks[index] * FACES + face]
		var corner: int = face * 4
		var vertex: int = face_number * 4
		for offset: int in 4:
			vertices[vertex + offset] = origin + FACE_CORNERS[corner + offset]
			normals[vertex + offset] = normal
			uvs[vertex + offset] = uv_origin + _corner_uvs[offset]
	var surface: ChunkSurfaceArrays = ChunkSurfaceArrays.new()
	for part: ChunkSurfaceArrays in shaped_parts:
		vertices.append_array(part.vertices)
		normals.append_array(part.normals)
		uvs.append_array(part.uvs)
		surface.shaped_quads += part.shaped_quads
		surface.extra_collision.append_array(part.extra_collision)
	surface.vertices = vertices
	surface.normals = normals
	surface.uvs = uvs
	surface.indices = _quad_indices(count + surface.shaped_quads)
	surface.face_count = count
	surface.collision_index_count = 0 if kind & ENTRY_WATER_BIT else count * 6
	return surface


## The quads of the shaped blocks in [param faces], with the collision boxes of
## the fences: of all of them, or of one in every [param parts] from the
## [param part]-th, so that parts of similar size build on worker threads.
func build_shaped(chunk: ChunkData, faces: PackedInt32Array, part: int = 0, parts: int = 1) -> ChunkSurfaceArrays:
	var shaped: PackedInt32Array = PackedInt32Array()
	var quads: int = 0
	var collision_corners: int = 0
	var ordinal: int = -1
	for entry: int in faces:
		if entry & ENTRY_FACE_MASK != FACE_SHAPED:
			continue
		ordinal += 1
		if ordinal % parts != part:
			continue
		shaped.append(entry)
		var variant: int = entry >> ENTRY_VARIANT_SHIFT
		quads += _shape_quads[variant]
		collision_corners += _collision_size[variant]
	var built: ChunkSurfaceArrays = ChunkSurfaceArrays.new()
	built.shaped_quads = quads
	if quads == 0:
		return built
	var blocks: PackedByteArray = chunk.blocks
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var collision: PackedVector3Array = PackedVector3Array()
	vertices.resize(quads * 4)
	normals.resize(quads * 4)
	uvs.resize(quads * 4)
	collision.resize(collision_corners)
	var vertex: int = 0
	var fence_vertex: int = 0
	for entry: int in shaped:
		var index: int = (entry & ((1 << ENTRY_VARIANT_SHIFT) - 1)) >> ENTRY_INDEX_SHIFT
		var variant: int = entry >> ENTRY_VARIANT_SHIFT
		var origin: Vector3 = Vector3(
			index & INDEX_X_MASK, index >> INDEX_Y_SHIFT, (index >> INDEX_Z_SHIFT) & INDEX_Z_MASK
		)
		var uv_origin: Vector2 = _face_uvs[blocks[index] * FACES + FACE_POS_X]
		var first: int = _shape_first[variant] * 4
		var corners: int = _shape_quads[variant] * 4
		for offset: int in corners:
			vertices[vertex + offset] = origin + _shape_vertices[first + offset]
			normals[vertex + offset] = _shape_normals[first + offset]
			uvs[vertex + offset] = uv_origin + _shape_uvs[first + offset]
		vertex += corners
		var collision_first: int = _collision_first[variant]
		for corner: int in _collision_size[variant]:
			collision[fence_vertex + corner] = origin + _fence_collision[collision_first + corner]
		fence_vertex += _collision_size[variant]
	built.vertices = vertices
	built.normals = normals
	built.uvs = uvs
	built.extra_collision = collision
	return built


## Two triangles per quad, copied from a list made once when it is short enough.
func _quad_indices(quads: int) -> PackedInt32Array:
	if quads <= CACHED_QUADS:
		return _cached_indices.slice(0, quads * 6)
	var indices: PackedInt32Array = PackedInt32Array()
	indices.resize(quads * 6)
	_write_quad_indices(indices, quads)
	return indices


static func _write_quad_indices(indices: PackedInt32Array, quads: int) -> void:
	for quad_number: int in quads:
		var vertex: int = quad_number * 4
		var first_index: int = quad_number * 6
		indices[first_index] = vertex
		indices[first_index + 1] = vertex + 1
		indices[first_index + 2] = vertex + 2
		indices[first_index + 3] = vertex
		indices[first_index + 4] = vertex + 2
		indices[first_index + 5] = vertex + 3


## A fence puts a rail towards another fence or a full block.
func _joins_fence(id: int) -> bool:
	return _table.occluding[id] != 0 or _table.shape[id] == BlockTable.SHAPE_FENCE


func _build_shapes() -> void:
	_shape_first.resize(VARIANTS)
	_shape_quads.resize(VARIANTS)
	_collision_first.resize(VARIANTS)
	_collision_size.resize(VARIANTS)
	var middle: float = 0.5
	var torch_low: Vector3 = Vector3(middle - TORCH_HALF_WIDTH, 0.0, middle - TORCH_HALF_WIDTH)
	var torch_size: Vector3 = Vector3(TORCH_HALF_WIDTH * 2.0, TORCH_HEIGHT, TORCH_HALF_WIDTH * 2.0)
	_start_variant(VARIANT_TORCH)
	_add_box(torch_low, torch_low + torch_size, Vector3.ZERO, 1 << FACE_NEG_Y)
	_end_variant(VARIANT_TORCH)
	# North, east, south, west: the wall is on that side, the torch leans away from it.
	var walls: PackedVector3Array = [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]
	for wall: int in walls.size():
		var toward: Vector3 = walls[wall]
		var base: Vector3 = Vector3(middle, WALL_TORCH_BASE, middle) + toward * (middle - TORCH_HALF_WIDTH)
		var low: Vector3 = base - Vector3(TORCH_HALF_WIDTH, 0.0, TORCH_HALF_WIDTH)
		_start_variant(VARIANT_TORCH + 1 + wall)
		_add_box(low, low + torch_size, -toward * WALL_TORCH_LEAN, 0)
		_end_variant(VARIANT_TORCH + 1 + wall)
	var post_low: Vector3 = Vector3(middle - POST_HALF_WIDTH, 0.0, middle - POST_HALF_WIDTH)
	var post_high: Vector3 = Vector3(middle + POST_HALF_WIDTH, 1.0, middle + POST_HALF_WIDTH)
	for sides: int in VARIANTS - VARIANT_FENCE:
		_start_variant(VARIANT_FENCE + sides)
		_add_fence_collision(VARIANT_FENCE + sides, sides)
		var hidden_ends: int = (1 << FACE_POS_Y if sides & FENCE_ABOVE else 0) | (1 << FACE_NEG_Y if sides & FENCE_BELOW else 0)
		_add_box(post_low, post_high, Vector3.ZERO, hidden_ends)
		for rail: int in RAIL_HEIGHTS.size() >> 1:
			var bottom: float = RAIL_HEIGHTS[rail * 2]
			var top: float = RAIL_HEIGHTS[rail * 2 + 1]
			var low: float = middle - RAIL_HALF_WIDTH
			var high: float = middle + RAIL_HALF_WIDTH
			if sides & FENCE_EAST:
				_add_box(Vector3(post_high.x, bottom, low), Vector3(1.0, top, high), Vector3.ZERO, (1 << FACE_NEG_X) | (1 << FACE_POS_X))
			if sides & FENCE_WEST:
				_add_box(Vector3(0.0, bottom, low), Vector3(post_low.x, top, high), Vector3.ZERO, (1 << FACE_POS_X) | (1 << FACE_NEG_X))
			if sides & FENCE_SOUTH:
				_add_box(Vector3(low, bottom, post_high.z), Vector3(high, top, 1.0), Vector3.ZERO, (1 << FACE_NEG_Z) | (1 << FACE_POS_Z))
			if sides & FENCE_NORTH:
				_add_box(Vector3(low, bottom, 0.0), Vector3(high, top, post_low.z), Vector3.ZERO, (1 << FACE_POS_Z) | (1 << FACE_NEG_Z))
		_end_variant(VARIANT_FENCE + sides)


## The collision box of a fence with the [param sides] bits of its variant,
## without the faces that a neighbor covers.
func _add_fence_collision(variant: int, sides: int) -> void:
	var covered: int = 0
	if sides & FENCE_EAST:
		covered |= 1 << FACE_POS_X
	if sides & FENCE_WEST:
		covered |= 1 << FACE_NEG_X
	if sides & FENCE_SOUTH:
		covered |= 1 << FACE_POS_Z
	if sides & FENCE_NORTH:
		covered |= 1 << FACE_NEG_Z
	if sides & FENCE_ABOVE:
		covered |= 1 << FACE_POS_Y
	if sides & FENCE_BELOW:
		covered |= 1 << FACE_NEG_Y
	_collision_first[variant] = _fence_collision.size()
	for face: int in FACES:
		if covered & (1 << face):
			continue
		for corner: int in BOX_TRIANGLE_CORNERS:
			var unit: Vector3 = FACE_CORNERS[face * 4 + corner]
			_fence_collision.append(Vector3(unit.x, unit.y * FENCE_COLLISION_HEIGHT, unit.z))
	_collision_size[variant] = _fence_collision.size() - _collision_first[variant]


func _start_variant(variant: int) -> void:
	_shape_first[variant] = _shape_vertices.size() >> 2


func _end_variant(variant: int) -> void:
	_shape_quads[variant] = (_shape_vertices.size() >> 2) - _shape_first[variant]


## Adds the faces of the box from [param low] to [param high], except those in
## [param skipped_faces]. The top of the box moves by [param lean]. A face
## shows the part of the tile it covers, as if the tile were wrapped on the cell.
func _add_box(low: Vector3, high: Vector3, lean: Vector3, skipped_faces: int) -> void:
	var size: Vector3 = high - low
	for face: int in FACES:
		if skipped_faces & (1 << face):
			continue
		for corner: int in 4:
			var cell: Vector3 = low + FACE_CORNERS[face * 4 + corner] * size
			_shape_vertices.append(cell + lean * ((cell.y - low.y) / size.y))
			_shape_normals.append(FACE_NORMALS[face])
			_shape_uvs.append(_wrapped_uv(face, cell) * BlockTable.ATLAS_TILE_UV)


## Where a point of the cell falls on the tile of [param face], matching the
## corners of the cube faces.
static func _wrapped_uv(face: int, cell: Vector3) -> Vector2:
	match face:
		FACE_POS_X:
			return Vector2(1.0 - cell.z, 1.0 - cell.y)
		FACE_NEG_X:
			return Vector2(cell.z, 1.0 - cell.y)
		FACE_POS_Y:
			return Vector2(cell.x, cell.z)
		FACE_NEG_Y:
			return Vector2(cell.x, 1.0 - cell.z)
		FACE_POS_Z:
			return Vector2(cell.x, 1.0 - cell.y)
	return Vector2(1.0 - cell.x, 1.0 - cell.y)


func _tile_for_face(id: int, face: int) -> int:
	if face == FACE_POS_Y:
		return _table.tile_top[id]
	if face == FACE_NEG_Y:
		return _table.tile_bottom[id]
	return _table.tile_side[id]
