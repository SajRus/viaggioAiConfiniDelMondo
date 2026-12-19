extends Node

## Frame times during the fights of the 5b and the 5c, at 1080p: 30 s with the
## dragon over its arena, 30 s with the world-bearer chasing the player near the
## altar, then 30 s with eight wild boars charging the player in the middle of
## the world. Last, for the 5d, 30 s of night in a camp: torches and a pen of
## fences around the player, with four tamed boars. For the 5e, 30 s by day on
## the shore of the largest lake, then 30 s with the head under water in its
## deepest column. The player stands still and never dies; the camera follows
## the boss, the nearest boar, or turns round the camp, over the lake or under
## the water.

enum Fight { DRAGON, GIANT, BOARS, CAMP, LAKE, UNDERWATER, DONE }

const GAME_SCENE: String = "res://src/game.tscn"
const NO_VSYNC_ARGUMENT: String = "--no-vsync"
const LOG_PATH: String = "user://fight_perf_log.csv"
const WORLD_SEED: int = 1234
const WARMUP_FRAMES: int = 60
const FIGHT_USEC: int = 30000000
## Where the player waits for the giant, from the altar block.
const GIANT_WAIT_OFFSET: Vector3 = Vector3(0.5, 0.0, 12.5)
const BOSS_MIDDLE_HEIGHT: float = 1.5
## The boars come out on a ring this wide around the player: close enough to charge.
const BOAR_RING_RADIUS: float = 10.0
const BOAR_MIDDLE_HEIGHT: float = 0.5
## The camp: torches on a ring, more than the 16 that are lit, a square pen of
## fences inside it, and the tamed boars in the pen.
const CAMP_TORCHES: int = 24
const CAMP_TORCH_RADIUS: float = 9.0
const CAMP_PEN_HALF: int = 5
const CAMP_PET_OFFSETS: PackedVector3Array = [
	Vector3(2.0, 0.0, 2.0), Vector3(-2.0, 0.0, 2.0), Vector3(2.0, 0.0, -2.0), Vector3(-2.0, 0.0, -2.0),
]
## Deep in the night of the day cycle.
const CAMP_NIGHT_SECONDS: float = 900.0
## The camera turns round the camp once in the measure, from this high.
const CAMP_ORBIT_HEIGHT: float = 1.5
## Midday of the day cycle, for the lake.
const LAKE_DAY_SECONDS: float = 390.0
## The camera sweeps a ring of the lake surface this wide round its middle.
const LAKE_ORBIT_RADIUS: float = 8.0
## Under water the camera turns round a ring this wide, a little below the eye.
const UNDERWATER_ORBIT_RADIUS: float = 6.0
const UNDERWATER_LOOK_DOWN: float = 1.0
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
var _boars: BoarSpawner
var _day_night: DayNight
var _torches: TorchLights
var _camp: Vector3
var _lake: Vector3
var _camp_torches: Array[Vector3i] = []
var _underwater: ColorRect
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
	_boars = _game.get_node("BoarSpawner")
	_day_night = _game.get_node("DayNight")
	_torches = _game.get_node("TorchLights")
	_underwater = _game.get_node("Hud/Underwater")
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
		target = _arena.dragon.brain.position + Vector3.UP * BOSS_MIDDLE_HEIGHT
	elif _fight == Fight.GIANT and _spawner.bearer != null:
		target = _spawner.bearer.feet() + Vector3.UP * BOSS_MIDDLE_HEIGHT
	elif _fight == Fight.BOARS and not _boars.boars.is_empty():
		target = _nearest_boar() + Vector3.UP * BOAR_MIDDLE_HEIGHT
	elif _fight == Fight.CAMP:
		var turn: float = TAU * (Time.get_ticks_usec() - _start_usec) / FIGHT_USEC
		target = _camp + Vector3(cos(turn), 0.0, sin(turn)) * CAMP_TORCH_RADIUS + Vector3.UP * CAMP_ORBIT_HEIGHT
	elif _fight == Fight.LAKE:
		var sweep: float = TAU * (Time.get_ticks_usec() - _start_usec) / FIGHT_USEC
		target = _lake + Vector3(cos(sweep), 0.0, sin(sweep)) * LAKE_ORBIT_RADIUS
	elif _fight == Fight.UNDERWATER:
		var spin: float = TAU * (Time.get_ticks_usec() - _start_usec) / FIGHT_USEC
		target = _camera.global_position + Vector3(cos(spin) * UNDERWATER_ORBIT_RADIUS, -UNDERWATER_LOOK_DOWN, sin(spin) * UNDERWATER_ORBIT_RADIUS)
	else:
		return false
	var eye: Vector3 = _camera.global_position
	# Straight above or below the camera the view keeps its last direction:
	# look_at cannot turn to it.
	if Vector2(target.x - eye.x, target.z - eye.z).length_squared() > 0.01:
		_camera.look_at(target)
	# Under water only the frames with the head in the water count as in the field.
	return _fight != Fight.UNDERWATER or _underwater.visible


