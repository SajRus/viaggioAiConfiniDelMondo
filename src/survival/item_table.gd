class_name ItemTable
extends RefCounted

## An item is a block, with the block ID, or a tool, a gem or a food, with an ID above
## every block. Saves store these numbers: they never change, a new item takes a free ID.

const NONE: int = 0
const WOODEN_PICKAXE: int = 256
const STONE_PICKAXE: int = 257
## The gems, in the order of the gem blocks, then the one the dragon leaves.
const RUBY: int = 258
const EMERALD: int = 259
const OBSIDIAN: int = 260
const GOLD: int = 261
const DIAMOND: int = 262
const AMETHYST: int = 263
const BORDER_GEM: int = 264
const WOODEN_SWORD: int = 265
const STONE_SWORD: int = 266
const APPLE: int = 267
const BOAR_MEAT: int = 268
## The bowl and the apple soup that tames a boar; they are not placed.
const BOWL: int = 269
const APPLE_SOUP: int = 270
## The bucket (RF-40): it takes water up and pours it out. Neither stacks.
const EMPTY_BUCKET: int = 271
const WATER_BUCKET: int = 272
const MAX_STACK: int = 64
const APPLE_POINTS: int = 4
const BOAR_MEAT_POINTS: int = 8
## One broken leaf block in this many gives an apple.
const APPLE_ONE_IN: int = 8

const TILE_WOODEN_PICKAXE: int = 14
const TILE_STONE_PICKAXE: int = 15
const TILE_RUBY: int = 25
const TILE_WOODEN_SWORD: int = 32
const TILE_STONE_SWORD: int = 33
const TILE_APPLE: int = 34
const TILE_BOAR_MEAT: int = 35
const TILE_BOWL: int = 37
const TILE_APPLE_SOUP: int = 38
const TILE_EMPTY_BUCKET: int = 41
const TILE_WATER_BUCKET: int = 42

const HAND_FAST_SECONDS: float = 0.3
const HAND_SOFT_SECONDS: float = 0.6
const HAND_WOOD_SECONDS: float = 1.5
const HAND_STONE_SECONDS: float = 4.0
const WOODEN_PICKAXE_STONE_SECONDS: float = 1.5
const STONE_PICKAXE_STONE_SECONDS: float = 0.8
const GEM_BLOCK_SECONDS: float = 1.5
## In survival some blocks never break: the altar, and stone bricks by hand.
const UNBREAKABLE: float = INF


static func is_block(item: int) -> bool:
	return item >= BlockTable.GRASS and item <= BlockTable.LAST_BLOCK


static func is_tool_item(item: int) -> bool:
	return item == WOODEN_PICKAXE or item == STONE_PICKAXE or item == WOODEN_SWORD or item == STONE_SWORD


static func is_gem(item: int) -> bool:
	return item >= RUBY and item <= BORDER_GEM


## The block a gem becomes when placed after the victory: each mother gem its
## gem block, the Border Gem the block of its own. [constant NONE] otherwise.
static func gem_block(item: int) -> int:
	if item == BORDER_GEM:
		return BlockTable.BORDER_GEM_BLOCK
	if is_gem(item):
		return BlockTable.GEM_RUBY + item - RUBY
	return NONE


static func is_food(item: int) -> bool:
	return item == APPLE or item == BOAR_MEAT


static func is_bucket(item: int) -> bool:
	return item == EMPTY_BUCKET or item == WATER_BUCKET


static func is_known_item(item: int) -> bool:
	return (
		is_block(item) or is_tool_item(item) or is_gem(item) or is_food(item) or item == BOWL or item == APPLE_SOUP
		or is_bucket(item)
	)


## The hunger points a food gives back; 0 for anything else.
static func food_points(item: int) -> int:
	match item:
		APPLE:
			return APPLE_POINTS
		BOAR_MEAT:
			return BOAR_MEAT_POINTS
	return 0


static func stack_limit(item: int) -> int:
	return 1 if is_tool_item(item) or is_bucket(item) else MAX_STACK


## What a broken block gives: grass gives dirt, a gem block its gem, every
## torch a torch; leaves, glass and the altar give nothing, though leaves may
## give an apple (see [method leaf_drop]).
static func drop_of(block: int) -> int:
	if block >= BlockTable.GEM_RUBY and block <= BlockTable.GEM_AMETHYST:
		return RUBY + block - BlockTable.GEM_RUBY
	if block >= BlockTable.TORCH and block <= BlockTable.TORCH_WEST:
		return BlockTable.TORCH
	if block == BlockTable.BORDER_GEM_BLOCK:
		return BORDER_GEM
	match block:
		BlockTable.GRASS:
			return BlockTable.DIRT
		BlockTable.LEAVES, BlockTable.GLASS, BlockTable.ALTAR:
			return NONE
	return block


## What broken leaves give for a [param roll] from 0 to [constant APPLE_ONE_IN]
## minus one: an apple on 0, nothing otherwise.
static func leaf_drop(roll: int) -> int:
	return APPLE if roll == 0 else NONE


