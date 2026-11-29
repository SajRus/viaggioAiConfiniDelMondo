class_name FlatWorld
extends RefCounted

## A world of stone up to [param ground], with chunk nodes and collision, for
## tests of bodies that walk on it. Rebuild after editing blocks by hand.

var data: WorldData
var manager: ChunkManager
var nodes: Array[ChunkNode] = []

var _mesher: ChunkMesher = ChunkMesher.new(BlockRegistry)


func _init(parent: Node, chunks_per_side: int, ground: int) -> void:
	data = WorldData.new(chunks_per_side, chunks_per_side)
	var side: int = chunks_per_side * ChunkData.SIZE_X
	for z: int in side:
		for x: int in side:
			for y: int in ground:
				data.set_block_world(x, y, z, BlockTable.STONE)
	for index: int in data.chunks.size():
		var node: ChunkNode = ChunkNode.new(StandardMaterial3D.new())
		var coords: Vector2i = data.coords_of(index)
		node.position = Vector3(coords.x * ChunkData.SIZE_X, 0.0, coords.y * ChunkData.SIZE_Z)
		parent.add_child(node)
		nodes.append(node)
	manager = ChunkManager.new(data, _mesher, nodes)
	rebuild()


func rebuild() -> void:
	for index: int in nodes.size():
		nodes[index].rebuild(_mesher, data.chunks[index])


func free_nodes() -> void:
	for node: ChunkNode in nodes:
		node.queue_free()
