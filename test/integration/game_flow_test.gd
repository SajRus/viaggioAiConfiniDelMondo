extends GdUnitTestSuite

const GAME_SCENE: String = "res://src/game.tscn"
const TEST_PATH: String = "user://gdunit_game_flow.sav"

var _runner: GdUnitSceneRunner
var _world: World
var _player: Player
var _interaction: BlockInteraction
var _head: Node3D


func before_test() -> void:
	SaveSystem.save_path = TEST_PATH
	var state: WorldSave = WorldSave.new()
	state.world_seed = 1234
	SaveSystem.request_world(state)
	_runner = scene_runner(GAME_SCENE)
	var game: Node = _runner.scene()
	_world = game.get_node("World")
	_player = game.get_node("Player")
	_interaction = game.get_node("Player/Interaction")
	_head = game.get_node("Player/Head")
	while not _world.is_ready_to_play():
		await get_tree().process_frame
	await _settle()


func after_test() -> void:
	get_tree().paused = false
	for path: String in [TEST_PATH, TEST_PATH + SaveSystem.TEMPORARY_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	SaveSystem.save_path = SaveSystem.DEFAULT_SAVE_PATH


func test_the_loading_screen_shows_the_title_image_and_goes_away() -> void:
	var game: Node = _runner.scene()
	var splash: TextureRect = game.get_node("Hud/LoadingScreen/Splash")

	assert_str(splash.texture.resource_path).is_equal("res://assets/sfondo_iniziale.jpg")
	assert_bool((game.get_node("Hud/LoadingScreen") as Control).visible).is_false()
	assert_bool((game.get_node("Hud/Loading") as Control).visible).is_false()


func _settle() -> void:
	for _tick: int in 45:
		await get_tree().physics_frame


func _look_down() -> void:
	_head.rotation = Vector3(-1.1, 0.0, 0.0)
	await get_tree().process_frame
	_interaction.update_target()


func _chunk_index_of(cell: Vector3i) -> int:
	return (cell.x >> WorldData.CHUNK_BITS) + _world.chunks_per_side * (cell.z >> WorldData.CHUNK_BITS)


func _assert_rebuilt(cell: Vector3i) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var index: int = _chunk_index_of(cell)
	var mesher: ChunkMesher = ChunkMesher.new(BlockRegistry)
	assert_bool(
		VoxelAudit.node_matches_chunk(_world.chunk_nodes()[index], _world.data.chunks[index], mesher)
	).is_true()


func test_game_starts_with_the_player_on_the_ground() -> void:
	assert_bool(_player.is_on_floor()).is_true()
	assert_int(_world.chunk_nodes().size()).is_equal(256)


func test_the_compass_shows_heading_and_position() -> void:
	var compass: Label = _runner.scene().get_node("Hud/Compass")
	_player.yaw = -PI * 0.5

	await get_tree().process_frame
	await get_tree().process_frame

	assert_str(compass.text).is_equal(Compass.text(-PI * 0.5, _player.global_position))
	assert_str(compass.text).starts_with("Est · ")
	assert_int(compass.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_f_starts_the_flight_in_creative_and_the_compass_says_so() -> void:
	var compass: Label = _runner.scene().get_node("Hud/Compass")
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_F
	key.pressed = true

	_player.call("_unhandled_input", key)
	# The compass is rewritten in the game's next frame, whichever runs first.
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame

	assert_bool(_player.can_fly).is_true()
	assert_bool(_player.flying).is_true()
	assert_str(compass.text).ends_with(" · in volo")


func test_the_day_moves_on_while_playing_and_is_saved() -> void:
	var day_night: DayNight = _runner.scene().get_node("DayNight")
	var start: float = day_night.cycle.seconds
	assert_float(start).is_between(DayCycle.START, DayCycle.START + 5.0)

	for _frame: int in 10:
		await get_tree().process_frame

	assert_float(day_night.cycle.seconds).is_greater(start)
	day_night.cycle.seconds = 1000.0
	(_runner.scene().get_node("PauseLayer/Pause") as PauseMenu).save_requested.emit()
	assert_int(SaveSystem.read().day_seconds).is_equal(1000)


func test_no_dragon_wakes_in_creative() -> void:
	var arena: DragonArena = _runner.scene().get_node("DragonArena")
	var center: Vector3i = _world.arena_center()

	_player.teleport(Vector3(center.x + 0.5, center.y + 1.0, center.z + 0.5))
	await _settle()

	assert_object(arena.dragon).is_null()
	assert_array(get_tree().get_nodes_in_group(Boss.GROUP)).is_empty()



func test_no_boar_comes_out_in_creative() -> void:
	var boars: BoarSpawner = _runner.scene().get_node("BoarSpawner")

	boars.call("_physics_process", BoarSpawner.SPAWN_SECONDS * 2.0)

	assert_array(boars.boars).is_empty()
	assert_int(boars.get_child_count()).is_equal(0)

func test_breaking_a_block_updates_data_mesh_and_collision() -> void:
	await _look_down()
	var cell: Vector3i = _interaction.target.block

	assert_bool(_interaction.break_target()).is_true()
	await _assert_rebuilt(cell)

	assert_int(_world.data.get_block_world(cell.x, cell.y, cell.z)).is_equal(BlockTable.AIR)


func test_placing_a_block_updates_data_mesh_and_collision() -> void:
	var support: Vector3i = Vector3i(_player.global_position.floor()) + Vector3i(0, 1, -2)
	_world.manager.set_block(support.x, support.y, support.z, BlockTable.STONE)
	_world.manager.set_block(support.x, support.y, support.z + 1, BlockTable.AIR)
	_head.rotation = Vector3.ZERO
	await get_tree().process_frame
	_interaction.update_target()
	_interaction.hotbar.select(6)
	var cell: Vector3i = _interaction.target.block + _interaction.target.normal

	assert_bool(_interaction.place_target()).is_true()
	await _assert_rebuilt(cell)

	assert_int(_world.data.get_block_world(cell.x, cell.y, cell.z)).is_equal(BlockTable.PLANKS)


func test_player_falls_when_the_block_under_the_feet_is_removed() -> void:
	var feet: Vector3 = _player.global_position
	var column: Vector3i = Vector3i(feet.floor())
	var height_before: float = feet.y
	for offset_z: int in range(-1, 2):
		for offset_x: int in range(-1, 2):
			var y: int = _world.data.surface_height(column.x + offset_x, column.z + offset_z)
			_world.manager.set_block(column.x + offset_x, y, column.z + offset_z, BlockTable.AIR)

	await _settle()

	assert_float(_player.global_position.y).is_less(height_before - 0.5)
