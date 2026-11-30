extends Node

## Frame times during the two fights of the 5b, at 1080p: 30 s with the dragon
## over its arena, then 30 s with the world-bearer chasing the player near the
## altar. The player stands still and never dies; the camera follows the boss.

enum Fight { DRAGON, GIANT, DONE }

const GAME_SCENE: String = "res://src/game.tscn"
const NO_VSYNC_ARGUMENT: String = "--no-vsync"
const LOG_PATH: String = "user://fight_perf_log.csv"
const WORLD_SEED: int = 1234
const WARMUP_FRAMES: int = 60
const FIGHT_USEC: int = 30000000
## Where the player waits for the giant, from the altar block.
const GIANT_WAIT_OFFSET: Vector3 = Vector3(0.5, 0.0, 12.5)
const BOSS_MIDDLE_HEIGHT: float = 1.5
const USEC_PER_SECOND: float = 1000000.0
const USEC_PER_MILLISECOND: float = 1000.0
# With vsync a frame lasting one and a half periods has missed a refresh.
const MISSED_FRAME_USEC: int = 25000
const TARGET_WINDOW_SIZE: Vector2i = Vector2i(1920, 1080)

var _game: Node
var _world: World
var _player: Player
var _camera: Camera3D
var _arena: DragonArena
var _spawner: BearerSpawner
var _fight: Fight = Fight.DRAGON
var _running: bool = false
var _warmup_left: int = WARMUP_FRAMES
var _start_usec: int = 0
var _last_usec: int = 0
var _frames: PackedInt64Array = PackedInt64Array()
## Measured frames with the boss on the field.
var _boss_frames: int = 0


func _ready() -> void:
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = TARGET_WINDOW_SIZE
	# macOS can resize the window to the whole screen: the scene still renders
	# at 1080p and is scaled to the window.
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	get_window().content_scale_size = TARGET_WINDOW_SIZE
	if NO_VSYNC_ARGUMENT in OS.get_cmdline_user_args():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	var state: WorldSave = WorldSave.new()
	state.world_seed = WORLD_SEED
	state.survival = true
	SaveSystem.request_world(state)
	var scene: PackedScene = load(GAME_SCENE)
	_game = scene.instantiate()
	add_child(_game)
	_world = _game.get_node("World")
	_player = _game.get_node("Player")
	_camera = _game.get_node("Player/Head/Camera")
	_arena = _game.get_node("DragonArena")
	_spawner = _game.get_node("BearerSpawner")
	_world.loaded.connect(_on_world_loaded)


func _process(_delta: float) -> void:
	if not _running:
		return
	# The fights must not end in the death screen, which pauses the game.
	var health: Health = _game.get("health")
	health.restore()
	var boss_on_field: bool = _aim_at_boss()
	var now: int = Time.get_ticks_usec()
	if _warmup_left > 0:
		_warmup_left -= 1
		_start_usec = now
		_last_usec = now
		return
	_frames.append(now - _last_usec)
	_last_usec = now
	if boss_on_field:
		_boss_frames += 1
	if now - _start_usec >= FIGHT_USEC:
		_finish_fight()


func _on_world_loaded() -> void:
	_player.human_controlled = false
	# Standing still without physics: no fall can kill the player and pause the game.
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	var center: Vector3i = _world.arena_center()
	_player.teleport(Vector3(center.x + 0.5, center.y + 1.0, center.z + 0.5))
	_running = true


## Turns the camera to the boss; false when the boss is not on the field.
func _aim_at_boss() -> bool:
	var target: Vector3 = Vector3.ZERO
	if _fight == Fight.DRAGON and _arena.dragon != null:
		target = _arena.dragon.brain.position
	elif _fight == Fight.GIANT and _spawner.bearer != null:
		target = _spawner.bearer.feet()
	else:
		return false
	var eye: Vector3 = _camera.global_position
	var aim: Vector3 = target + Vector3.UP * BOSS_MIDDLE_HEIGHT
	if eye.distance_squared_to(aim) > 0.01:
		_camera.look_at(aim)
	return true


func _finish_fight() -> void:
	_report("Drago" if _fight == Fight.DRAGON else "Portatore di mondi")
	_frames = PackedInt64Array()
	_boss_frames = 0
	_warmup_left = WARMUP_FRAMES
	if _fight == Fight.DRAGON:
		_fight = Fight.GIANT
		_start_giant()
	else:
		_fight = Fight.DONE
		_running = false
		get_tree().quit()


## Leaves the arena, lays the seven gems on the altar and waits for the giant.
func _start_giant() -> void:
	_arena.calm()
	var altar_cell: Vector3i = _world.altar_position()
	var inventory: Inventory = _game.get("inventory")
	for gem: int in Altar.GEMS:
		inventory.add(gem, 1)
	var altar: Altar = _game.get("altar")
	altar.offer(inventory, altar_cell)
	var wait: Vector3 = Vector3(altar_cell) + GIANT_WAIT_OFFSET
	wait.y = _world.data.surface_height(floori(wait.x), floori(wait.z)) + 1.0
	_player.teleport(wait)


func _report(fight_name: String) -> void:
	var frames: PackedInt64Array = _frames.duplicate()
	frames.sort()
	var count: int = frames.size()
	var total_usec: int = 0
	var missed: int = 0
	for frame_usec: int in frames:
		total_usec += frame_usec
		if frame_usec > MISSED_FRAME_USEC:
			missed += 1
	var average_fps: float = count / (total_usec / USEC_PER_SECOND)
	var median_ms: float = frames[count >> 1] / USEC_PER_MILLISECOND
	var worst_one_percent_ms: float = frames[int(count * 0.99)] / USEC_PER_MILLISECOND
	var worst_ms: float = frames[-1] / USEC_PER_MILLISECOND
	var render_size: Vector2i = get_viewport().get_texture().get_size()
	print("Combattimento: %s | Godot %s, debug %s, disegno %s, finestra %s, vsync %s" % [
		fight_name, Engine.get_version_info()["string"], OS.is_debug_build(), render_size,
		get_window().size, DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED,
	])
	print("%s: %d frame, %d con il boss in campo | FPS medio %.1f | mediana %.2f ms | 1%% peggiore %.2f ms | massimo %.2f ms | frame saltati: %d" % [
		fight_name, count, _boss_frames, average_fps, median_ms, worst_one_percent_ms, worst_ms, missed,
	])
	_append_log([
		Time.get_datetime_string_from_system(), fight_name, average_fps, median_ms, worst_one_percent_ms,
		worst_ms, missed,
	])


func _append_log(values: Array) -> void:
	var existed: bool = FileAccess.file_exists(LOG_PATH)
	var file: FileAccess = FileAccess.open(LOG_PATH, FileAccess.READ_WRITE if existed else FileAccess.WRITE)
	if file == null:
		return
	file.seek_end()
	if not existed:
		file.store_line("data,combattimento,fps_medio,mediana_ms,uno_percento_ms,massimo_ms,frame_saltati")
	file.store_line(",".join(values.map(func(value: Variant) -> String: return str(value))))
	file.close()
