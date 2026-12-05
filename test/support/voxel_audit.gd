class_name VoxelAudit
extends RefCounted


## Counts the cube faces a correct mesh must have, working on world
## coordinates only, so that chunk borders get no special treatment. Shaped
## blocks have quads of their own, not faces.
static func expected_face_count(world: WorldData, table: BlockTable) -> int:
	var faces: int = 0
	var size_x: int = world.chunks_x * ChunkData.SIZE_X
	var size_z: int = world.chunks_z * ChunkData.SIZE_Z
	for y: int in ChunkData.SIZE_Y:
		for z: int in size_z:
			for x: int in size_x:
				var id: int = world.get_block_world(x, y, z)
				if table.solid[id] == 0 or table.shape[id] != BlockTable.SHAPE_CUBE:
					continue
				for offset: Vector3i in [
					Vector3i.RIGHT, Vector3i.LEFT, Vector3i.UP, Vector3i.DOWN, Vector3i.BACK, Vector3i.FORWARD,
				]:
					var neighbor: int = world.get_block_world(x + offset.x, y + offset.y, z + offset.z)
					if table.occluding[neighbor] == 0 and neighbor != id:
						faces += 1
	return faces


static func node_matches_chunk(node: ChunkNode, chunk: ChunkData, mesher: ChunkMesher) -> bool:
	return node.collision_faces() == ChunkCollision.build_faces(mesher.build_surfaces(chunk))


## Independent of the physics engine: checks the box against the block grid.
## Torches do not count, and a fence counts as its own cell only.
static func box_overlaps_solid(world: WorldData, table: BlockTable, box: AABB) -> bool:
	var low: Vector3i = Vector3i(box.position.floor())
	var high: Vector3i = Vector3i(box.end.floor())
	for y: int in range(low.y, high.y + 1):
		for z: int in range(low.z, high.z + 1):
			for x: int in range(low.x, high.x + 1):
				if table.collides[world.get_block_world(x, y, z)] != 0:
					return true
	return false
