class_name BlockTable
extends Node

## Registered as the BlockRegistry autoload.

const AIR: int = 0
const GRASS: int = 1
const DIRT: int = 2
const STONE: int = 3
const SAND: int = 4
const LOG: int = 5
const LEAVES: int = 6
const PLANKS: int = 7
const GLASS: int = 8
const STONE_BRICKS: int = 9
const ARENA_STONE: int = 10
const ALTAR: int = 11
## The six gem blocks of the shrines, from the ruby to the amethyst.
const GEM_RUBY: int = 12
const GEM_EMERALD: int = 13
const GEM_OBSIDIAN: int = 14
const GEM_GOLD: int = 15
const GEM_DIAMOND: int = 16
const GEM_AMETHYST: int = 17
## Blocks with a shape of their own instead of a cube. A wall torch leans on the
## block to its north, east, south or west.
const TORCH: int = 18
const TORCH_NORTH: int = 19
const TORCH_EAST: int = 20
const TORCH_SOUTH: int = 21
const TORCH_WEST: int = 22
const FENCE: int = 23
## The block the Border Gem becomes once the journey is won (RF-37).
const BORDER_GEM_BLOCK: int = 24
## Still water (RF-38): it does not flow.
const WATER: int = 25
const LAST_BLOCK: int = WATER

## Values of [member shape]: a cube, or one of the shapes the mesher draws.
const SHAPE_CUBE: int = 0
const SHAPE_TORCH: int = 1
const SHAPE_TORCH_NORTH: int = 2
const SHAPE_TORCH_EAST: int = 3
const SHAPE_TORCH_SOUTH: int = 4
const SHAPE_TORCH_WEST: int = 5
const SHAPE_FENCE: int = 6

const ATLAS_COLUMN_BITS: int = 3
const ATLAS_COLUMNS: int = 1 << ATLAS_COLUMN_BITS
const ATLAS_TILE_PIXELS: int = 16
const ATLAS_TILE_UV: float = 1.0 / ATLAS_COLUMNS

const TILE_GRASS_TOP: int = 0
const TILE_GRASS_SIDE: int = 1
const TILE_DIRT: int = 2
const TILE_STONE: int = 3
const TILE_SAND: int = 4
const TILE_LOG_TOP: int = 5
const TILE_LOG_SIDE: int = 6
const TILE_LEAVES: int = 7
const TILE_PLANKS: int = 8
const TILE_GLASS: int = 9
const TILE_STONE_BRICKS: int = 16
const TILE_ARENA_STONE: int = 17
const TILE_ALTAR: int = 18
const TILE_GEM_RUBY: int = 19
const TILE_TORCH: int = 36
const TILE_BORDER_GEM_BLOCK: int = 39
const TILE_WATER: int = 40

const MAX_TYPES: int = 256

var solid: PackedByteArray = PackedByteArray()
var transparent: PackedByteArray = PackedByteArray()
## True when a block hides the face of the block next to it.
var occluding: PackedByteArray = PackedByteArray()
var tile_top: PackedByteArray = PackedByteArray()
var tile_side: PackedByteArray = PackedByteArray()
var tile_bottom: PackedByteArray = PackedByteArray()
## [constant SHAPE_CUBE] for cubes. Shaped blocks never hide a neighbor's face.
var shape: PackedByteArray = PackedByteArray()
## True when bodies bump into the block: every solid block but the torches,
## which the crosshair still selects.
var collides: PackedByteArray = PackedByteArray()
## True for water: drawn in a surface of its own, with true transparency.
var liquid: PackedByteArray = PackedByteArray()


func _init() -> void:
	for table: PackedByteArray in [solid, transparent, occluding, tile_top, tile_side, tile_bottom, shape, collides, liquid]:
		table.resize(MAX_TYPES)
		table.fill(0)
	_define(GRASS, TILE_GRASS_TOP, TILE_GRASS_SIDE, TILE_DIRT, false)
	_define(DIRT, TILE_DIRT, TILE_DIRT, TILE_DIRT, false)
	_define(STONE, TILE_STONE, TILE_STONE, TILE_STONE, false)
	_define(SAND, TILE_SAND, TILE_SAND, TILE_SAND, false)
	_define(LOG, TILE_LOG_TOP, TILE_LOG_SIDE, TILE_LOG_TOP, false)
	_define(LEAVES, TILE_LEAVES, TILE_LEAVES, TILE_LEAVES, true)
	_define(PLANKS, TILE_PLANKS, TILE_PLANKS, TILE_PLANKS, false)
	_define(GLASS, TILE_GLASS, TILE_GLASS, TILE_GLASS, true)
	_define(STONE_BRICKS, TILE_STONE_BRICKS, TILE_STONE_BRICKS, TILE_STONE_BRICKS, false)
	_define(ARENA_STONE, TILE_ARENA_STONE, TILE_ARENA_STONE, TILE_ARENA_STONE, false)
	_define(ALTAR, TILE_ALTAR, TILE_ALTAR, TILE_ALTAR, false)
	for id: int in range(GEM_RUBY, GEM_AMETHYST + 1):
		var tile: int = TILE_GEM_RUBY + id - GEM_RUBY
		_define(id, tile, tile, tile, false)
	for id: int in range(TORCH, TORCH_WEST + 1):
		_define_shaped(id, SHAPE_TORCH + id - TORCH, TILE_TORCH)
	_define_shaped(FENCE, SHAPE_FENCE, TILE_PLANKS)
	_define(BORDER_GEM_BLOCK, TILE_BORDER_GEM_BLOCK, TILE_BORDER_GEM_BLOCK, TILE_BORDER_GEM_BLOCK, false)
	_define(WATER, TILE_WATER, TILE_WATER, TILE_WATER, true)
	collides[WATER] = 0
	liquid[WATER] = 1


static func tile_uv_origin(tile: int) -> Vector2:
	return Vector2(tile & (ATLAS_COLUMNS - 1), tile >> ATLAS_COLUMN_BITS) * ATLAS_TILE_UV


func _define(id: int, top: int, side: int, bottom: int, is_transparent: bool) -> void:
	solid[id] = 1
	collides[id] = 1
	transparent[id] = 1 if is_transparent else 0
	occluding[id] = 0 if is_transparent else 1
	tile_top[id] = top
	tile_side[id] = side
	tile_bottom[id] = bottom


func _define_shaped(id: int, block_shape: int, tile: int) -> void:
	_define(id, tile, tile, tile, true)
	shape[id] = block_shape
	collides[id] = 0 if block_shape != SHAPE_FENCE else 1
