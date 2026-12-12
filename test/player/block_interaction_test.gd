extends GdUnitTestSuite

const FLOOR_TOP: int = 10

var _world: WorldData
var _manager: ChunkManager
var _player: Player
var _interaction: BlockInteraction
var _head: Node3D


func before_test() -> void:
	_world = WorldData.new(1, 1)
	for z: int in ChunkData.SIZE_Z:
		for x: int in ChunkData.SIZE_X:
			for y: int in FLOOR_TOP:
				_world.set_block_world(x, y, z, BlockTable.STONE)
	var node: ChunkNode = auto_free(ChunkNode.new(StandardMaterial3D.new()))
	add_child(node)
	var nodes: Array[ChunkNode] = [node]
	_manager = ChunkManager.new(_world, ChunkMesher.new(BlockRegistry), nodes)
	var scene: PackedScene = load("res://src/player/player.tscn")
	_player = auto_free(scene.instantiate())
	add_child(_player)
	_player.global_position = Vector3(8.5, FLOOR_TOP, 8.5)
	_interaction = _player.get_node("Interaction")
	_head = _player.get_node("Head")
	_interaction.setup(_world, _manager)


func _look(pitch: float) -> void:
	_head.rotation = Vector3(pitch, 0.0, 0.0)
	await get_tree().process_frame


func test_nothing_is_targeted_at_the_horizon() -> void:
	await _look(0.0)

	_interaction.update_target()

	assert_object(_interaction.target).is_null()
	assert_bool(_interaction.break_target()).is_false()


func test_looking_down_targets_the_floor() -> void:
	await _look(-1.2)

	_interaction.update_target()

	assert_object(_interaction.target).is_not_null()
	assert_int(_interaction.target.block.y).is_equal(FLOOR_TOP - 1)


func test_break_removes_the_targeted_block() -> void:
	await _look(-1.2)
	_interaction.update_target()
	var block: Vector3i = _interaction.target.block

	assert_bool(_interaction.break_target()).is_true()

	assert_int(_world.get_block_world(block.x, block.y, block.z)).is_equal(BlockTable.AIR)


func test_place_uses_the_block_selected_in_the_hotbar() -> void:
	await _look(-1.0)
	_interaction.hotbar.select(7)
	_interaction.update_target()
	var above: Vector3i = _interaction.target.block + _interaction.target.normal

	assert_bool(_interaction.place_target()).is_true()

	assert_int(_world.get_block_world(above.x, above.y, above.z)).is_equal(BlockTable.GLASS)


func test_interaction_before_setup_does_nothing() -> void:
	var scene: PackedScene = load("res://src/player/player.tscn")
	var player: Player = auto_free(scene.instantiate())
	add_child(player)
	var interaction: BlockInteraction = player.get_node("Interaction")

	assert_bool(interaction.break_target()).is_false()
	assert_bool(interaction.place_target()).is_false()


## A training boss [param distance] blocks along the view from the camera.
func _boss_along_view(distance: float) -> TrainingBoss:
	var camera: Camera3D = _player.get_node("Head/Camera")
	var boss: TrainingBoss = auto_free(TrainingBoss.new())
	boss.size = Vector3.ONE * 0.4
	add_child(boss)
	boss.global_position = camera.global_position - camera.global_basis.z * distance
	return boss


func _hold_primary(seconds: float) -> int:
	var dealt: int = 0
	for _tick: int in roundi(seconds * 60.0):
		_interaction.combat.update(1.0 / 60.0)
		dealt += _interaction.hold_primary(1.0 / 60.0)
	return dealt


func test_a_blow_at_a_boss_breaks_no_block() -> void:
	_interaction.inventory = Inventory.new()
	await _look(-1.2)
	_interaction.update_target()
	var block: Vector3i = _interaction.target.block
	var boss: TrainingBoss = _boss_along_view(_interaction.target.distance * 0.5)

	var dealt: int = _hold_primary(5.0)

	assert_int(_world.get_block_world(block.x, block.y, block.z)).is_equal(BlockTable.STONE)
	# One blow at once, then one every half second.
	assert_int(boss.blows).is_equal(10)
	assert_int(dealt).is_equal(10)


func test_a_block_closer_than_the_boss_is_broken_instead() -> void:
	_interaction.inventory = Inventory.new()
	_interaction.inventory.add(ItemTable.STONE_PICKAXE, 1)
	await _look(-1.2)
	_interaction.update_target()
	var block: Vector3i = _interaction.target.block
	var boss: TrainingBoss = _boss_along_view(_interaction.target.distance + 0.5)
	boss.size = Vector3.ONE * 0.2

	var ticks: int = 0
	while _world.get_block_world(block.x, block.y, block.z) != BlockTable.AIR and ticks < 120:
		_hold_primary(1.0 / 60.0)
		ticks += 1

	assert_int(_world.get_block_world(block.x, block.y, block.z)).is_equal(BlockTable.AIR)
	assert_int(boss.blows).is_equal(0)


