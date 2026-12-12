extends Node3D

## A world of the game with the lakes of terrain version 4. Without arguments
## a person walks and flies in it (F), starting on the shore of the largest
## lake, where a glass wall and a leaf hedge stand in the water. The arguments
## run the measures of the PoC: --generate times the world, --rebuild times
## the rebuild of the lake chunk after an edit, --lake times the frames with
## the camera turning over the lake. With --sea the lake is a sea made for the
## measure: 64 x 64 blocks in the middle of the world, deep up to y = 40.

const GENERATE_ARGUMENT: String = "--generate"
const OLD_TERRAIN_ARGUMENT: String = "--no-lakes"
const REBUILD_ARGUMENT: String = "--rebuild"
const LAKE_ARGUMENT: String = "--lake"
const SEA_ARGUMENT: String = "--sea"
const SEA_HALF: int = 32
const SEA_LEVEL: int = 40
const NO_VSYNC_ARGUMENT: String = "--no-vsync"
const SEED_PREFIX: String = "--world-seed="
const SHOT_DIR_PREFIX: String = "--shot-dir="

const RNF_03_USEC: int = 5000000
const FRAME_BUDGET_USEC: int = 16667
const EDITS: int = 50
const ORBIT_RADIUS: float = 20.0
const ORBIT_HEIGHT: float = 12.0
const ORBIT_SECONDS: float = 30.0
const WARM_UP_USEC: int = 2000000
const MEASURE_USEC: int = 30000000
const SHOT_EVERY_USEC: int = 5000000
## The showcase: glass and leaves half in the water, from the shore inwards.
const SHOWCASE_LENGTH: int = 6

var _generate: bool = false
var _old_terrain: bool = false
var _rebuild: bool = false
var _lake_run: bool = false
var _sea: bool = false
var _world_seed: int = 1
var _shot_dir: String = ""
var _finished: bool = false
var _start_usec: int = 0
var _measure_start_usec: int = 0
var _last_frame_usec: int = 0
var _next_shot_usec: int = 0
var _shots: int = 0
var _frame_usec: PackedInt64Array = PackedInt64Array()
## The chunk with the most water, and the middle of its water surface.
var _lake_chunk: int = 0
var _lake: Vector3

@onready var _world: World = $World
@onready var _player: Player = $Player
@onready var _orbit: Camera3D = $Orbit
@onready var _stats: Label = $Hud/Stats
@onready var _banner: Label = $Hud/Banner


func _ready() -> void:
	_parse_arguments()
	_player.human_controlled = not (_generate or _rebuild or _lake_run)
	_player.can_fly = true
	_world.loaded.connect(_on_world_loaded)
	_start_usec = Time.get_ticks_usec()
	_world.start_generation(_world_seed, TerrainGenerator.VERSION_JOURNEY if _old_terrain else TerrainGenerator.LATEST_VERSION)
	_banner.text = "Generazione del mondo..."


func _process(_delta: float) -> void:
	if _finished or not _world.is_ready_to_play():
		return
	if _lake_run:
		_orbit_camera()
		_measure_frame()
	_stats.text = "FPS %d · facce d'acqua %d nel mondo%s" % [
		Engine.get_frames_per_second(), _water_faces(),
		"" if not _player.human_controlled else "\nWASD, Spazio, Esc; F vola, Maiuscole scende",
	]


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if _player.human_controlled and key != null and key.pressed and key.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _parse_arguments() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument == GENERATE_ARGUMENT:
			_generate = true
		elif argument == OLD_TERRAIN_ARGUMENT:
			_old_terrain = true
		elif argument == REBUILD_ARGUMENT:
			_rebuild = true
		elif argument == LAKE_ARGUMENT:
			_lake_run = true
		elif argument == SEA_ARGUMENT:
			_sea = true
		elif argument == NO_VSYNC_ARGUMENT:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		elif argument.begins_with(SEED_PREFIX):
			_world_seed = argument.trim_prefix(SEED_PREFIX).to_int()
		elif argument.begins_with(SHOT_DIR_PREFIX):
			_shot_dir = argument.trim_prefix(SHOT_DIR_PREFIX)


