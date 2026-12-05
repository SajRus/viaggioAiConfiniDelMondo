class_name TorchLights
extends Node3D

## Lights the torches nearest to the player (RF-34): a pool of omni lights
## without shadows, moved onto the nearest flames when the player changes block
## or a torch is placed or broken.

const MAX_LIT: int = 16
const RANGE: float = 8.0
const ENERGY: float = 1.6
const COLOR: Color = Color(1.0, 0.72, 0.4)
## The flame is the top of the stick, a little inside it.
const FLAME_HEIGHT: float = 0.6
const WALL_FLAME_HEIGHT: float = 0.75
const WALL_FLAME_OFFSET: float = 0.2
const TORCH_IDS: PackedInt32Array = [
	BlockTable.TORCH, BlockTable.TORCH_NORTH, BlockTable.TORCH_EAST, BlockTable.TORCH_SOUTH, BlockTable.TORCH_WEST,
]
const NO_CELL: Vector3i = Vector3i(-1, -1, -1)

## The flames of every torch of the world, and the cells of their torches.
var flames: PackedVector3Array = PackedVector3Array()
var cells: Array[Vector3i] = []

var _lights: Array[OmniLight3D] = []
var _last_cell: Vector3i = NO_CELL


func _ready() -> void:
	for _light: int in MAX_LIT:
		var light: OmniLight3D = OmniLight3D.new()
		light.omni_range = RANGE
		light.light_energy = ENERGY
		light.light_color = COLOR
		light.shadow_enabled = false
		light.visible = false
		add_child(light)
		_lights.append(light)


## Where the flame of torch [param id] in [param cell] burns.
static func flame_of(cell: Vector3i, id: int) -> Vector3:
	var middle: Vector3 = Vector3(cell) + Vector3(0.5, 0.0, 0.5)
	match id:
		BlockTable.TORCH_NORTH:
			return middle + Vector3(0.0, WALL_FLAME_HEIGHT, -WALL_FLAME_OFFSET)
		BlockTable.TORCH_EAST:
			return middle + Vector3(WALL_FLAME_OFFSET, WALL_FLAME_HEIGHT, 0.0)
		BlockTable.TORCH_SOUTH:
			return middle + Vector3(0.0, WALL_FLAME_HEIGHT, WALL_FLAME_OFFSET)
		BlockTable.TORCH_WEST:
			return middle + Vector3(-WALL_FLAME_OFFSET, WALL_FLAME_HEIGHT, 0.0)
	return middle + Vector3(0.0, FLAME_HEIGHT, 0.0)


## Lists every torch of [param data], with the search of the byte arrays.
func find_torches(data: WorldData) -> void:
	flames = PackedVector3Array()
	cells = []
	for chunk_index: int in data.chunks.size():
		var blocks: PackedByteArray = data.chunks[chunk_index].blocks
		var coords: Vector2i = data.coords_of(chunk_index)
		var origin: Vector3i = Vector3i(coords.x * ChunkData.SIZE_X, 0, coords.y * ChunkData.SIZE_Z)
		for id: int in TORCH_IDS:
			var index: int = blocks.find(id)
			while index >= 0:
				var local: Vector3i = Vector3i(
					index & (ChunkData.SIZE_X - 1), index >> 8, (index >> 4) & (ChunkData.SIZE_Z - 1)
				)
				flames.append(flame_of(origin + local, id))
				cells.append(origin + local)
				index = blocks.find(id, index + 1)
	_last_cell = NO_CELL


## Follows an edit of the world: connected to [signal ChunkManager.block_changed].
func on_block_changed(cell: Vector3i, old_id: int, new_id: int) -> void:
	if TORCH_IDS.has(old_id):
		var index: int = cells.find(cell)
		if index >= 0:
			cells.remove_at(index)
			flames.remove_at(index)
	if TORCH_IDS.has(new_id):
		cells.append(cell)
		flames.append(flame_of(cell, new_id))
	if TORCH_IDS.has(old_id) or TORCH_IDS.has(new_id):
		_last_cell = NO_CELL


## Moves the lights onto the flames nearest to [param eye] when it has
## changed block since the last call.
func update(eye: Vector3) -> void:
	var cell: Vector3i = Vector3i(eye.floor())
	if cell == _last_cell:
		return
	_last_cell = cell
	var nearest: PackedInt32Array = nearest_flames(flames, eye, MAX_LIT)
	for light: int in MAX_LIT:
		_lights[light].visible = light < nearest.size()
		if light < nearest.size():
			_lights[light].position = flames[nearest[light]]


## Indices of the [param count] points nearest to [param eye], nearest first.
static func nearest_flames(points: PackedVector3Array, eye: Vector3, count: int) -> PackedInt32Array:
	var chosen: PackedInt32Array = PackedInt32Array()
	var distances: PackedFloat32Array = PackedFloat32Array()
	if count <= 0:
		return chosen
	for point: int in points.size():
		var distance: float = points[point].distance_squared_to(eye)
		if chosen.size() == count and distance >= distances[count - 1]:
			continue
		var slot: int = distances.bsearch(distance, false)
		chosen.insert(slot, point)
		distances.insert(slot, distance)
		if chosen.size() > count:
			chosen.resize(count)
			distances.resize(count)
	return chosen


func lit_count() -> int:
	var lit: int = 0
	for light: OmniLight3D in _lights:
		if light.visible:
			lit += 1
	return lit