## Turns the targeted floor block into the altar; returns its cell.
func _aim_at_altar() -> Vector3i:
	await _look(-1.0)
	_interaction.update_target()
	var cell: Vector3i = _interaction.target.block
	_world.set_block_world(cell.x, cell.y, cell.z, BlockTable.ALTAR)
	return cell


func test_survival_right_click_on_the_altar_uses_it_and_places_nothing() -> void:
	_interaction.inventory = Inventory.new()
	_interaction.inventory.add(BlockTable.DIRT, 5)
	var used: Array[Vector3i] = []
	_interaction.altar_used.connect(func(cell: Vector3i) -> void: used.append(cell))
	var altar: Vector3i = await _aim_at_altar()
	var above: Vector3i = altar + _interaction.target.normal

	assert_bool(_interaction.place_target()).is_false()

	assert_array(used).is_equal([altar] as Array[Vector3i])
	assert_int(_world.get_block_world(above.x, above.y, above.z)).is_equal(BlockTable.AIR)
	assert_int(_interaction.inventory.count_of(BlockTable.DIRT)).is_equal(5)


func test_creative_places_blocks_on_the_altar_like_on_any_block() -> void:
	var used: Array[Vector3i] = []
	_interaction.altar_used.connect(func(cell: Vector3i) -> void: used.append(cell))
	var altar: Vector3i = await _aim_at_altar()
	var above: Vector3i = altar + _interaction.target.normal

	assert_bool(_interaction.place_target()).is_true()

	assert_array(used).is_empty()
	assert_int(_world.get_block_world(above.x, above.y, above.z)).is_equal(_interaction.hotbar.selected_block())


func test_key_zero_selects_the_tenth_creative_slot() -> void:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_0
	key.pressed = true

	_interaction.call("_unhandled_input", key)

	assert_int(_interaction.hotbar.selected_index).is_equal(9)
	assert_int(_interaction.selected_item()).is_equal(BlockTable.FENCE)


func test_a_survival_hotbar_has_eight_slots() -> void:
	_interaction.inventory = Inventory.new()

	_interaction.hotbar.select(9)

	assert_int(_interaction.hotbar.slots).is_equal(Inventory.HOTBAR_SLOTS)
	assert_int(_interaction.hotbar.selected_index).is_equal(0)


func test_a_torch_from_the_inventory_stands_on_the_floor() -> void:
	_interaction.inventory = Inventory.new()
	_interaction.inventory.add(BlockTable.TORCH, 4)
	await _look(-1.0)
	_interaction.update_target()
	var above: Vector3i = _interaction.target.block + _interaction.target.normal

	assert_bool(_interaction.place_target()).is_true()

	assert_int(_world.get_block_world(above.x, above.y, above.z)).is_equal(BlockTable.TORCH)
	assert_int(_interaction.inventory.count_of(BlockTable.TORCH)).is_equal(3)


func test_breaking_the_wall_of_a_torch_gives_the_torch_back() -> void:
	_interaction.inventory = Inventory.new()
	await _look(-1.2)
	_interaction.update_target()
	var block: Vector3i = _interaction.target.block
	# A hole east of the target, with a torch leaning on the target to its west.
	_world.set_block_world(block.x + 1, block.y, block.z, BlockTable.TORCH_WEST)

	assert_bool(_interaction.hold_break(ItemTable.HAND_STONE_SECONDS)).is_true()

	assert_int(_world.get_block_world(block.x + 1, block.y, block.z)).is_equal(BlockTable.AIR)
	assert_int(_interaction.inventory.count_of(BlockTable.STONE)).is_equal(1)
	assert_int(_interaction.inventory.count_of(BlockTable.TORCH)).is_equal(1)


## A spawner with one wild boar standing along the view, at [code]_look(-0.6)[/code].
func _wild_boar_in_view() -> BoarSpawner:
	var spawner: BoarSpawner = auto_free(BoarSpawner.new())
	add_child(spawner)
	spawner.setup(_world, _player, DayCycle.new(), _interaction.inventory)
	spawner.spawn_at(Vector3(8.5, FLOOR_TOP, 6.85), BoarBrain.Form.DAY)
	_interaction.boars = spawner
	return spawner


func test_the_apple_soup_tames_the_aimed_boar_and_gives_the_bowl_back() -> void:
	_interaction.inventory = Inventory.new()
	_interaction.inventory.add(ItemTable.APPLE_SOUP, 2)
	var spawner: BoarSpawner = _wild_boar_in_view()
	var boar: Boar = spawner.boars[0]
	await _look(-0.6)

	assert_bool(_interaction.place_target()).is_true()

	assert_bool(boar.tamed).is_true()
	assert_array(spawner.pets).is_equal([boar] as Array[Boar])
	assert_int(_interaction.inventory.count_of(ItemTable.APPLE_SOUP)).is_equal(1)
	assert_int(_interaction.inventory.count_of(ItemTable.BOWL)).is_equal(1)
	# A tamed boar is no target: the next soup finds nothing.
	assert_bool(_interaction.place_target()).is_false()


