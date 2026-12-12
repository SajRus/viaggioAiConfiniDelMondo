class_name BlockEditor
extends RefCounted


## The four wall torches, with the side of their cell where the wall stands.
const WALL_TORCHES: PackedInt32Array = [
	BlockTable.TORCH_NORTH, BlockTable.TORCH_EAST, BlockTable.TORCH_SOUTH, BlockTable.TORCH_WEST,
]
const WALL_SIDES: Array[Vector3i] = [Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(-1, 0, 0)]


## Breaks the hit block and the torches it held. Returns the torches broken
## with it, or -1 when nothing was broken.
static func break_block(manager: ChunkManager, hit: VoxelHit) -> int:
	if hit == null or not manager.set_block(hit.block.x, hit.block.y, hit.block.z, BlockTable.AIR):
		return -1
	return detach_torches(manager, hit.block)


## Removes the torches that stood on [param cell] or leaned on it, now that it
## is gone, and returns how many.
static func detach_torches(manager: ChunkManager, cell: Vector3i) -> int:
	var removed: int = 0
	var above: Vector3i = cell + Vector3i.UP
	if manager.get_block(above.x, above.y, above.z) == BlockTable.TORCH:
		manager.set_block(above.x, above.y, above.z, BlockTable.AIR)
		removed += 1
	for wall: int in WALL_TORCHES.size():
		# The torch is on the other side of its wall: the wall is this cell.
		var torch: Vector3i = cell - WALL_SIDES[wall]
		if manager.get_block(torch.x, torch.y, torch.z) == WALL_TORCHES[wall]:
			manager.set_block(torch.x, torch.y, torch.z, BlockTable.AIR)
			removed += 1
	return removed


## The block a torch becomes on the hit face: standing on a top face, leaning
## on a side face, [constant BlockTable.AIR] under a block or on another shape.
static func torch_for(manager: ChunkManager, hit: VoxelHit) -> int:
	var support: int = manager.get_block(hit.block.x, hit.block.y, hit.block.z)
	if hit.normal == Vector3i.UP:
		return BlockTable.TORCH if BlockRegistry.collides[support] == 1 else BlockTable.AIR
	if BlockRegistry.shape[support] != BlockTable.SHAPE_CUBE:
		return BlockTable.AIR
	for wall: int in WALL_TORCHES.size():
		if hit.normal == -WALL_SIDES[wall]:
			return WALL_TORCHES[wall]
	return BlockTable.AIR


## Places on the hit face, in air or in water, which the block replaces. A
## torch stands or leans as [method torch_for] says, never in water. Refuses a
## block that would overlap the player; a torch does not collide, a fence
## collides up to one and a half blocks.
static func place_block(manager: ChunkManager, hit: VoxelHit, id: int, player_feet: Vector3) -> bool:
	if hit == null or hit.normal == Vector3i.ZERO:
		return false
	var target: Vector3i = hit.block + hit.normal
	var replaced: int = manager.get_block(target.x, target.y, target.z)
	if replaced != BlockTable.AIR and (BlockRegistry.liquid[replaced] == 0 or id == BlockTable.TORCH):
		return false
	var placed: int = id
	if id == BlockTable.TORCH:
		placed = torch_for(manager, hit)
		if placed == BlockTable.AIR:
			return false
	var height: float = ChunkMesher.FENCE_COLLISION_HEIGHT if placed == BlockTable.FENCE else 1.0
	var box: AABB = AABB(Vector3(target), Vector3(1.0, height, 1.0))
	if BlockRegistry.collides[placed] == 1 and Player.box_at(player_feet, 0.0).intersects(box):
		return false
	if not manager.set_block(target.x, target.y, target.z, placed):
		return false
	# Not left to the end of the frame: physics runs first and could carry the
	# player into a cell whose collision does not exist yet.
	manager.flush()
	return true
