extends GdUnitTestSuite

## The journey across a save: what the TRIP section brings back into the game.

const GAME_SCENE: String = "res://src/game.tscn"
const TEST_PATH: String = "user://gdunit_journey_flow.sav"

var _runner: GdUnitSceneRunner
var _game: Node
var _world: World
var _player: Player


func before_test() -> void:
	SaveSystem.save_path = TEST_PATH


func after_test() -> void:
	get_tree().paused = false
	for path: String in [TEST_PATH, TEST_PATH + SaveSystem.TEMPORARY_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	SaveSystem.save_path = SaveSystem.DEFAULT_SAVE_PATH


func _start(state: WorldSave) -> void:
	state.world_seed = 1234
	state.survival = true
	SaveSystem.request_world(state)
	_runner = scene_runner(GAME_SCENE)
	_game = _runner.scene()
	_world = _game.get_node("World")
	_player = _game.get_node("Player")
	while not _world.is_ready_to_play():
		await get_tree().process_frame
	for _tick: int in 10:
		await get_tree().physics_frame


## A journey saved with the gems on the altar and the giant still standing.
func _gems_placed() -> WorldSave:
	var state: WorldSave = WorldSave.new()
	state.dragon_defeated = true
	state.gems_placed = true
	state.play_seconds = 600
	return state


func _arena() -> DragonArena:
	return _game.get_node("DragonArena")


func _spawner() -> BearerSpawner:
	return _game.get_node("BearerSpawner")


func _teleport_near_the_altar() -> void:
	var altar: Vector3i = _world.altar_position()
	_player.teleport(Vector3(altar.x + 0.5, altar.y, altar.z + 3.5))
	for _tick: int in 3:
		await get_tree().physics_frame


func test_a_new_journey_starts_from_nothing() -> void:
	await _start(WorldSave.new())

	assert_bool(_arena().defeated).is_false()
	assert_bool(_spawner().summoned).is_false()
	assert_float(_game.get("play_seconds")).is_less(1.0)


func test_a_defeated_dragon_does_not_wake_after_reloading() -> void:
	var state: WorldSave = WorldSave.new()
	state.dragon_defeated = true
	await _start(state)
	var center: Vector3i = _world.arena_center()

	_player.teleport(Vector3(center.x + 0.5, center.y + 1.0, center.z + 0.5))
	for _tick: int in 3:
		await get_tree().physics_frame

	assert_bool(_arena().defeated).is_true()
	assert_object(_arena().dragon).is_null()


func test_the_giant_comes_back_near_the_altar_and_its_defeat_brings_victory() -> void:
	await _start(_gems_placed())
	var altar: Altar = _game.get("altar")
	assert_bool(altar.placed).is_true()
	assert_object(_spawner().bearer).is_null()
	assert_float(_game.get("play_seconds")).is_greater_equal(600.0)

	await _teleport_near_the_altar()
	var bearer: WorldBearer = _spawner().bearer
	assert_object(bearer).is_not_null()
	assert_int(bearer.health).is_equal(WorldBearer.MAX_HEALTH)

	bearer.take_hit(WorldBearer.MAX_HEALTH)
	var victory: VictoryScreen = _game.get_node("VictoryLayer/Victory")
	assert_bool(victory.visible).is_true()
	assert_bool(get_tree().paused).is_true()
	assert_str((victory.get_node("%Time") as Label).text).is_equal("Tempo di gioco: 10 min 00 s")

	victory.continue_requested.emit()
	assert_bool(victory.visible).is_false()
	assert_bool(get_tree().paused).is_false()
	var inventory: Inventory = _game.get("inventory")
	for gem: int in Altar.GEMS:
		assert_int(inventory.count_of(gem)).is_equal(1)
	assert_bool((_game.get_node("Player/Interaction") as BlockInteraction).gems_placeable).is_true()


func test_saving_keeps_the_journey_and_the_time() -> void:
	await _start(_gems_placed())
	await _teleport_near_the_altar()
	_spawner().bearer.take_hit(WorldBearer.MAX_HEALTH)
	(_game.get_node("VictoryLayer/Victory") as VictoryScreen).continue_requested.emit()

	(_game.get_node("PauseLayer/Pause") as PauseMenu).save_requested.emit()

	var saved: WorldSave = SaveSystem.read()
	assert_bool(saved.dragon_defeated).is_true()
	assert_bool(saved.gems_placed).is_true()
	assert_bool(saved.bearer_defeated).is_true()
	assert_int(saved.play_seconds).is_between(600, 601)
	assert_int(saved.gifts_pending).is_equal(0)


func test_a_defeated_giant_never_comes_back_after_reloading() -> void:
	var state: WorldSave = _gems_placed()
	state.bearer_defeated = true
	await _start(state)

	await _teleport_near_the_altar()

	assert_object(_spawner().bearer).is_null()
	assert_bool((_game.get_node("VictoryLayer/Victory") as VictoryScreen).visible).is_false()


func test_a_journey_won_before_the_5d_brings_the_gems_on_loading() -> void:
	var state: WorldSave = _gems_placed()
	state.bearer_defeated = true
	state.gifts_pending = VictoryGifts.ALL
	await _start(state)

	var inventory: Inventory = _game.get("inventory")
	for gem: int in Altar.GEMS:
		assert_int(inventory.count_of(gem)).is_equal(1)
	assert_bool((_game.get_node("Player/Interaction") as BlockInteraction).gems_placeable).is_true()


func test_a_player_saved_under_the_world_starts_again_from_the_start() -> void:
	var state: WorldSave = WorldSave.new()
	state.has_player_position = true
	state.player_position = Vector3(130.5, 0.0, 126.5)
	await _start(state)

	var start: Vector3 = _world.spawn_point()
	assert_float(Vector2(_player.global_position.x - start.x, _player.global_position.z - start.z).length()).is_less(0.01)
	assert_float(_player.global_position.y).is_greater(start.y - 0.5)
	assert_str((_game.get_node("Hud/Message") as Label).text).contains("dentro il terreno")

