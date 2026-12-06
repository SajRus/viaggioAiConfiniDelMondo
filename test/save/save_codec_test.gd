extends GdUnitTestSuite


func _sample() -> WorldSave:
	var state: WorldSave = WorldSave.new()
	state.world_seed = -987654321012
	state.chunks_per_side = 2
	state.blocks.resize(4 * ChunkData.VOLUME)
	state.blocks[0] = BlockTable.STONE
	state.blocks[ChunkData.VOLUME - 1] = BlockTable.GLASS
	state.blocks[state.blocks.size() - 1] = BlockTable.PLANKS
	state.has_player_position = true
	state.player_position = Vector3(128.5, 27.25, 3.75)
	return state


func _section(tag: String, content: PackedByteArray) -> PackedByteArray:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(SaveCodec.SECTION_HEADER_BYTES)
	bytes.encode_u32(0, SaveCodec.tag_value(tag))
	bytes.encode_u32(4, content.size())
	bytes.append_array(content)
	return bytes


func test_round_trip_keeps_every_field() -> void:
	var decoded: WorldSave = SaveCodec.decode(SaveCodec.encode(_sample()))

	assert_int(decoded.source_version).is_equal(SaveCodec.VERSION)
	assert_int(decoded.world_seed).is_equal(-987654321012)
	assert_int(decoded.chunks_per_side).is_equal(2)
	assert_bool(decoded.blocks == _sample().blocks).is_true()
	assert_bool(decoded.has_player_position).is_true()
	assert_vector(decoded.player_position).is_equal(Vector3(128.5, 27.25, 3.75))


func test_file_starts_with_the_version_number() -> void:
	var bytes: PackedByteArray = SaveCodec.encode(_sample())

	assert_int(bytes.decode_u32(0)).is_equal(SaveCodec.VERSION)


func test_blocks_are_compressed() -> void:
	var bytes: PackedByteArray = SaveCodec.encode(_sample())

	assert_int(bytes.size()).is_less(_sample().blocks.size() >> 7)


func test_save_without_player_section_has_no_position() -> void:
	var state: WorldSave = _sample()
	state.has_player_position = false

	assert_bool(SaveCodec.decode(SaveCodec.encode(state)).has_player_position).is_false()


func test_unknown_sections_are_skipped() -> void:
	var bytes: PackedByteArray = SaveCodec.encode(_sample())
	var with_extra: PackedByteArray = bytes.slice(0, SaveCodec.VERSION_BYTES)
	with_extra.append_array(_section("ZZZZ", PackedByteArray([1, 2, 3])))
	with_extra.append_array(bytes.slice(SaveCodec.VERSION_BYTES))

	var decoded: WorldSave = SaveCodec.decode(with_extra)

	assert_object(decoded).is_not_null()
	assert_bool(decoded.blocks == _sample().blocks).is_true()


func test_save_without_world_section_is_rejected() -> void:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(SaveCodec.VERSION_BYTES)
	bytes.encode_u32(0, SaveCodec.VERSION)
	bytes.append_array(_section(SaveCodec.TAG_PLAYER, SaveCodec.encode(_sample()).slice(12, 24)))

	assert_object(SaveCodec.decode(bytes)).is_null()


func test_unknown_version_is_rejected() -> void:
	var bytes: PackedByteArray = SaveCodec.encode(_sample())
	bytes.encode_u32(0, SaveCodec.VERSION + 1)

	assert_object(SaveCodec.decode(bytes)).is_null()


func test_every_truncated_file_is_rejected() -> void:
	var bytes: PackedByteArray = SaveCodec.encode(_sample())

	for length: int in bytes.size():
		assert_object(SaveCodec.decode(bytes.slice(0, length))).is_null()


func test_trailing_bytes_are_rejected() -> void:
	var bytes: PackedByteArray = SaveCodec.encode(_sample())
	bytes.append(0)

	assert_object(SaveCodec.decode(bytes)).is_null()


