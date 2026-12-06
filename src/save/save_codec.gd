class_name SaveCodec
extends RefCounted

## Every version stays readable: see "Salvataggio" in docs/analisi-progettazione.md.
const VERSION: int = 2
const VERSION_BYTES: int = 4

# Version 2: the version, then sections of tag u32, length u32 and content.
const SECTION_HEADER_BYTES: int = 8
const TAG_PLAYER: String = "PLYR"
const TAG_SURVIVAL: String = "SURV"
const TAG_TRIP: String = "TRIP"
const TAG_FOOD: String = "FOOD"
const TAG_PETS: String = "PETS"
const TAG_GIFT: String = "GIFT"
const TAG_TIME: String = "TIME"
const TAG_WORLD: String = "WRLD"
const PLAYER_BYTES: int = 12
const MODE_SURVIVAL: int = 1
const SURVIVAL_HEADER_BYTES: int = 2
const SLOT_BYTES: int = 3
const WORLD_HEADER_BYTES: int = 10
const TRIP_BYTES: int = 5
const TRIP_DRAGON_DEFEATED: int = 1
const TRIP_BORDER_GEM_PENDING: int = 2
const TRIP_GEMS_PLACED: int = 4
const TRIP_BEARER_DEFEATED: int = 8
const TRIP_KNOWN_FLAGS: int = 15
const FOOD_BYTES: int = 1
## The count, then per tamed boar its form and the three floats of its feet.
const PETS_COUNT_BYTES: int = 1
const PET_BYTES: int = 13
const GIFT_BYTES: int = 1
const TIME_BYTES: int = 2
const COMPRESSION: FileAccess.CompressionMode = FileAccess.COMPRESSION_ZSTD
const MAX_CHUNKS_PER_SIDE: int = 64

# Version 1: seed, position, then groups of modified blocks.
const V1_HEADER_BYTES: int = 28
const V1_GROUP_HEADER_BYTES: int = 8
const V1_ENTRY_BYTES: int = 3


## Writes [member WorldSave.blocks] in full. The world section comes last, so a
## file cut at any point is missing it and gets rejected.
static func encode(state: WorldSave) -> PackedByteArray:
	var output: StreamPeerBuffer = StreamPeerBuffer.new()
	output.put_u32(VERSION)
	if state.has_player_position:
		var player: StreamPeerBuffer = StreamPeerBuffer.new()
		player.put_float(state.player_position.x)
		player.put_float(state.player_position.y)
		player.put_float(state.player_position.z)
		_put_section(output, TAG_PLAYER, player.data_array)
	if state.survival:
		_put_section(output, TAG_SURVIVAL, _survival_content(state))
		_put_section(output, TAG_TRIP, _trip_content(state))
		var food: PackedByteArray = PackedByteArray([state.hunger])
		_put_section(output, TAG_FOOD, food)
		_put_section(output, TAG_PETS, _pets_content(state))
		var gift: PackedByteArray = PackedByteArray([state.gifts_pending])
		_put_section(output, TAG_GIFT, gift)
	var time: PackedByteArray = PackedByteArray()
	time.resize(TIME_BYTES)
	time.encode_u16(0, state.day_seconds)
	_put_section(output, TAG_TIME, time)
	var world: StreamPeerBuffer = StreamPeerBuffer.new()
	world.put_64(state.world_seed)
	world.put_u16(state.chunks_per_side)
	world.put_data(state.blocks.compress(COMPRESSION))
	_put_section(output, TAG_WORLD, world.data_array)
	return output.data_array


## Returns null when the bytes are not a complete save of a known version.
static func decode(bytes: PackedByteArray) -> WorldSave:
	if bytes.size() < VERSION_BYTES:
		return null
	var input: StreamPeerBuffer = StreamPeerBuffer.new()
	input.data_array = bytes
	var version: int = input.get_u32()
	var state: WorldSave = null
	if version == 1:
		state = _decode_v1(input)
	elif version == 2:
		state = _decode_v2(input)
	if state != null:
		state.source_version = version
	return state


static func tag_value(tag: String) -> int:
	return tag.to_ascii_buffer().decode_u32(0)


static func _put_section(output: StreamPeerBuffer, tag: String, content: PackedByteArray) -> void:
	output.put_u32(tag_value(tag))
	output.put_u32(content.size())
	output.put_data(content)


