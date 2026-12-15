extends GdUnitTestSuite

const GAME_SCENE: String = "res://src/game.tscn"
const TEST_PATH: String = "user://gdunit_survival_flow.sav"

var _runner: GdUnitSceneRunner
var _game: Node
var _world: World
var _player: Player
var _interaction: BlockInteraction
var _head: Node3D


func before_test() -> void:
	SaveSystem.save_path = TEST_PATH
	var state: WorldSave = WorldSave.new()
	state.world_seed = 1234
	state.survival = true
	SaveSystem.request_world(state)
	_runner = scene_runner(GAME_SCENE)
	_game = _runner.scene()
	_world = _game.get_node("World")
	_player = _game.get_node("Player")
	_interaction = _game.get_node("Player/Interaction")
	_head = _game.get_node("Player/Head")
	while not _world.is_ready_to_play():
		await get_tree().process_frame
	for _tick: int in 45:
		await get_tree().physics_frame


func after_test() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	for path: String in [TEST_PATH, TEST_PATH + SaveSystem.TEMPORARY_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	SaveSystem.save_path = SaveSystem.DEFAULT_SAVE_PATH


func _inventory() -> Inventory:
	return _game.get("inventory")


func _health() -> Health:
	return _game.get("health")


func _hunger() -> Hunger:
	return _game.get("hunger")


func _look_down() -> void:
	_head.rotation = Vector3(-1.1, 0.0, 0.0)
	await get_tree().process_frame
	_interaction.update_target()


func test_survival_starts_with_full_health_and_an_empty_inventory() -> void:
	assert_int(_health().points).is_equal(Health.MAX)
	assert_int(_inventory().count_of(BlockTable.DIRT)).is_equal(0)
	assert_bool((_game.get_node("Hud/Health") as Control).visible).is_true()
	assert_int(_hunger().points).is_equal(Hunger.MAX)
	assert_bool((_game.get_node("Hud/Hunger") as Control).visible).is_true()


func test_breaking_takes_time_and_collects_the_drop() -> void:
	await _look_down()
	var cell: Vector3i = _interaction.target.block
	var block: int = _world.data.get_block_world(cell.x, cell.y, cell.z)
	var needed: float = ItemTable.break_seconds(block, ItemTable.NONE)

	assert_bool(_interaction.hold_break(needed * 0.5)).is_false()
	assert_int(_world.data.get_block_world(cell.x, cell.y, cell.z)).is_equal(block)
	assert_bool(_interaction.hold_break(needed * 0.6)).is_true()

	assert_int(_world.data.get_block_world(cell.x, cell.y, cell.z)).is_equal(BlockTable.AIR)
	assert_int(_inventory().count_of(ItemTable.drop_of(block))).is_equal(1)


## Puts a wall two blocks ahead at eye height and aims at it.
func _aim_at_wall() -> Vector3i:
	var support: Vector3i = Vector3i(_player.global_position.floor()) + Vector3i(0, 1, -2)
	_world.manager.set_block(support.x, support.y, support.z, BlockTable.STONE)
	_world.manager.set_block(support.x, support.y, support.z + 1, BlockTable.AIR)
	_head.rotation = Vector3.ZERO
	await get_tree().process_frame
	_interaction.update_target()
	return _interaction.target.block + _interaction.target.normal


func test_placing_uses_the_selected_stack() -> void:
	_inventory().add(BlockTable.PLANKS, 2)
	var cell: Vector3i = await _aim_at_wall()

	assert_bool(_interaction.place_target()).is_true()

	assert_int(_world.data.get_block_world(cell.x, cell.y, cell.z)).is_equal(BlockTable.PLANKS)
	assert_int(_inventory().count_of(BlockTable.PLANKS)).is_equal(1)


func test_placing_with_an_empty_slot_does_nothing() -> void:
	var cell: Vector3i = await _aim_at_wall()

	assert_bool(_interaction.place_target()).is_false()
	assert_int(_world.data.get_block_world(cell.x, cell.y, cell.z)).is_equal(BlockTable.AIR)


func test_a_crafted_bucket_takes_water_and_pours_it_back() -> void:
	_inventory().add(BlockTable.PLANKS, 3)
	var crafted: bool = false
	for recipe: Recipe in Recipe.all():
		if recipe.output_item == ItemTable.EMPTY_BUCKET:
			crafted = recipe.craft(_inventory())
	var cell: Vector3i = await _aim_at_wall()
	_world.manager.set_block(cell.x, cell.y, cell.z, BlockTable.WATER)

	assert_bool(crafted).is_true()
	assert_bool(_interaction.place_target()).is_true()
	assert_int(_world.data.get_block_world(cell.x, cell.y, cell.z)).is_equal(BlockTable.AIR)
	assert_int(_inventory().count_of(ItemTable.WATER_BUCKET)).is_equal(1)

	assert_bool(_interaction.place_target()).is_true()
	assert_int(_world.data.get_block_world(cell.x, cell.y, cell.z)).is_equal(BlockTable.WATER)
	assert_int(_inventory().count_of(ItemTable.EMPTY_BUCKET)).is_equal(1)


func test_a_tool_cannot_be_placed() -> void:
	_inventory().add(ItemTable.STONE_PICKAXE, 1)
	await _aim_at_wall()

	assert_bool(_interaction.place_target()).is_false()
	assert_int(_inventory().count_of(ItemTable.STONE_PICKAXE)).is_equal(1)



func test_right_click_eats_the_selected_food() -> void:
	_inventory().add(ItemTable.APPLE, 2)
	var cell: Vector3i = await _aim_at_wall()
	_hunger().restore(10)

	assert_bool(_interaction.place_target()).is_true()

	assert_int(_hunger().points).is_equal(14)
	assert_int(_inventory().count_of(ItemTable.APPLE)).is_equal(1)
	assert_int(_world.data.get_block_world(cell.x, cell.y, cell.z)).is_equal(BlockTable.AIR)
	assert_str((_game.get_node("Hud/Hunger") as StatBar).label_text()).is_equal("Fame 14/20")


func test_food_is_not_eaten_on_a_full_stomach() -> void:
	_inventory().add(ItemTable.BOAR_MEAT, 1)
	await _aim_at_wall()

	assert_bool(_interaction.place_target()).is_false()

	assert_int(_hunger().points).is_equal(Hunger.MAX)
	assert_int(_inventory().count_of(ItemTable.BOAR_MEAT)).is_equal(1)


func test_one_broken_leaf_block_in_eight_gives_an_apple() -> void:
	await _aim_at_wall()
	var cell: Vector3i = _interaction.target.block
	_interaction.rng.seed = 5
	var expected: RandomNumberGenerator = RandomNumberGenerator.new()
	expected.seed = 5
	var apples: int = 0

	for _leaf: int in 40:
		_world.manager.set_block(cell.x, cell.y, cell.z, BlockTable.LEAVES)
		assert_bool(_interaction.hold_break(1.0)).is_true()
		if expected.randi_range(0, ItemTable.APPLE_ONE_IN - 1) == 0:
			apples += 1

	assert_int(apples).is_greater(0)
	assert_int(apples).is_less(40)
	assert_int(_inventory().count_of(ItemTable.APPLE)).is_equal(apples)
	assert_int(_inventory().count_of(BlockTable.LEAVES)).is_equal(0)


func test_hunger_drains_while_playing_and_blocks_regeneration() -> void:
	_player.landed.emit(6.0)
	_hunger().restore(9)
	var health_before: int = _health().points

	_game.call("_process", Hunger.DRAIN_SECONDS)

	assert_int(_hunger().points).is_equal(8)
	assert_int(_health().points).is_equal(health_before)


func test_pickaxe_breaks_stone_faster() -> void:
	_inventory().add(ItemTable.STONE_PICKAXE, 1)
	await _aim_at_wall()
	var wall: Vector3i = _interaction.target.block

	assert_bool(_interaction.hold_break(ItemTable.STONE_PICKAXE_STONE_SECONDS + 0.01)).is_true()

	assert_int(_world.data.get_block_world(wall.x, wall.y, wall.z)).is_equal(BlockTable.AIR)
	assert_int(_inventory().count_of(BlockTable.STONE)).is_equal(1)


func test_a_long_fall_hurts_and_death_respawns_at_the_start() -> void:
	_player.landed.emit(8.0)
	assert_int(_health().points).is_equal(Health.MAX - 5)

	_hunger().restore(3)
	_player.landed.emit(40.0)
	var death: DeathScreen = _game.get_node("DeathLayer/Death")
	assert_bool(death.visible).is_true()
	assert_bool(get_tree().paused).is_true()

	_inventory().add(BlockTable.SAND, 3)
	death.respawn_requested.emit()

	assert_bool(death.visible).is_false()
	assert_bool(get_tree().paused).is_false()
	assert_int(_health().points).is_equal(Health.MAX)
	assert_vector(_player.global_position).is_equal(_world.spawn_point())
	assert_int(_hunger().points).is_equal(Hunger.MAX)
	assert_int(_inventory().count_of(BlockTable.SAND)).is_equal(3)


## The cell of a lake whose neighbour at x + 1 is a bank one can climb.
func _lake_edge() -> Vector3i:
	var level: int = TerrainGenerator.WATER_LEVEL
	var side: int = _world.chunks_per_side * ChunkData.SIZE_X
	for z: int in side:
		for x: int in range(2, side - 3):
			if _world.data.get_block_world(x, level, z) != BlockTable.WATER:
				continue
			var bank_top: int = _world.data.surface_height(x + 1, z)
			if _world.data.get_block_world(x + 1, level, z) != BlockTable.WATER and bank_top - level in [0, 1]:
				return Vector3i(x, level, z)
	return Vector3i(-1, -1, -1)


func test_falling_into_a_lake_does_no_harm_and_one_swims_out_on_the_bank() -> void:
	var edge: Vector3i = _lake_edge()
	assert_int(edge.x).is_greater(0)
	_player.human_controlled = false
	_player.teleport(Vector3(edge) + Vector3(0.5, 20.0, 0.5))
	for _tick: int in 120:
		await get_tree().physics_frame
	assert_bool(_player.in_water).is_true()
	assert_int(_health().points).is_equal(Health.MAX)

	_player.yaw = 0.0
	_player.wish_move = Vector2.RIGHT
	_player.wish_jump = true
	var ashore: bool = false
	for _tick: int in 120:
		await get_tree().physics_frame
		if _player.is_on_floor() and not _player.in_water:
			ashore = true
			break

	assert_bool(ashore).is_true()
	assert_int(_health().points).is_equal(Health.MAX)


func test_drowning_shows_the_air_bar_kills_and_respawn_fills_the_air() -> void:
	var air: Air = _game.get("air")
	var bar: Control = _game.get_node("Hud/Air")
	var death: DeathScreen = _game.get_node("DeathLayer/Death")
	assert_bool(bar.visible).is_false()
	# A column of still water, deeper than the player is tall.
	_player.human_controlled = false
	var feet: Vector3i = Vector3i(_player.global_position.floor())
	for y: int in range(feet.y, feet.y + 4):
		_world.manager.set_block(feet.x, y, feet.z, BlockTable.WATER)
	_player.teleport(Vector3(feet) + Vector3(0.5, 0.0, 0.5))
	_health().restore(1)

	Engine.time_scale = 4.0
	var frames: int = 0
	while air.is_full() and frames < 2000:
		await get_tree().process_frame
		frames += 1
	assert_bool(bar.visible).is_true()
	while not death.visible and frames < 20000:
		await get_tree().process_frame
		frames += 1
	Engine.time_scale = 1.0

	assert_int(air.points).is_equal(0)
	assert_bool(death.visible).is_true()
	death.respawn_requested.emit()
	assert_int(air.points).is_equal(Air.MAX)
	assert_bool(bar.visible).is_false()
	assert_int(_health().points).is_equal(Health.MAX)


func test_the_arena_wakes_the_dragon_whose_dive_hurts_and_respawn_calms_it() -> void:
	var arena: DragonArena = _game.get_node("DragonArena")
	var center: Vector3i = _world.arena_center()
	assert_int(_world.data.get_block_world(center.x, center.y, center.z)).is_equal(BlockTable.ARENA_STONE)
	assert_object(arena.dragon).is_null()

	_player.teleport(Vector3(center.x + 0.5, center.y + 1.0, center.z + 0.5))
	for _tick: int in 3:
		await get_tree().physics_frame
	var dragon: Dragon = arena.dragon
	assert_object(dragon).is_not_null()

	dragon.brain.hit_player.emit(DragonBrain.DIVE_DAMAGE, Vector3(DragonBrain.PUSH_SPEED, DragonBrain.PUSH_LIFT, 0.0))
	assert_int(_health().points).is_equal(Health.MAX - DragonBrain.DIVE_DAMAGE)

	_player.landed.emit(40.0)
	(_game.get_node("DeathLayer/Death") as DeathScreen).respawn_requested.emit()

	assert_object(arena.dragon).is_null()
	await get_tree().physics_frame
	assert_bool(is_instance_valid(dragon)).is_false()
	assert_object(arena.dragon).is_null()


func test_the_altar_lists_missing_gems_then_takes_all_seven() -> void:
	var wall: Vector3i = await _aim_at_wall() - _interaction.target.normal
	_world.manager.set_block(wall.x, wall.y, wall.z, BlockTable.ALTAR)
	var message: Label = _game.get_node("Hud/Message")
	for gem: int in Altar.GEMS.slice(1):
		_inventory().add(gem, 1)

	_interaction.place_target()
	assert_bool(message.visible).is_true()
	assert_str(message.text).is_equal("Manca: Rubino")

	_inventory().add(ItemTable.RUBY, 1)
	_interaction.place_target()

	assert_str(message.text).is_equal("Le 7 gemme sono posate sull'altare")
	var altar: Altar = _game.get("altar")
	assert_bool(altar.placed).is_true()
	assert_array(Altar.missing_gems(_inventory())).is_equal(Altar.GEMS)
	assert_int(_world.data.get_block_world(wall.x, wall.y, wall.z + 1)).is_equal(BlockTable.AIR)


func test_placing_the_gems_brings_out_the_world_bearer_and_respawn_takes_it_away() -> void:
	var spawner: BearerSpawner = _game.get_node("BearerSpawner")
	var cell: Vector3i = _world.altar_position()
	assert_int(_world.data.get_block_world(cell.x, cell.y, cell.z)).is_equal(BlockTable.ALTAR)
	for gem: int in Altar.GEMS:
		_inventory().add(gem, 1)
	var altar: Altar = _game.get("altar")

	altar.offer(_inventory(), cell)
	var bearer: WorldBearer = spawner.bearer
	assert_object(bearer).is_not_null()
	assert_vector(bearer.feet()).is_equal(Vector3(cell) + BearerSpawner.SPAWN_OFFSET)

	bearer.hit_player.emit(WorldBearer.STRIKE_DAMAGE, Vector3.UP)
	assert_int(_health().points).is_equal(Health.MAX - WorldBearer.STRIKE_DAMAGE)
	_player.landed.emit(40.0)
	(_game.get_node("DeathLayer/Death") as DeathScreen).respawn_requested.emit()
	await get_tree().physics_frame

	assert_bool(is_instance_valid(bearer)).is_false()
	assert_object(spawner.bearer).is_null()
	assert_bool(altar.placed).is_true()


func test_save_keeps_health_and_inventory() -> void:
	_inventory().add(ItemTable.WOODEN_PICKAXE, 1)
	_inventory().add(BlockTable.LOG, 12)
	_player.landed.emit(6.0)
	_hunger().restore(11)

	(_game.get_node("PauseLayer/Pause") as PauseMenu).save_requested.emit()

	var saved: WorldSave = SaveSystem.read()
	assert_bool(saved.survival).is_true()
	assert_int(saved.health).is_equal(Health.MAX - 3)
	assert_int(saved.hunger).is_equal(11)
	assert_array(saved.inventory_items).is_equal(_inventory().items)
	assert_array(saved.inventory_counts).is_equal(_inventory().counts)


func _boars() -> BoarSpawner:
	return _game.get_node("BoarSpawner")


func test_a_boar_struck_with_the_stone_sword_leaves_its_meat() -> void:
	_inventory().add(ItemTable.STONE_SWORD, 1)
	_head.rotation = Vector3.ZERO
	var feet: Vector3 = _player.global_position + Vector3(0.0, 0.0, -2.0)
	# Flat ground between the player and the boar.
	var ground: Vector3i = Vector3i(feet.floor())
	for z: int in range(ground.z - 1, ground.z + 2):
		_world.manager.set_block(ground.x, ground.y - 1, z, BlockTable.STONE)
		for y: int in range(ground.y, ground.y + 3):
			_world.manager.set_block(ground.x, y, z, BlockTable.AIR)
	var boar: Boar = _boars().spawn_at(feet, BoarBrain.Form.DAY)
	var eye: Vector3 = (_game.get_node("Player/Head/Camera") as Camera3D).global_position
	var middle: Vector3 = boar.hitbox().get_center()
	_head.rotation = Vector3(atan2(middle.y - eye.y, eye.z - middle.z), 0.0, 0.0)

	assert_int(_interaction.hold_primary(0.016)).is_equal(Combat.STONE_SWORD_DAMAGE)
	_interaction.combat.update(Combat.COOLDOWN)
	assert_int(_interaction.hold_primary(0.016)).is_equal(Combat.STONE_SWORD_DAMAGE)

	assert_bool(boar.is_hittable()).is_false()
	assert_int(_inventory().count_of(ItemTable.BOAR_MEAT)).is_equal(1)
	assert_array(_boars().boars).is_empty()


func test_a_boar_blow_hurts_and_respawn_takes_the_boars_away() -> void:
	var boar: Boar = _boars().spawn_at(_player.global_position + Vector3(0.0, 0.0, -0.8), BoarBrain.Form.NIGHT)
	for _tick: int in 3:
		await get_tree().physics_frame

	assert_int(_health().points).is_equal(Health.MAX - BoarBrain.NIGHT_DAMAGE)

	_player.landed.emit(40.0)
	(_game.get_node("DeathLayer/Death") as DeathScreen).respawn_requested.emit()

	assert_array(_boars().boars).is_empty()
	await get_tree().process_frame
	assert_bool(is_instance_valid(boar)).is_false()


func test_no_boar_comes_out_while_the_dragon_is_awake() -> void:
	var center: Vector3i = _world.arena_center()
	assert_bool(_boars().blocked).is_false()

	_player.teleport(Vector3(center.x + 0.5, center.y + 1.0, center.z + 0.5))
	for _tick: int in 3:
		await get_tree().physics_frame
	await get_tree().process_frame

	assert_bool(_boars().blocked).is_true()
	_boars().call("_physics_process", BoarSpawner.SPAWN_SECONDS)
	assert_array(_boars().boars).is_empty()


func test_the_apple_soup_tames_a_boar_that_is_saved_and_stays_after_a_death() -> void:
	_inventory().add(ItemTable.APPLE_SOUP, 1)
	_head.rotation = Vector3.ZERO
	var feet: Vector3 = _player.global_position + Vector3(0.0, 0.0, -2.0)
	var ground: Vector3i = Vector3i(feet.floor())
	for z: int in range(ground.z - 1, ground.z + 2):
		_world.manager.set_block(ground.x, ground.y - 1, z, BlockTable.STONE)
		for y: int in range(ground.y, ground.y + 3):
			_world.manager.set_block(ground.x, y, z, BlockTable.AIR)
	var boar: Boar = _boars().spawn_at(feet, BoarBrain.Form.NIGHT)
	var eye: Vector3 = (_game.get_node("Player/Head/Camera") as Camera3D).global_position
	var middle: Vector3 = boar.hitbox().get_center()
	_head.rotation = Vector3(atan2(middle.y - eye.y, eye.z - middle.z), 0.0, 0.0)

	assert_bool(_interaction.place_target()).is_true()

	assert_bool(boar.tamed).is_true()
	assert_int(_inventory().count_of(ItemTable.BOWL)).is_equal(1)
	_player.landed.emit(40.0)
	(_game.get_node("DeathLayer/Death") as DeathScreen).respawn_requested.emit()
	assert_array(_boars().pets).is_equal([boar] as Array[Boar])
	(_game.get_node("PauseLayer/Pause") as PauseMenu).save_requested.emit()
	var saved: WorldSave = SaveSystem.read()
	assert_array(Array(saved.pet_forms)).is_equal([BoarBrain.Form.NIGHT])
	assert_vector(saved.pet_feet[0]).is_equal_approx(boar.feet(), Vector3.ONE * 0.001)


func test_there_is_no_flight_in_survival() -> void:
	_player.set_flying(true)

	assert_bool(_player.can_fly).is_false()
	assert_bool(_player.flying).is_false()