func test_blocks_of_the_wrong_size_are_rejected() -> void:
	var state: WorldSave = _sample()
	state.chunks_per_side = 3

	assert_object(SaveCodec.decode(SaveCodec.encode(state))).is_null()


func test_non_finite_position_is_rejected() -> void:
	var state: WorldSave = _sample()
	state.player_position = Vector3(INF, 0.0, 0.0)

	assert_object(SaveCodec.decode(SaveCodec.encode(state))).is_null()


func _survival_sample() -> WorldSave:
	var state: WorldSave = _sample()
	state.survival = true
	state.health = 7
	state.inventory_items.resize(Inventory.SLOTS)
	state.inventory_counts.resize(Inventory.SLOTS)
	state.inventory_items[3] = ItemTable.WOODEN_PICKAXE
	state.inventory_counts[3] = 1
	state.inventory_items[31] = BlockTable.SAND
	state.inventory_counts[31] = 64
	return state


func test_survival_round_trip_keeps_health_and_inventory() -> void:
	var decoded: WorldSave = SaveCodec.decode(SaveCodec.encode(_survival_sample()))

	assert_bool(decoded.survival).is_true()
	assert_int(decoded.health).is_equal(7)
	assert_array(decoded.inventory_items).is_equal(_survival_sample().inventory_items)
	assert_array(decoded.inventory_counts).is_equal(_survival_sample().inventory_counts)


func test_new_survival_world_saves_an_empty_inventory() -> void:
	var state: WorldSave = _sample()
	state.survival = true

	var decoded: WorldSave = SaveCodec.decode(SaveCodec.encode(state))

	assert_int(decoded.inventory_items.size()).is_equal(Inventory.SLOTS)
	assert_bool(Inventory.new().load_slots(decoded.inventory_items, decoded.inventory_counts)).is_true()


func test_creative_save_has_no_survival_section() -> void:
	var decoded: WorldSave = SaveCodec.decode(SaveCodec.encode(_sample()))

	assert_bool(decoded.survival).is_false()


func test_invalid_inventory_is_rejected() -> void:
	var state: WorldSave = _survival_sample()
	state.inventory_counts[3] = 2

	assert_object(SaveCodec.decode(SaveCodec.encode(state))).is_null()


func test_dead_or_overflowing_health_is_rejected() -> void:
	for health: int in [0, Health.MAX + 1]:
		var state: WorldSave = _survival_sample()
		state.health = health

		assert_object(SaveCodec.decode(SaveCodec.encode(state))).is_null()


func test_every_truncated_survival_file_is_rejected() -> void:
	var bytes: PackedByteArray = SaveCodec.encode(_survival_sample())

	for length: int in bytes.size():
		assert_object(SaveCodec.decode(bytes.slice(0, length))).is_null()


func _journey_sample() -> WorldSave:
	var state: WorldSave = _survival_sample()
	state.dragon_defeated = true
	state.gems_placed = true
	state.bearer_defeated = true
	state.play_seconds = 98765
	return state


## A survival save of [method _journey_sample] whose journey flags are [param flags].
func _with_trip_flags(flags: int) -> PackedByteArray:
	var bytes: PackedByteArray = SaveCodec.encode(_journey_sample())
	var trip: int = _find_section(bytes, SaveCodec.TAG_TRIP)
	bytes[trip + SaveCodec.SECTION_HEADER_BYTES] = flags
	return bytes


## Offset of the header of the section [param tag], or -1.
func _find_section(bytes: PackedByteArray, tag: String) -> int:
	var offset: int = SaveCodec.VERSION_BYTES
	while offset + SaveCodec.SECTION_HEADER_BYTES <= bytes.size():
		if bytes.decode_u32(offset) == SaveCodec.tag_value(tag):
			return offset
		offset += SaveCodec.SECTION_HEADER_BYTES + bytes.decode_u32(offset + 4)
	return -1


