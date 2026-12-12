extends GdUnitTestSuite

## Terrain version 4, the lakes (RF-39), on a full 16 x 16 chunk world.

const SEEDS: Array[int] = [1234, 98765]
const WORLD_CHUNKS: int = 16
const WORLD_SIZE: int = WORLD_CHUNKS * ChunkData.SIZE_X
## Seed 1234 on a full world. If one changes, a terrain version changed: worlds
## created by that version would differ. Changes go into a new version instead.
const VERSION_TREES_SHA256: String = "1286454a86e68cbcd9c576fb3c123a1afca3aac482ce76c7c0b6d60119ccbcba"
const VERSION_JOURNEY_SHA256: String = "a2be6262e6faec524d6a768f7275c40b7dc8a463d566cc3eedf1cb1b1f47d8a6"
const VERSION_LAKES_SHA256: String = "ea95b905fb65e915289a933f33ebb9a84bce4384dd9219e8e42b7bc9d80a63cd"

var _generators: Array[TerrainGenerator] = []
var _worlds: Array[WorldData] = []


func before() -> void:
	for world_seed: int in SEEDS:
		var generator: TerrainGenerator = TerrainGenerator.new(world_seed, TerrainGenerator.VERSION_LAKES, WORLD_SIZE)
		_generators.append(generator)
		_worlds.append(_generate(generator))


func _generate(generator: TerrainGenerator) -> WorldData:
	var data: WorldData = WorldData.new(WORLD_CHUNKS, WORLD_CHUNKS)
	for index: int in data.chunks.size():
		var coords: Vector2i = data.coords_of(index)
		generator.fill_chunk(data.chunks[index], coords.x, coords.y)
	return data


func test_new_worlds_use_the_lake_terrain() -> void:
	assert_int(TerrainGenerator.LATEST_VERSION).is_equal(TerrainGenerator.VERSION_LAKES)


func test_every_world_has_lakes() -> void:
	for data: WorldData in _worlds:
		assert_int(data.to_bytes().count(BlockTable.WATER)).is_greater(1000)


func test_valleys_are_water_up_to_the_water_level_over_sand() -> void:
	for world: int in _worlds.size():
		var data: WorldData = _worlds[world]
		var generator: TerrainGenerator = _generators[world]
		for z: int in WORLD_SIZE:
			for x: int in WORLD_SIZE:
				var height: int = generator.height_at(x, z)
				if height >= TerrainGenerator.WATER_LEVEL or generator.is_dry_column(x, z):
					continue
				assert_int(data.get_block_world(x, height, z)).is_equal(BlockTable.SAND)
				for y: int in range(height + 1, TerrainGenerator.WATER_LEVEL + 1):
					assert_int(data.get_block_world(x, y, z)).is_equal(BlockTable.WATER)


func test_no_water_above_the_water_level_nor_in_dry_columns() -> void:
	for world: int in _worlds.size():
		var data: WorldData = _worlds[world]
		var generator: TerrainGenerator = _generators[world]
		for z: int in WORLD_SIZE:
			for x: int in WORLD_SIZE:
				var dry: bool = generator.is_dry_column(x, z)
				for y: int in ChunkData.SIZE_Y:
					if data.get_block_world(x, y, z) == BlockTable.WATER:
						assert_bool(dry).is_false()
						assert_int(y).is_less_equal(TerrainGenerator.WATER_LEVEL)


func test_shrines_arena_and_altar_stay_dry() -> void:
	for generator: TerrainGenerator in _generators:
		for gem: Vector3i in generator.shrine_gems:
			assert_bool(generator.is_dry_column(gem.x, gem.z)).is_true()
			assert_bool(generator.is_dry_column(gem.x - TerrainGenerator.ROOM_HALF - 1, gem.z)).is_true()
		var arena: Vector3i = generator.arena_center
		assert_bool(generator.is_dry_column(arena.x + TerrainGenerator.ARENA_HALF, arena.z)).is_true()
		var altar: Vector3i = generator.altar_position
		assert_bool(generator.is_dry_column(altar.x - TerrainGenerator.ALTAR_HALF, altar.z)).is_true()


func test_open_country_is_not_dry() -> void:
	for generator: TerrainGenerator in _generators:
		assert_bool(generator.is_dry_column(WORLD_SIZE >> 1, WORLD_SIZE >> 1)).is_false()


func test_the_lakes_are_the_same_for_the_same_seed() -> void:
	var again: WorldData = _generate(TerrainGenerator.new(SEEDS[0], TerrainGenerator.VERSION_LAKES, WORLD_SIZE))

	assert_bool(again.to_bytes() == _worlds[0].to_bytes()).is_true()


func test_older_terrain_versions_have_no_water() -> void:
	var generator: TerrainGenerator = TerrainGenerator.new(SEEDS[0], TerrainGenerator.VERSION_JOURNEY, WORLD_SIZE)
	var bytes: PackedByteArray = _generate(generator).to_bytes()

	assert_int(bytes.count(BlockTable.WATER)).is_equal(0)
	assert_str(SaveFixtures.sha256(bytes)).is_equal(VERSION_JOURNEY_SHA256)


func test_every_terrain_version_keeps_its_output() -> void:
	var trees: TerrainGenerator = TerrainGenerator.new(SEEDS[0], TerrainGenerator.VERSION_TREES, WORLD_SIZE)

	assert_str(SaveFixtures.sha256(_generate(trees).to_bytes())).is_equal(VERSION_TREES_SHA256)
	assert_str(SaveFixtures.sha256(_worlds[0].to_bytes())).is_equal(VERSION_LAKES_SHA256)
