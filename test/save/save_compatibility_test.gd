extends GdUnitTestSuite

## Saves written by earlier versions of the game must load forever.


func _load_world(state: WorldSave) -> World:
	var world: World = auto_free(World.new())
	world.chunk_material = StandardMaterial3D.new()
	add_child(world)
	world.start_generation(state.world_seed, state.blocks, state.diffs, TerrainGenerator.VERSION_MVP)
	await world.loaded
	return world


func test_terrain_generator_still_matches_version_1_saves() -> void:
	# If this fails the MVP terrain changed: version 1 saves would come back on a
	# different ground. Changes go into a new terrain version instead.
	var data: WorldData = WorldData.new(16, 16)
	var generator: TerrainGenerator = TerrainGenerator.new(SaveFixtures.WORLD_SEED, TerrainGenerator.VERSION_MVP)
	for index: int in data.chunks.size():
		var coords: Vector2i = data.coords_of(index)
		generator.fill_chunk(data.chunks[index], coords.x, coords.y)

	assert_str(SaveFixtures.sha256(data.to_bytes())).is_equal(SaveFixtures.V1_TERRAIN_SHA256)


func test_version_1_save_is_read() -> void:
	var state: WorldSave = SaveCodec.decode(FileAccess.get_file_as_bytes(SaveFixtures.V1))

	assert_int(state.source_version).is_equal(1)
	assert_int(state.world_seed).is_equal(SaveFixtures.WORLD_SEED)
	assert_vector(state.player_position).is_equal(SaveFixtures.PLAYER_POSITION)
	assert_int(state.diffs.block_count()).is_equal(SaveFixtures.V1_EDITS)
	assert_bool(state.blocks.is_empty()).is_true()


func test_version_1_save_rebuilds_the_saved_world() -> void:
	var state: WorldSave = SaveCodec.decode(FileAccess.get_file_as_bytes(SaveFixtures.V1))

	var world: World = await _load_world(state)

	assert_str(SaveFixtures.sha256(world.data.to_bytes())).is_equal(SaveFixtures.WORLD_SHA256)


func test_version_2_save_loads_the_same_world() -> void:
	var state: WorldSave = SaveCodec.decode(FileAccess.get_file_as_bytes(SaveFixtures.V2))

	assert_int(state.source_version).is_equal(2)
	assert_int(state.world_seed).is_equal(SaveFixtures.WORLD_SEED)
	assert_vector(state.player_position).is_equal(SaveFixtures.PLAYER_POSITION)
	var world: World = await _load_world(state)
	assert_str(SaveFixtures.sha256(world.data.to_bytes())).is_equal(SaveFixtures.WORLD_SHA256)


func test_saves_without_survival_section_load_as_creative() -> void:
	for path: String in [SaveFixtures.V1, SaveFixtures.V2]:
		var state: WorldSave = SaveCodec.decode(FileAccess.get_file_as_bytes(path))

		assert_bool(state.survival).is_false()


func test_version_2_survival_save_keeps_health_and_inventory() -> void:
	var state: WorldSave = SaveCodec.decode(FileAccess.get_file_as_bytes(SaveFixtures.V2_SURVIVAL))

	assert_bool(state.survival).is_true()
	assert_int(state.health).is_equal(13)
	var inventory: Inventory = Inventory.new()
	assert_bool(inventory.load_slots(state.inventory_items, state.inventory_counts)).is_true()
	assert_int(inventory.items[0]).is_equal(ItemTable.STONE_PICKAXE)
	assert_int(inventory.count_of(BlockTable.DIRT)).is_equal(64)
	assert_int(inventory.counts[7]).is_equal(9)
	assert_int(inventory.items[31]).is_equal(BlockTable.GLASS)
	assert_int(inventory.counts[31]).is_equal(2)
	assert_str(SaveFixtures.sha256(state.blocks)).is_equal(SaveFixtures.WORLD_SHA256)


func test_saves_without_journey_section_start_the_journey_over() -> void:
	var state: WorldSave = SaveCodec.decode(FileAccess.get_file_as_bytes(SaveFixtures.V2_SURVIVAL))

	assert_bool(state.dragon_defeated).is_false()
	assert_bool(state.border_gem_pending).is_false()
	assert_bool(state.gems_placed).is_false()
	assert_bool(state.bearer_defeated).is_false()
	assert_int(state.play_seconds).is_equal(0)


func test_version_2_journey_save_keeps_the_journey() -> void:
	var state: WorldSave = SaveCodec.decode(FileAccess.get_file_as_bytes(SaveFixtures.V2_JOURNEY))

	assert_int(state.source_version).is_equal(2)
	assert_bool(state.survival).is_true()
	assert_int(state.health).is_equal(13)
	assert_bool(state.dragon_defeated).is_true()
	assert_bool(state.border_gem_pending).is_false()
	assert_bool(state.gems_placed).is_true()
	assert_bool(state.bearer_defeated).is_false()
	assert_int(state.play_seconds).is_equal(4321)
	assert_str(SaveFixtures.sha256(state.blocks)).is_equal(SaveFixtures.WORLD_SHA256)