static func _survival_content(state: WorldSave) -> PackedByteArray:
	var content: StreamPeerBuffer = StreamPeerBuffer.new()
	content.put_u8(MODE_SURVIVAL)
	content.put_u8(state.health)
	var empty: bool = state.inventory_items.size() != Inventory.SLOTS
	for slot: int in Inventory.SLOTS:
		content.put_u16(ItemTable.NONE if empty else state.inventory_items[slot])
		content.put_u8(0 if empty else state.inventory_counts[slot])
	return content.data_array


static func _pets_content(state: WorldSave) -> PackedByteArray:
	var content: StreamPeerBuffer = StreamPeerBuffer.new()
	content.put_u8(state.pet_forms.size())
	for pet: int in state.pet_forms.size():
		content.put_u8(state.pet_forms[pet])
		content.put_float(state.pet_feet[pet].x)
		content.put_float(state.pet_feet[pet].y)
		content.put_float(state.pet_feet[pet].z)
	return content.data_array


static func _trip_content(state: WorldSave) -> PackedByteArray:
	var flags: int = 0
	if state.dragon_defeated:
		flags |= TRIP_DRAGON_DEFEATED
	if state.border_gem_pending:
		flags |= TRIP_BORDER_GEM_PENDING
	if state.gems_placed:
		flags |= TRIP_GEMS_PLACED
	if state.bearer_defeated:
		flags |= TRIP_BEARER_DEFEATED
	var content: StreamPeerBuffer = StreamPeerBuffer.new()
	content.put_u8(flags)
	content.put_u32(state.play_seconds)
	return content.data_array


## Unknown sections are skipped: a later version may add them.
static func _decode_v2(input: StreamPeerBuffer) -> WorldSave:
	var state: WorldSave = WorldSave.new()
	var has_world: bool = false
	var has_gift: bool = false
	while input.get_available_bytes() > 0:
		if input.get_available_bytes() < SECTION_HEADER_BYTES:
			return null
		var tag: int = input.get_u32()
		var length: int = input.get_u32()
		if input.get_available_bytes() < length:
			return null
		var content: PackedByteArray = input.get_data(length)[1]
		if tag == tag_value(TAG_PLAYER):
			if not _read_player(content, state):
				return null
		elif tag == tag_value(TAG_SURVIVAL):
			if not _read_survival(content, state):
				return null
		elif tag == tag_value(TAG_TRIP):
			if not _read_trip(content, state):
				return null
		elif tag == tag_value(TAG_FOOD):
			if content.size() != FOOD_BYTES or content.decode_u8(0) > Hunger.MAX:
				return null
			state.hunger = content.decode_u8(0)
		elif tag == tag_value(TAG_PETS):
			if not _read_pets(content, state):
				return null
		elif tag == tag_value(TAG_GIFT):
			if content.size() != GIFT_BYTES or content.decode_u8(0) & ~VictoryGifts.ALL != 0:
				return null
			state.gifts_pending = content.decode_u8(0)
			has_gift = true
		elif tag == tag_value(TAG_TIME):
			if content.size() != TIME_BYTES or content.decode_u16(0) >= DayCycle.LENGTH:
				return null
			state.day_seconds = content.decode_u16(0)
		elif tag == tag_value(TAG_WORLD):
			if not _read_world(content, state):
				return null
			has_world = true
	# Gems due before the giant is defeated could not have been won.
	if state.gifts_pending != 0 and not state.bearer_defeated:
		return null
	# A journey won before the 5d: the seven gems are still to come.
	if not has_gift and state.bearer_defeated:
		state.gifts_pending = VictoryGifts.ALL
	return state if has_world else null


static func _read_player(content: PackedByteArray, state: WorldSave) -> bool:
	if content.size() != PLAYER_BYTES:
		return false
	state.player_position = Vector3(content.decode_float(0), content.decode_float(4), content.decode_float(8))
	state.has_player_position = true
	return state.player_position.is_finite()


