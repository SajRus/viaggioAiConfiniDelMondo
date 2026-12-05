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