func test_a_fifth_boar_is_not_tamed_and_the_player_is_told() -> void:
	_interaction.inventory = Inventory.new()
	_interaction.inventory.add(ItemTable.APPLE_SOUP, 1)
	var spawner: BoarSpawner = _wild_boar_in_view()
	for pet: int in BoarSpawner.MAX_PETS:
		spawner.restore_pet(Vector3(2.5 + pet, FLOOR_TOP, 14.5), BoarBrain.Form.DAY)
	var notices: Array[String] = []
	_interaction.notice.connect(func(text: String) -> void: notices.append(text))
	await _look(-0.6)

	assert_bool(_interaction.place_target()).is_false()

	assert_int(notices.size()).is_equal(1)
	assert_bool(spawner.boars[0].tamed).is_false()
	assert_int(_interaction.inventory.count_of(ItemTable.APPLE_SOUP)).is_equal(1)


func test_gems_are_placed_as_blocks_only_after_the_victory() -> void:
	_interaction.inventory = Inventory.new()
	_interaction.inventory.add(ItemTable.BORDER_GEM, 1)
	await _look(-1.0)
	_interaction.update_target()
	var above: Vector3i = _interaction.target.block + _interaction.target.normal

	assert_bool(_interaction.place_target()).is_false()
	assert_int(_world.get_block_world(above.x, above.y, above.z)).is_equal(BlockTable.AIR)

	_interaction.gems_placeable = true

	assert_bool(_interaction.place_target()).is_true()
	assert_int(_world.get_block_world(above.x, above.y, above.z)).is_equal(BlockTable.BORDER_GEM_BLOCK)
	assert_int(_interaction.inventory.count_of(ItemTable.BORDER_GEM)).is_equal(0)


## Survival with [param item] in the first slot, looking down at the floor with
## water on top of the block aimed at. Returns the water cell.
func _water_on_the_floor(item: int) -> Vector3i:
	_interaction.inventory = Inventory.new()
	_interaction.inventory.add(item, 1)
	await _look(-1.2)
	_interaction.update_target()
	var water: Vector3i = _interaction.target.block + Vector3i.UP
	_world.set_block_world(water.x, water.y, water.z, BlockTable.WATER)
	return water


func test_the_empty_bucket_targets_the_water_and_takes_it() -> void:
	var water: Vector3i = await _water_on_the_floor(ItemTable.EMPTY_BUCKET)
	_interaction.update_target()

	assert_vector(_interaction.target.block).is_equal(water)
	assert_bool(_interaction.place_target()).is_true()

	assert_int(_world.get_block_world(water.x, water.y, water.z)).is_equal(BlockTable.AIR)
	assert_int(_interaction.inventory.items[0]).is_equal(ItemTable.WATER_BUCKET)
	assert_int(_interaction.inventory.counts[0]).is_equal(1)


func test_the_empty_bucket_does_not_break_the_water() -> void:
	var water: Vector3i = await _water_on_the_floor(ItemTable.EMPTY_BUCKET)

	assert_bool(_interaction.hold_break(ItemTable.HAND_STONE_SECONDS)).is_false()

	assert_int(_world.get_block_world(water.x, water.y, water.z)).is_equal(BlockTable.WATER)
	assert_int(_interaction.inventory.count_of(BlockTable.WATER)).is_equal(0)


func test_the_empty_bucket_takes_nothing_from_a_dry_block() -> void:
	_interaction.inventory = Inventory.new()
	_interaction.inventory.add(ItemTable.EMPTY_BUCKET, 1)
	await _look(-1.2)
	_interaction.update_target()
	var block: Vector3i = _interaction.target.block

	assert_bool(_interaction.place_target()).is_false()

	assert_int(_world.get_block_world(block.x, block.y, block.z)).is_equal(BlockTable.STONE)
	assert_int(_interaction.inventory.items[0]).is_equal(ItemTable.EMPTY_BUCKET)


func test_the_water_bucket_pours_on_the_face_and_empties() -> void:
	_interaction.inventory = Inventory.new()
	_interaction.inventory.add(ItemTable.WATER_BUCKET, 1)
	await _look(-1.2)
	_interaction.update_target()
	var poured: Vector3i = _interaction.target.block + _interaction.target.normal

	assert_bool(_interaction.place_target()).is_true()

	assert_int(_world.get_block_world(poured.x, poured.y, poured.z)).is_equal(BlockTable.WATER)
	assert_int(_interaction.inventory.items[0]).is_equal(ItemTable.EMPTY_BUCKET)


func test_the_water_bucket_does_not_pour_into_water() -> void:
	var water: Vector3i = await _water_on_the_floor(ItemTable.WATER_BUCKET)
	_interaction.update_target()

	assert_vector(_interaction.target.block).is_equal(water + Vector3i.DOWN)
	assert_bool(_interaction.place_target()).is_false()

	assert_int(_interaction.inventory.items[0]).is_equal(ItemTable.WATER_BUCKET)