func _on_world_loaded() -> void:
	var loaded_usec: int = Time.get_ticks_usec() - _start_usec
	_banner.text = ""
	if _sea:
		_fill_sea()
	_find_lake()
	if _generate:
		var ok: bool = loaded_usec <= RNF_03_USEC
		_finish([
			"== PoC 8, generazione, seed %d, %s ==" % [_world_seed, "terreno 3, senza laghi" if _old_terrain else "terreno 4, con i laghi"],
			"Mondo pronto in %.2f s (RNF-03: 5 s)" % (loaded_usec / 1000000.0),
			"Blocchi d'acqua %d, facce d'acqua %d, facce dei blocchi %d" % [_water_blocks(), _water_faces(), _block_faces()],
			"ESITO: %s" % ("OK" if ok else "FALLITO"),
		], ok)
		return
	if _rebuild:
		_run_rebuilds()
		return
	_build_showcase()
	var shore: Vector3 = _shore()
	_player.teleport(shore)
	_player.look_at_point(_lake)
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	if _lake_run:
		_player.process_mode = Node.PROCESS_MODE_DISABLED
		_orbit.current = true
		_measure_start_usec = Time.get_ticks_usec()


## Water in every air cell up to [constant SEA_LEVEL] in the middle of the world.
func _fill_sea() -> void:
	var middle: int = _world.chunks_per_side * ChunkData.SIZE_X >> 1
	for z: int in range(middle - SEA_HALF, middle + SEA_HALF):
		for x: int in range(middle - SEA_HALF, middle + SEA_HALF):
			for y: int in range(1, SEA_LEVEL + 1):
				if _world.data.get_block_world(x, y, z) == BlockTable.AIR:
					_world.manager.set_block(x, y, z, BlockTable.WATER)
	_world.manager.flush()


## The chunk whose mesh has the most water faces: the largest lake.
func _find_lake() -> void:
	var nodes: Array[ChunkNode] = _world.chunk_nodes()
	for index: int in nodes.size():
		if nodes[index].water_faces > nodes[_lake_chunk].water_faces:
			_lake_chunk = index
	var coords: Vector2i = _world.data.coords_of(_lake_chunk)
	_lake = Vector3(
		coords.x * ChunkData.SIZE_X + (ChunkData.SIZE_X >> 1), (SEA_LEVEL if _sea else TerrainGenerator.WATER_LEVEL) + 1.0,
		coords.y * ChunkData.SIZE_Z + (ChunkData.SIZE_Z >> 1),
	)


## A dry column near the lake, walking out from its middle along +X.
func _shore() -> Vector3:
	var x: int = floori(_lake.x)
	var z: int = floori(_lake.z)
	var size: int = _world.chunks_per_side * ChunkData.SIZE_X
	while x < size - 1 and _world.data.get_block_world(x, TerrainGenerator.WATER_LEVEL, z) == BlockTable.WATER:
		x += 1
	return Vector3(x + 0.5, _world.data.surface_height(x, z) + 1.0, z + 0.5)


## A glass wall and a leaf hedge from the shore into the water, side by side,
## to look for drawing faults between water, glass and leaves.
func _build_showcase() -> void:
	var shore: Vector3 = _shore()
	for step: int in SHOWCASE_LENGTH:
		var x: int = floori(shore.x) - step
		for y: int in range(TerrainGenerator.WATER_LEVEL - 1, TerrainGenerator.WATER_LEVEL + 3):
			_world.manager.set_block(x, y, floori(shore.z) + 2, BlockTable.GLASS)
			_world.manager.set_block(x, y, floori(shore.z) - 2, BlockTable.LEAVES)
	_world.manager.flush()


## Toggles the block under the water in the middle of the lake chunk
## [constant EDITS] times, one edit a frame with the lake in view, then the
## same on a chunk without water.
func _run_rebuilds() -> void:
	var lines: PackedStringArray = ["== PoC 8, ricostruzione, seed %d ==" % _world_seed]
	_orbit.current = true
	var lake_line: String = await _time_edits("Chunk del lago", _lake_chunk)
	var dry: int = 0
	var nodes: Array[ChunkNode] = _world.chunk_nodes()
	while dry < nodes.size() and nodes[dry].water_faces > 0:
		dry += 1
	var dry_line: String = await _time_edits("Chunk senza acqua", dry)
	lines.append(lake_line)
	lines.append(dry_line)
	var ok: bool = not lake_line.contains("SOPRA")
	lines.append("ESITO: %s" % ("OK" if ok else "FALLITO"))
	_finish(lines, ok)