func _nearest_boar() -> Vector3:
	var eye: Vector3 = _camera.global_position
	var nearest: Vector3 = _boars.boars[0].feet()
	for boar: Boar in _boars.boars:
		if boar.feet().distance_squared_to(eye) < nearest.distance_squared_to(eye):
			nearest = boar.feet()
	return nearest


func _finish_fight() -> void:
	match _fight:
		Fight.DRAGON:
			_report("Drago")
		Fight.GIANT:
			_report("Portatore di mondi")
		Fight.BOARS:
			_report("Cinghiali")
		Fight.CAMP:
			_report("Accampamento di notte")
		Fight.LAKE:
			_report("Lago")
		Fight.UNDERWATER:
			_report("Sott'acqua")
	_frames = PackedInt64Array()
	_boss_frames = 0
	_warmup_left = WARMUP_FRAMES
	if _fight == Fight.DRAGON:
		_fight = Fight.GIANT
		_start_giant()
	elif _fight == Fight.GIANT:
		_fight = Fight.BOARS
		_start_boars()
	elif _fight == Fight.BOARS:
		_fight = Fight.CAMP
		_start_camp()
	elif _fight == Fight.CAMP:
		_fight = Fight.LAKE
		_start_lake()
	elif _fight == Fight.LAKE:
		_fight = Fight.UNDERWATER
		_start_underwater()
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


## Takes the giant away, goes back to the middle of the world, far from the
## altar, and brings out eight boars around the player, half of them by night.
func _start_boars() -> void:
	_spawner.calm()
	var middle: Vector3 = _world.spawn_point()
	_player.teleport(middle)
	for index: int in BoarSpawner.MAX_BOARS:
		var angle: float = TAU * index / BoarSpawner.MAX_BOARS
		var x: int = floori(middle.x + cos(angle) * BOAR_RING_RADIUS)
		var z: int = floori(middle.z + sin(angle) * BOAR_RING_RADIUS)
		var feet: Vector3 = Vector3(x + 0.5, _world.data.surface_height(x, z) + 1.0, z + 0.5)
		_boars.spawn_at(feet, BoarBrain.Form.NIGHT if index % 2 == 1 else BoarBrain.Form.DAY)


## Takes the wild boars away and makes a camp round the middle of the world at
## night: a ring of torches, a pen of fences and four tamed boars in it.
func _start_camp() -> void:
	_boars.calm()
	_day_night.cycle.seconds = CAMP_NIGHT_SECONDS
	_camp = _world.spawn_point()
	var manager: ChunkManager = _world.manager
	for index: int in CAMP_TORCHES:
		var angle: float = TAU * index / CAMP_TORCHES
		var x: int = floori(_camp.x + cos(angle) * CAMP_TORCH_RADIUS)
		var z: int = floori(_camp.z + sin(angle) * CAMP_TORCH_RADIUS)
		var torch: Vector3i = Vector3i(x, _world.data.surface_height(x, z) + 1, z)
		manager.set_block(torch.x, torch.y, torch.z, BlockTable.TORCH)
		_camp_torches.append(torch)
	var middle: Vector3i = Vector3i(_camp.floor())
	for dz: int in range(-CAMP_PEN_HALF, CAMP_PEN_HALF + 1):
		for dx: int in range(-CAMP_PEN_HALF, CAMP_PEN_HALF + 1):
			if maxi(absi(dx), absi(dz)) != CAMP_PEN_HALF:
				continue
			var x: int = middle.x + dx
			var z: int = middle.z + dz
			manager.set_block(x, _world.data.surface_height(x, z) + 1, z, BlockTable.FENCE)
	manager.flush()
	_player.teleport(_camp)
	for offset: Vector3 in CAMP_PET_OFFSETS:
		var cell: Vector3 = _camp + offset
		var feet: Vector3 = Vector3(cell.x, _world.data.surface_height(floori(cell.x), floori(cell.z)) + 1.0, cell.z)
		_boars.restore_pet(feet, BoarBrain.Form.NIGHT if offset.x > 0.0 else BoarBrain.Form.DAY)