func test_saves_without_time_section_start_in_the_morning() -> void:
	for path: String in [SaveFixtures.V1, SaveFixtures.V2, SaveFixtures.V2_SURVIVAL, SaveFixtures.V2_JOURNEY]:
		var state: WorldSave = SaveCodec.decode(FileAccess.get_file_as_bytes(path))

		assert_int(state.day_seconds).is_equal(int(DayCycle.START))


func test_version_2_night_save_keeps_the_time_of_day() -> void:
	var state: WorldSave = SaveCodec.decode(FileAccess.get_file_as_bytes(SaveFixtures.V2_NIGHT))

	assert_int(state.source_version).is_equal(2)
	assert_bool(state.survival).is_false()
	assert_int(state.day_seconds).is_equal(900)
	assert_vector(state.player_position).is_equal(SaveFixtures.PLAYER_POSITION)
	assert_str(SaveFixtures.sha256(state.blocks)).is_equal(SaveFixtures.WORLD_SHA256)


func test_saves_without_hunger_section_start_with_full_hunger() -> void:
	for path: String in [SaveFixtures.V2_SURVIVAL, SaveFixtures.V2_JOURNEY]:
		var state: WorldSave = SaveCodec.decode(FileAccess.get_file_as_bytes(path))

		assert_int(state.hunger).is_equal(Hunger.MAX)


func test_version_2_hungry_save_keeps_hunger_and_journey() -> void:
	var state: WorldSave = SaveCodec.decode(FileAccess.get_file_as_bytes(SaveFixtures.V2_HUNGRY))

	assert_int(state.source_version).is_equal(2)
	assert_bool(state.survival).is_true()
	assert_int(state.hunger).is_equal(5)
	assert_int(state.health).is_equal(13)
	assert_int(state.day_seconds).is_equal(300)
	assert_bool(state.dragon_defeated).is_true()
	assert_bool(state.gems_placed).is_true()
	assert_int(state.play_seconds).is_equal(4321)
	assert_str(SaveFixtures.sha256(state.blocks)).is_equal(SaveFixtures.WORLD_SHA256)


func test_saves_without_tamed_boars_section_have_none() -> void:
	for path: String in [SaveFixtures.V2_SURVIVAL, SaveFixtures.V2_JOURNEY, SaveFixtures.V2_HUNGRY]:
		var state: WorldSave = SaveCodec.decode(FileAccess.get_file_as_bytes(path))

		assert_int(state.pet_forms.size()).is_equal(0)


func test_version_2_pets_save_keeps_the_tamed_boars_and_the_rest() -> void:
	var state: WorldSave = SaveCodec.decode(FileAccess.get_file_as_bytes(SaveFixtures.V2_PETS))

	assert_int(state.source_version).is_equal(2)
	assert_array(Array(state.pet_forms)).is_equal([BoarBrain.Form.DAY, BoarBrain.Form.NIGHT])
	assert_array(Array(state.pet_feet)).is_equal([Vector3(132.5, 45.0, 126.5), Vector3(128.5, 45.0, 124.5)])
	assert_int(state.hunger).is_equal(5)
	assert_int(state.day_seconds).is_equal(300)
	assert_bool(state.dragon_defeated).is_true()
	assert_str(SaveFixtures.sha256(state.blocks)).is_equal(SaveFixtures.WORLD_SHA256)


func test_the_pets_save_written_again_keeps_its_tamed_boars() -> void:
	var state: WorldSave = SaveCodec.decode(FileAccess.get_file_as_bytes(SaveFixtures.V2_PETS))

	var again: WorldSave = SaveCodec.decode(SaveCodec.encode(state))

	assert_array(Array(again.pet_forms)).is_equal(Array(state.pet_forms))
	assert_array(Array(again.pet_feet)).is_equal(Array(state.pet_feet))


func test_journeys_not_won_have_no_gem_to_come() -> void:
	for path: String in [SaveFixtures.V2_JOURNEY, SaveFixtures.V2_HUNGRY, SaveFixtures.V2_PETS]:
		var state: WorldSave = SaveCodec.decode(FileAccess.get_file_as_bytes(path))

		assert_int(state.gifts_pending).is_equal(0)


func test_version_2_victory_save_keeps_the_gems_to_come() -> void:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(SaveFixtures.V2_VICTORY)
	var state: WorldSave = SaveCodec.decode(bytes)

	assert_bool(state.bearer_defeated).is_true()
	assert_int(state.gifts_pending).is_equal(0b1000001)
	assert_int(state.pet_forms.size()).is_equal(2)
	assert_str(SaveFixtures.sha256(state.blocks)).is_equal(SaveFixtures.WORLD_SHA256)
	assert_bool(SaveCodec.encode(state) == bytes).is_true()