## Seconds of holding the button to break [param block] with [param held] selected.
static func break_seconds(block: int, held: int) -> float:
	if block >= BlockTable.TORCH and block <= BlockTable.TORCH_WEST:
		return HAND_FAST_SECONDS
	match block:
		BlockTable.LEAVES, BlockTable.GLASS:
			return HAND_FAST_SECONDS
		BlockTable.GRASS, BlockTable.DIRT, BlockTable.SAND:
			return HAND_SOFT_SECONDS
		BlockTable.LOG, BlockTable.PLANKS, BlockTable.FENCE:
			return HAND_WOOD_SECONDS
		BlockTable.STONE, BlockTable.ARENA_STONE, BlockTable.STONE_BRICKS:
			if held == STONE_PICKAXE:
				return STONE_PICKAXE_STONE_SECONDS
			if held == WOODEN_PICKAXE:
				return WOODEN_PICKAXE_STONE_SECONDS
			return UNBREAKABLE if block == BlockTable.STONE_BRICKS else HAND_STONE_SECONDS
		BlockTable.ALTAR:
			return UNBREAKABLE
	if (block >= BlockTable.GEM_RUBY and block <= BlockTable.GEM_AMETHYST) or block == BlockTable.BORDER_GEM_BLOCK:
		return GEM_BLOCK_SECONDS
	return HAND_SOFT_SECONDS


## The atlas tile of an item's icon: the side of a block, or its own tile.
static func icon_tile(item: int) -> int:
	if is_gem(item):
		return TILE_RUBY + item - RUBY
	if item == STONE_PICKAXE:
		return TILE_STONE_PICKAXE
	if item == WOODEN_PICKAXE:
		return TILE_WOODEN_PICKAXE
	if item == WOODEN_SWORD:
		return TILE_WOODEN_SWORD
	if item == STONE_SWORD:
		return TILE_STONE_SWORD
	if item == APPLE:
		return TILE_APPLE
	if item == BOAR_MEAT:
		return TILE_BOAR_MEAT
	if item == BOWL:
		return TILE_BOWL
	if item == APPLE_SOUP:
		return TILE_APPLE_SOUP
	if item == EMPTY_BUCKET:
		return TILE_EMPTY_BUCKET
	if item == WATER_BUCKET:
		return TILE_WATER_BUCKET
	return BlockRegistry.tile_side[item]


## The name of more than one [param item]: most names stay as they are.
static func plural_name(item: int) -> String:
	match item:
		BlockTable.LOG:
			return "Tronchi"
		APPLE:
			return "Mele"
	return display_name(item)


static func display_name(item: int) -> String:
	match item:
		BlockTable.GRASS:
			return "Erba"
		BlockTable.DIRT:
			return "Terra"
		BlockTable.STONE:
			return "Pietra"
		BlockTable.SAND:
			return "Sabbia"
		BlockTable.LOG:
			return "Tronco"
		BlockTable.LEAVES:
			return "Foglie"
		BlockTable.PLANKS:
			return "Assi"
		BlockTable.GLASS:
			return "Vetro"
		BlockTable.STONE_BRICKS:
			return "Mattoni di pietra"
		BlockTable.ARENA_STONE:
			return "Pietra dell'arena"
		BlockTable.ALTAR:
			return "Altare dei Confini"
		BlockTable.GEM_RUBY:
			return "Blocco di rubino"
		BlockTable.GEM_EMERALD:
			return "Blocco di smeraldo"
		BlockTable.GEM_OBSIDIAN:
			return "Blocco di ossidiana"
		BlockTable.GEM_GOLD:
			return "Blocco d'oro"
		BlockTable.GEM_DIAMOND:
			return "Blocco di diamante"
		BlockTable.GEM_AMETHYST:
			return "Blocco di ametista"
		BlockTable.TORCH, BlockTable.TORCH_NORTH, BlockTable.TORCH_EAST, BlockTable.TORCH_SOUTH, BlockTable.TORCH_WEST:
			return "Torcia"
		BlockTable.FENCE:
			return "Staccionata"
		BlockTable.BORDER_GEM_BLOCK:
			return "Blocco della Gemma del Confine"
		BlockTable.WATER:
			return "Acqua"
		WOODEN_PICKAXE:
			return "Piccone di legno"
		STONE_PICKAXE:
			return "Piccone di pietra"
		WOODEN_SWORD:
			return "Spada di legno"
		STONE_SWORD:
			return "Spada di pietra"
		RUBY:
			return "Rubino"
		EMERALD:
			return "Smeraldo"
		OBSIDIAN:
			return "Ossidiana"
		GOLD:
			return "Oro"
		DIAMOND:
			return "Diamante"
		AMETHYST:
			return "Ametista"
		BORDER_GEM:
			return "Gemma del Confine"
		APPLE:
			return "Mela"
		BOAR_MEAT:
			return "Carne di cinghiale"
		BOWL:
			return "Ciotola"
		APPLE_SOUP:
			return "Zuppa di mele"
		EMPTY_BUCKET:
			return "Secchio"
		WATER_BUCKET:
			return "Secchio d'acqua"
	return ""