func _time_edits(label: String, chunk_index: int) -> String:
	var coords: Vector2i = _world.data.coords_of(chunk_index)
	var x: int = coords.x * ChunkData.SIZE_X + (ChunkData.SIZE_X >> 1)
	var z: int = coords.y * ChunkData.SIZE_Z + (ChunkData.SIZE_Z >> 1)
	var y: int = _ground_height(x, z)
	var id: int = _world.data.get_block_world(x, y, z)
	var replaced: int = _world.data.get_block_world(x, y + 1, z)
	_orbit.position = Vector3(x, y + ORBIT_HEIGHT, z + ORBIT_RADIUS)
	_orbit.look_at(Vector3(x, y, z))
	var times: PackedInt64Array = PackedInt64Array()
	for edit: int in EDITS:
		await get_tree().process_frame
		# Under water the broken block becomes water, as a bucket would leave it.
		var placed: int = BlockTable.WATER if replaced == BlockTable.WATER else BlockTable.AIR
		_world.manager.set_block(x, y, z, placed if edit % 2 == 0 else id)
		var start: int = Time.get_ticks_usec()
		_world.manager.flush()
		times.append(Time.get_ticks_usec() - start)
	times.sort()
	var count: int = times.size()
	var node: ChunkNode = _world.chunk_nodes()[chunk_index]
	var median: int = times[count >> 1]
	return "%s: %d facce, %d d'acqua, ricostruzione mediana %.1f ms, 95° percentile %.1f ms, massimo %.1f ms, %s RNF-04" % [
		label, node.face_count, node.water_faces, median / 1000.0, times[int(count * 0.95)] / 1000.0,
		times[count - 1] / 1000.0, "entro" if median <= FRAME_BUDGET_USEC else "SOPRA",
	]


## The highest block of the column that is not water.
func _ground_height(x: int, z: int) -> int:
	var y: int = _world.data.surface_height(x, z)
	while y > 0 and _world.data.get_block_world(x, y, z) == BlockTable.WATER:
		y -= 1
	return y


func _orbit_camera() -> void:
	var seconds: float = (Time.get_ticks_usec() - _measure_start_usec) / 1000000.0
	var angle: float = TAU * seconds / ORBIT_SECONDS
	_orbit.position = _lake + Vector3(cos(angle) * ORBIT_RADIUS, ORBIT_HEIGHT, sin(angle) * ORBIT_RADIUS)
	_orbit.look_at(_lake)


func _measure_frame() -> void:
	var now: int = Time.get_ticks_usec()
	if not _shot_dir.is_empty() and now - _measure_start_usec >= _next_shot_usec:
		get_viewport().get_texture().get_image().save_png(_shot_dir.path_join("lake_%02d.png" % _shots))
		_shots += 1
		_next_shot_usec += SHOT_EVERY_USEC
	if now - _measure_start_usec > WARM_UP_USEC and _last_frame_usec > 0:
		_frame_usec.append(now - _last_frame_usec)
	_last_frame_usec = now
	if now - _measure_start_usec < WARM_UP_USEC + MEASURE_USEC:
		return
	var sorted: PackedInt64Array = _frame_usec.duplicate()
	sorted.sort()
	var count: int = sorted.size()
	var total: int = 0
	for frame: int in sorted:
		total += frame
	var median: int = sorted[count >> 1]
	var ok: bool = median <= FRAME_BUDGET_USEC
	_finish([
		"== PoC 8, lago, seed %d, %d facce d'acqua nel chunk ==" % [_world_seed, _world.chunk_nodes()[_lake_chunk].water_faces],
		"Frame %d (%dx%d, vsync %s): FPS medio %.1f, mediana %.2f ms, 95° percentile %.2f ms, massimo %.2f ms" % [
			count, int(get_viewport().get_visible_rect().size.x), int(get_viewport().get_visible_rect().size.y),
			"sì" if DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED else "no",
			count / (total / 1000000.0), median / 1000.0, sorted[int(count * 0.95)] / 1000.0, sorted[count - 1] / 1000.0,
		],
		"ESITO: %s" % ("OK" if ok else "FALLITO"),
	], ok)


func _water_blocks() -> int:
	var total: int = 0
	for chunk: ChunkData in _world.data.chunks:
		total += chunk.blocks.count(BlockTable.WATER)
	return total


func _water_faces() -> int:
	var total: int = 0
	for node: ChunkNode in _world.chunk_nodes():
		total += node.water_faces
	return total


func _block_faces() -> int:
	var total: int = 0
	for node: ChunkNode in _world.chunk_nodes():
		total += node.face_count - node.water_faces
	return total


func _finish(lines: PackedStringArray, ok: bool) -> void:
	_finished = true
	print("\n".join(lines))
	get_tree().quit(0 if ok else 1)