func test_journey_round_trip_keeps_every_flag_and_the_time() -> void:
	var decoded: WorldSave = SaveCodec.decode(SaveCodec.encode(_journey_sample()))

	assert_bool(decoded.dragon_defeated).is_true()
	assert_bool(decoded.border_gem_pending).is_false()
	assert_bool(decoded.gems_placed).is_true()
	assert_bool(decoded.bearer_defeated).is_true()
	assert_int(decoded.play_seconds).is_equal(98765)


func test_a_pending_border_gem_is_kept() -> void:
	var state: WorldSave = _survival_sample()
	state.dragon_defeated = true
	state.border_gem_pending = true

	var decoded: WorldSave = SaveCodec.decode(SaveCodec.encode(state))

	assert_bool(decoded.border_gem_pending).is_true()
	assert_bool(decoded.gems_placed).is_false()


func test_journey_section_comes_after_survival_and_before_the_world() -> void:
	var bytes: PackedByteArray = SaveCodec.encode(_journey_sample())

	var survival: int = _find_section(bytes, SaveCodec.TAG_SURVIVAL)
	var trip: int = _find_section(bytes, SaveCodec.TAG_TRIP)
	var world: int = _find_section(bytes, SaveCodec.TAG_WORLD)

	assert_bool(survival < trip and trip < world).is_true()
	assert_int(bytes.decode_u32(trip + 4)).is_equal(SaveCodec.TRIP_BYTES)


func test_creative_save_has_no_journey_section() -> void:
	assert_int(_find_section(SaveCodec.encode(_sample()), SaveCodec.TAG_TRIP)).is_equal(-1)


func test_a_journey_that_could_not_have_happened_is_rejected() -> void:
	var flags: Array[int] = [
		16, # unknown bit
		SaveCodec.TRIP_BORDER_GEM_PENDING,
		SaveCodec.TRIP_GEMS_PLACED,
		SaveCodec.TRIP_DRAGON_DEFEATED | SaveCodec.TRIP_BEARER_DEFEATED,
	]
	for value: int in flags:
		assert_object(SaveCodec.decode(_with_trip_flags(value))).is_null()
	assert_object(SaveCodec.decode(_with_trip_flags(SaveCodec.TRIP_KNOWN_FLAGS))).is_not_null()


func test_a_journey_section_of_the_wrong_length_is_rejected() -> void:
	var bytes: PackedByteArray = SaveCodec.encode(_journey_sample())
	var trip: int = _find_section(bytes, SaveCodec.TAG_TRIP)
	bytes.encode_u32(trip + 4, SaveCodec.TRIP_BYTES - 1)
	bytes.remove_at(trip + SaveCodec.SECTION_HEADER_BYTES)

	assert_object(SaveCodec.decode(bytes)).is_null()


func test_time_of_day_is_saved_in_both_modes() -> void:
	for state: WorldSave in [_sample(), _survival_sample()]:
		state.day_seconds = 1199

		var bytes: PackedByteArray = SaveCodec.encode(state)

		assert_int(_find_section(bytes, SaveCodec.TAG_TIME)).is_less(_find_section(bytes, SaveCodec.TAG_WORLD))
		assert_int(SaveCodec.decode(bytes).day_seconds).is_equal(1199)


func test_a_time_past_the_end_of_the_day_is_rejected() -> void:
	var state: WorldSave = _sample()
	state.day_seconds = DayCycle.LENGTH

	assert_object(SaveCodec.decode(SaveCodec.encode(state))).is_null()


func test_a_time_section_of_the_wrong_length_is_rejected() -> void:
	var bytes: PackedByteArray = SaveCodec.encode(_sample())
	var time: int = _find_section(bytes, SaveCodec.TAG_TIME)
	bytes.encode_u32(time + 4, SaveCodec.TIME_BYTES + 1)
	bytes.insert(time + SaveCodec.SECTION_HEADER_BYTES, 0)

	assert_object(SaveCodec.decode(bytes)).is_null()