## Leaves the camp without its torches, whose lights would stay on, and stands by day on the shore of the lake whose
## chunk has the most water faces, walking out from its middle along +X.
func _start_lake() -> void:
	# No boar comes out, and the tamed ones stay frozen in the camp.
	_boars.calm()
	_boars.process_mode = Node.PROCESS_MODE_DISABLED
	for torch: Vector3i in _camp_torches:
		_world.manager.set_block(torch.x, torch.y, torch.z, BlockTable.AIR)
	_world.manager.flush()
	_day_night.cycle.seconds = LAKE_DAY_SECONDS
	var nodes: Array[ChunkNode] = _world.chunk_nodes()
	var lake_chunk: int = 0
	for index: int in nodes.size():
		if nodes[index].water_faces > nodes[lake_chunk].water_faces:
			lake_chunk = index
	var coords: Vector2i = _world.data.coords_of(lake_chunk)
	_lake = Vector3(
		coords.x * ChunkData.SIZE_X + (ChunkData.SIZE_X >> 1), TerrainGenerator.WATER_LEVEL + 1.0,
		coords.y * ChunkData.SIZE_Z + (ChunkData.SIZE_Z >> 1),
	)
	var x: int = floori(_lake.x)
	var z: int = floori(_lake.z)
	var side: int = _world.chunks_per_side * ChunkData.SIZE_X
	while x < side - 1 and _is_water(x, TerrainGenerator.WATER_LEVEL, z):
		x += 1
	_player.teleport(Vector3(x + 0.5, _world.data.surface_height(x, z) + 1.0, z + 0.5))
	print("Lago: chunk %s con %d facce d'acqua; acqua in tutto il mondo: %d facce" % [
		coords, nodes[lake_chunk].water_faces, _all_water_faces(nodes),
	])


## Stands on the bottom of the deepest column of the lake chunk.
func _start_underwater() -> void:
	var low_x: int = floori(_lake.x) - (ChunkData.SIZE_X >> 1)
	var low_z: int = floori(_lake.z) - (ChunkData.SIZE_Z >> 1)
	var deepest: Vector3i = Vector3i(floori(_lake.x), TerrainGenerator.WATER_LEVEL, floori(_lake.z))
	for z: int in range(low_z, low_z + ChunkData.SIZE_Z):
		for x: int in range(low_x, low_x + ChunkData.SIZE_X):
			var y: int = TerrainGenerator.WATER_LEVEL
			while y > 0 and _is_water(x, y - 1, z):
				y -= 1
			if _is_water(x, TerrainGenerator.WATER_LEVEL, z) and y < deepest.y:
				deepest = Vector3i(x, y, z)
	_player.teleport(Vector3(deepest.x + 0.5, deepest.y, deepest.z + 0.5))
	print("Sott'acqua: fondo a y = %d, %d blocchi d'acqua sopra" % [deepest.y, TerrainGenerator.WATER_LEVEL + 1 - deepest.y])


func _is_water(x: int, y: int, z: int) -> bool:
	return _world.data.get_block_world(x, y, z) == BlockTable.WATER


func _all_water_faces(nodes: Array[ChunkNode]) -> int:
	var total: int = 0
	for node: ChunkNode in nodes:
		total += node.water_faces
	return total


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
	if _fight == Fight.CAMP:
		print("Accampamento: %d torce, %d accese, %d cinghiali addomesticati" % [
			_torches.flames.size(), _torches.lit_count(), _boars.pets.size(),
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