static func _read_survival(content: PackedByteArray, state: WorldSave) -> bool:
	if content.size() != SURVIVAL_HEADER_BYTES + Inventory.SLOTS * SLOT_BYTES:
		return false
	if content.decode_u8(0) != MODE_SURVIVAL:
		return false
	state.survival = true
	state.health = content.decode_u8(1)
	if state.health < 1 or state.health > Health.MAX:
		return false
	state.inventory_items.resize(Inventory.SLOTS)
	state.inventory_counts.resize(Inventory.SLOTS)
	for slot: int in Inventory.SLOTS:
		var offset: int = SURVIVAL_HEADER_BYTES + slot * SLOT_BYTES
		state.inventory_items[slot] = content.decode_u16(offset)
		state.inventory_counts[slot] = content.decode_u8(offset + 2)
		if not Inventory.is_valid_slot(state.inventory_items[slot], state.inventory_counts[slot]):
			return false
	return true


## Rejects a journey that could not have happened, such as gems placed
## before the Border Gem was won.
## Refuses more than four boars, an unknown form or a length that does not match.
static func _read_pets(content: PackedByteArray, state: WorldSave) -> bool:
	if content.size() < PETS_COUNT_BYTES:
		return false
	var count: int = content.decode_u8(0)
	if count > BoarSpawner.MAX_PETS or content.size() != PETS_COUNT_BYTES + count * PET_BYTES:
		return false
	for pet: int in count:
		var offset: int = PETS_COUNT_BYTES + pet * PET_BYTES
		var form: int = content.decode_u8(offset)
		if form != BoarBrain.Form.DAY and form != BoarBrain.Form.NIGHT:
			return false
		state.pet_forms.append(form)
		state.pet_feet.append(Vector3(
			content.decode_float(offset + 1), content.decode_float(offset + 5), content.decode_float(offset + 9)
		))
	return true


static func _read_trip(content: PackedByteArray, state: WorldSave) -> bool:
	if content.size() != TRIP_BYTES:
		return false
	var flags: int = content.decode_u8(0)
	if (flags & ~TRIP_KNOWN_FLAGS) != 0:
		return false
	state.dragon_defeated = (flags & TRIP_DRAGON_DEFEATED) != 0
	state.border_gem_pending = (flags & TRIP_BORDER_GEM_PENDING) != 0
	state.gems_placed = (flags & TRIP_GEMS_PLACED) != 0
	state.bearer_defeated = (flags & TRIP_BEARER_DEFEATED) != 0
	state.play_seconds = content.decode_u32(1)
	if (state.border_gem_pending or state.gems_placed) and not state.dragon_defeated:
		return false
	return state.gems_placed or not state.bearer_defeated


static func _read_world(content: PackedByteArray, state: WorldSave) -> bool:
	if content.size() < WORLD_HEADER_BYTES:
		return false
	state.world_seed = content.decode_s64(0)
	state.chunks_per_side = content.decode_u16(8)
	if state.chunks_per_side < 1 or state.chunks_per_side > MAX_CHUNKS_PER_SIDE:
		return false
	var volume: int = state.chunks_per_side * state.chunks_per_side * ChunkData.VOLUME
	state.blocks = content.slice(WORLD_HEADER_BYTES).decompress(volume, COMPRESSION)
	return state.blocks.size() == volume


## Version 1 kept only the edits: the terrain comes back from the seed.
static func _decode_v1(input: StreamPeerBuffer) -> WorldSave:
	if input.get_available_bytes() < V1_HEADER_BYTES - VERSION_BYTES:
		return null
	var state: WorldSave = WorldSave.new()
	state.world_seed = input.get_64()
	state.player_position = Vector3(input.get_float(), input.get_float(), input.get_float())
	state.has_player_position = true
	if not state.player_position.is_finite():
		return null
	var groups: int = input.get_u32()
	for _group: int in groups:
		if not _read_v1_group(input, state.diffs):
			return null
	return state if input.get_available_bytes() == 0 else null


static func _read_v1_group(input: StreamPeerBuffer, diffs: BlockDiffLog) -> bool:
	if input.get_available_bytes() < V1_GROUP_HEADER_BYTES:
		return false
	var chunk_index: int = input.get_u32()
	var entries: int = input.get_u32()
	if input.get_available_bytes() < entries * V1_ENTRY_BYTES:
		return false
	for _entry: int in entries:
		var block_index: int = input.get_u16()
		var id: int = input.get_u8()
		if block_index >= ChunkData.VOLUME:
			return false
		diffs.record(chunk_index, block_index, id)
	return true