func test_hunger_is_saved_after_the_journey_in_survival() -> void:
	var state: WorldSave = _survival_sample()
	state.hunger = 0

	var bytes: PackedByteArray = SaveCodec.encode(state)
	var trip: int = _find_section(bytes, SaveCodec.TAG_TRIP)
	var food: int = _find_section(bytes, SaveCodec.TAG_FOOD)

	assert_bool(trip < food and food < _find_section(bytes, SaveCodec.TAG_WORLD)).is_true()
	assert_int(bytes.decode_u32(food + 4)).is_equal(SaveCodec.FOOD_BYTES)
	assert_int(SaveCodec.decode(bytes).hunger).is_equal(0)


func test_creative_save_has_no_hunger_section() -> void:
	assert_int(_find_section(SaveCodec.encode(_sample()), SaveCodec.TAG_FOOD)).is_equal(-1)


func test_hunger_above_the_maximum_is_rejected() -> void:
	var state: WorldSave = _survival_sample()
	state.hunger = Hunger.MAX
	assert_object(SaveCodec.decode(SaveCodec.encode(state))).is_not_null()

	state.hunger = Hunger.MAX + 1

	assert_object(SaveCodec.decode(SaveCodec.encode(state))).is_null()


func test_a_hunger_section_of_the_wrong_length_is_rejected() -> void:
	var bytes: PackedByteArray = SaveCodec.encode(_survival_sample())
	var food: int = _find_section(bytes, SaveCodec.TAG_FOOD)
	bytes.encode_u32(food + 4, SaveCodec.FOOD_BYTES + 1)
	bytes.insert(food + SaveCodec.SECTION_HEADER_BYTES, 0)

	assert_object(SaveCodec.decode(bytes)).is_null()

func _pets_sample() -> WorldSave:
	var state: WorldSave = _survival_sample()
	state.pet_forms = PackedInt32Array([BoarBrain.Form.NIGHT, BoarBrain.Form.DAY])
	state.pet_feet = PackedVector3Array([Vector3(130.5, 41.0, 120.25), Vector3(-1.5, 12.0, 7.75)])
	return state


func test_tamed_boars_are_saved_after_hunger_and_before_the_world() -> void:
	var bytes: PackedByteArray = SaveCodec.encode(_pets_sample())
	var pets: int = _find_section(bytes, SaveCodec.TAG_PETS)

	var decoded: WorldSave = SaveCodec.decode(bytes)

	assert_bool(_find_section(bytes, SaveCodec.TAG_FOOD) < pets and pets < _find_section(bytes, SaveCodec.TAG_WORLD)).is_true()
	assert_int(bytes.decode_u32(pets + 4)).is_equal(SaveCodec.PETS_COUNT_BYTES + 2 * SaveCodec.PET_BYTES)
	assert_array(Array(decoded.pet_forms)).is_equal([BoarBrain.Form.NIGHT, BoarBrain.Form.DAY])
	assert_array(Array(decoded.pet_feet)).is_equal([Vector3(130.5, 41.0, 120.25), Vector3(-1.5, 12.0, 7.75)])


func test_creative_save_has_no_tamed_boars_section() -> void:
	assert_int(_find_section(SaveCodec.encode(_sample()), SaveCodec.TAG_PETS)).is_equal(-1)


func test_a_survival_save_without_tamed_boars_has_none() -> void:
	var decoded: WorldSave = SaveCodec.decode(SaveCodec.encode(_survival_sample()))

	assert_int(decoded.pet_forms.size()).is_equal(0)


func test_more_than_four_tamed_boars_are_rejected() -> void:
	var state: WorldSave = _survival_sample()
	for pet: int in BoarSpawner.MAX_PETS:
		state.pet_forms.append(BoarBrain.Form.DAY)
		state.pet_feet.append(Vector3.ONE * pet)
	assert_object(SaveCodec.decode(SaveCodec.encode(state))).is_not_null()

	state.pet_forms.append(BoarBrain.Form.DAY)
	state.pet_feet.append(Vector3.ZERO)

	assert_object(SaveCodec.decode(SaveCodec.encode(state))).is_null()


func test_an_unknown_boar_form_is_rejected() -> void:
	var state: WorldSave = _pets_sample()
	state.pet_forms[1] = 2

	assert_object(SaveCodec.decode(SaveCodec.encode(state))).is_null()


func test_a_tamed_boars_section_of_the_wrong_length_is_rejected() -> void:
	var bytes: PackedByteArray = SaveCodec.encode(_pets_sample())
	var pets: int = _find_section(bytes, SaveCodec.TAG_PETS)
	var length: int = bytes.decode_u32(pets + 4)
	bytes.encode_u32(pets + 4, length + 1)
	bytes.insert(pets + SaveCodec.SECTION_HEADER_BYTES + length, 0)

	assert_object(SaveCodec.decode(bytes)).is_null()


func _victory_sample() -> WorldSave:
	var state: WorldSave = _journey_sample()
	state.gifts_pending = 0b1000001
	return state


## [param bytes] without the section [param tag].
func _without_section(bytes: PackedByteArray, tag: String) -> PackedByteArray:
	var offset: int = _find_section(bytes, tag)
	var end: int = offset + SaveCodec.SECTION_HEADER_BYTES + bytes.decode_u32(offset + 4)
	var cut: PackedByteArray = bytes.slice(0, offset)
	cut.append_array(bytes.slice(end))
	return cut


func test_victory_gems_still_due_are_saved_before_the_world() -> void:
	var bytes: PackedByteArray = SaveCodec.encode(_victory_sample())
	var gift: int = _find_section(bytes, SaveCodec.TAG_GIFT)

	assert_bool(_find_section(bytes, SaveCodec.TAG_PETS) < gift and gift < _find_section(bytes, SaveCodec.TAG_WORLD)).is_true()
	assert_int(bytes.decode_u32(gift + 4)).is_equal(SaveCodec.GIFT_BYTES)
	assert_int(SaveCodec.decode(bytes).gifts_pending).is_equal(0b1000001)


func test_creative_save_has_no_gift_section() -> void:
	assert_int(_find_section(SaveCodec.encode(_sample()), SaveCodec.TAG_GIFT)).is_equal(-1)


func test_a_won_journey_without_gift_section_still_has_every_gem_to_come() -> void:
	var bytes: PackedByteArray = _without_section(SaveCodec.encode(_victory_sample()), SaveCodec.TAG_GIFT)

	assert_int(SaveCodec.decode(bytes).gifts_pending).is_equal(VictoryGifts.ALL)


func test_a_journey_not_won_without_gift_section_has_no_gem_to_come() -> void:
	var state: WorldSave = _journey_sample()
	state.bearer_defeated = false
	var bytes: PackedByteArray = _without_section(SaveCodec.encode(state), SaveCodec.TAG_GIFT)

	assert_int(SaveCodec.decode(bytes).gifts_pending).is_equal(0)


func test_gems_due_before_the_victory_or_unknown_are_rejected() -> void:
	var early: WorldSave = _victory_sample()
	early.bearer_defeated = false
	var unknown: WorldSave = _victory_sample()
	unknown.gifts_pending = 0x80

	assert_object(SaveCodec.decode(SaveCodec.encode(early))).is_null()
	assert_object(SaveCodec.decode(SaveCodec.encode(unknown))).is_null()


func test_a_gift_section_of_the_wrong_length_is_rejected() -> void:
	var bytes: PackedByteArray = SaveCodec.encode(_victory_sample())
	var gift: int = _find_section(bytes, SaveCodec.TAG_GIFT)
	bytes.encode_u32(gift + 4, SaveCodec.GIFT_BYTES + 1)
	bytes.insert(gift + SaveCodec.SECTION_HEADER_BYTES, 0)

	assert_object(SaveCodec.decode(bytes)).is_null()


func test_seed_from_text() -> void:
	assert_int(WorldSave.seed_from_text(" 123 ")).is_equal(123)
	assert_int(WorldSave.seed_from_text("ciao")).is_equal("ciao".hash())
