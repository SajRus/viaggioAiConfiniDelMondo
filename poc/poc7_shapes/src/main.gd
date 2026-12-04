extends Node3D

## A world of the game at night with torches and fences. Without arguments a
## person walks in it: a brick house lit by wall torches, a fenced pen and
## torches all around. The arguments run the three measures of the PoC:
## --rebuild times the rebuild of a chunk full of fences and torches,
## --generate times the world with 200 torches and 200 fences scattered,
## --lights times the frames with the nearest torches lit.

const REBUILD_ARGUMENT: String = "--rebuild"
const GENERATE_ARGUMENT: String = "--generate"
const PLAIN_ARGUMENT: String = "--plain"
const LIGHTS_ARGUMENT: String = "--lights"
const LIT_PREFIX: String = "--lit="
const NO_VSYNC_ARGUMENT: String = "--no-vsync"
const SEED_PREFIX: String = "--world-seed="
const SHOT_DIR_PREFIX: String = "--shot-dir="
const SHOT_EVERY_USEC: int = 5000000

const SCATTERED_TORCHES: int = 200
const SCATTERED_FENCES: int = 200
const FENCE_LINE: int = 5
const VILLAGE_RADIUS: int = 24
const HOUSE_HALF: int = 3
const HOUSE_HEIGHT: int = 4
const CLEARING_HALF: int = 12
const CLEARING_HEIGHT: int = 10
const PEN_OFFSET: int = 7
const PEN_HALF: int = 3

const FILL_LAYERS: PackedInt32Array = [1, 4]
const EDITS: int = 50
const FRAME_BUDGET_USEC: int = 16667
const RNF_03_USEC: int = 5000000
const ORBIT_RADIUS: float = 14.0
const ORBIT_HEIGHT: float = 6.0
const ORBIT_SECONDS: float = 30.0
const WARM_UP_USEC: int = 2000000
const MEASURE_USEC: int = 30000000

const NIGHT_LIGHT: float = 0.1
const NIGHT_COLOR: Color = Color(0.55, 0.65, 1.0)
const DAY_COLOR: Color = Color.WHITE

var _rebuild: bool = false
var _generate: bool = false
var _plain: bool = false
var _lights_run: bool = false
var _world_seed: int = 1
var _shot_dir: String = ""
var _next_shot_usec: int = 0
var _shots: int = 0
var _night: bool = true
var _finished: bool = false
var _start_usec: int = 0
var _scatter_usec: int = 0
var _measure_start_usec: int = 0
var _last_frame_usec: int = 0
var _frame_usec: PackedInt64Array = PackedInt64Array()
var _village: Vector3i
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

@onready var _world: World = $World
@onready var _player: Player = $Player
@onready var _camera: Camera3D = $Player/Head/Camera
@onready var _orbit: Camera3D = $Orbit
@onready var _torches: TorchLights = $TorchLights
@onready var _sun: DirectionalLight3D = $Sun
@onready var _environment: WorldEnvironment = $Environment
@onready var _stats: Label = $Hud/Stats
@onready var _banner: Label = $Hud/Banner


func _ready() -> void:
	_parse_arguments()
	_rng.seed = _world_seed
	_player.human_controlled = not (_rebuild or _generate or _lights_run)
	_apply_light()
	_world.generated.connect(_on_world_generated)
	_world.loaded.connect(_on_world_loaded)
	_start_usec = Time.get_ticks_usec()
	_world.start_generation(_world_seed)
	_banner.text = "Generazione del mondo..."


func _process(_delta: float) -> void:
	if _finished or not _world.is_ready_to_play():
		return
	var eye: Vector3 = _camera.global_position
	if _lights_run:
		eye = _orbit_eye()
		_measure_frame()
	_torches.update(eye)
	_stats.text = "FPS %d, luci accese %d di %d torce, blocchi con forma: %d quad\n%s" % [
		Engine.get_frames_per_second(), _torches.lit_count(), _torches.flames.size(), _shaped_quads(),
		"" if _lights_run else "WASD, Spazio, Esc; N: notte o giorno",
	]


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if not _player.human_controlled or key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif key.physical_keycode == KEY_N:
		_night = not _night
		_apply_light()


func _parse_arguments() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument == REBUILD_ARGUMENT:
			_rebuild = true
		elif argument == GENERATE_ARGUMENT:
			_generate = true
		elif argument == PLAIN_ARGUMENT:
			_plain = true
		elif argument == LIGHTS_ARGUMENT:
			_lights_run = true
		elif argument.begins_with(LIT_PREFIX):
			_torches.lit_limit = clampi(argument.trim_prefix(LIT_PREFIX).to_int(), 0, TorchLights.MAX_LIT)
		elif argument == NO_VSYNC_ARGUMENT:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		elif argument.begins_with(SHOT_DIR_PREFIX):
			_shot_dir = argument.trim_prefix(SHOT_DIR_PREFIX)
		elif argument.begins_with(SEED_PREFIX):
			_world_seed = argument.trim_prefix(SEED_PREFIX).to_int()


## Night as in the game: sun and ambient light at a tenth, with a blue tint.
func _apply_light() -> void:
	var light: float = NIGHT_LIGHT if _night else 1.0
	_sun.light_energy = light
	_sun.light_color = NIGHT_COLOR if _night else DAY_COLOR
	_environment.environment.ambient_light_energy = light
	_environment.environment.background_energy_multiplier = light


## Blocks set here are meshed with the world, as if loaded from a save.
func _on_world_generated() -> void:
	var start: int = Time.get_ticks_usec()
	var size: int = _world.chunks_per_side * ChunkData.SIZE_X
	var middle: int = size >> 1
	if _generate:
		if not _plain:
			_scatter(Vector2i(middle, middle), (size >> 1) - 2)
	elif not _rebuild:
		_village = _build_village(Vector2i(middle, middle))
		_scatter(Vector2i(middle, middle), VILLAGE_RADIUS)
	_scatter_usec = Time.get_ticks_usec() - start


func _on_world_loaded() -> void:
	var loaded_usec: int = Time.get_ticks_usec() - _start_usec
	var start: int = Time.get_ticks_usec()
	_torches.find_torches(_world.data)
	var find_usec: int = Time.get_ticks_usec() - start
	_banner.text = ""
	if _generate:
		_finish([
			"== PoC 7, generazione, seed %d, %s ==" % [_world_seed, "senza forme" if _plain else "con 200 torce e 200 staccionate"],
			"Mondo pronto in %.2f s (RNF-03: 5 s), di cui %.1f ms per posare le forme" % [loaded_usec / 1000000.0, _scatter_usec / 1000.0],
			"Ricerca delle torce: %d in %.1f ms" % [_torches.flames.size(), find_usec / 1000.0],
			"Quad dei blocchi con forma: %d" % _shaped_quads(),
			"ESITO: %s" % ("OK" if loaded_usec <= RNF_03_USEC else "FALLITO"),
		], loaded_usec <= RNF_03_USEC)
		return
	if _rebuild:
		_run_rebuilds()
		return
	_player.teleport(Vector3(_village.x + 0.5, _village.y + 1.0, _village.z + HOUSE_HALF + 3.5))
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	if _lights_run:
		_player.process_mode = Node.PROCESS_MODE_DISABLED
		_orbit.current = true
		_measure_start_usec = Time.get_ticks_usec()


## Fills chunks of the middle of the world with fences and torches above the
## ground, then times the rebuild after editing one block in them, as the
## player does. Each scenario takes a chunk of its own.
func _run_rebuilds() -> void:
	var lines: PackedStringArray = ["== PoC 7, ricostruzione, seed %d ==" % _world_seed]
	var ok: bool = true
	var chunk: Vector2i = Vector2i(_world.chunks_per_side >> 1, _world.chunks_per_side >> 1)
	lines.append(await _time_edits("Chunk naturale", chunk))
	var scenarios: Array[String] = []
	for layers: int in FILL_LAYERS:
		scenarios.append("fences:%d" % layers)
		scenarios.append("mixed:%d" % layers)
	for scenario: int in scenarios.size():
		var parts: PackedStringArray = scenarios[scenario].split(":")
		var layers: int = parts[1].to_int()
		# Two chunks apart: the fences of one scenario do not join the next.
		var target: Vector2i = Vector2i(2 + scenario * 3, 4)
		var fill_usec: int = _fill_chunk(target, layers, parts[0] == "mixed")
		var label: String = "%s, %d strat%s" % [
			"Solo staccionate" if parts[0] == "fences" else "File di staccionate e torce", layers, "o" if layers == 1 else "i",
		]
		var line: String = await _time_edits(label, target)
		lines.append("%s (riempimento in %.1f ms)" % [line, fill_usec / 1000.0])
		if line.contains("SOPRA"):
			ok = false
	lines.append("ESITO: %s" % ("OK" if ok else "FALLITO"))
	_finish(lines, ok)


## Writes [param layers] layers of shapes over the ground of [param chunk]:
## only fences, all joined, or rows of fences along x with standing torches
## between them. Returns the time of the rebuild that shows them.
func _fill_chunk(chunk: Vector2i, layers: int, mixed: bool) -> int:
	var min_x: int = chunk.x * ChunkData.SIZE_X
	var min_z: int = chunk.y * ChunkData.SIZE_Z
	for z: int in range(min_z, min_z + ChunkData.SIZE_Z):
		for x: int in range(min_x, min_x + ChunkData.SIZE_X):
			var ground: int = _world.data.surface_height(x, z)
			var id: int = BlockTable.FENCE
			if mixed and z % 2 == 1:
				id = BlockTable.TORCH
			for layer: int in layers:
				_world.manager.set_block(x, ground + 1 + layer, z, id)
	var start: int = Time.get_ticks_usec()
	_world.manager.flush()
	return Time.get_ticks_usec() - start


## Breaks and puts back the top block of the middle column of [param chunk]
## [constant EDITS] times, one edit a frame with the chunk in view, timing
## every rebuild.
func _time_edits(label: String, chunk: Vector2i) -> String:
	var x: int = chunk.x * ChunkData.SIZE_X + (ChunkData.SIZE_X >> 1)
	var z: int = chunk.y * ChunkData.SIZE_Z + (ChunkData.SIZE_Z >> 1)
	var y: int = _world.data.surface_height(x, z)
	var id: int = _world.data.get_block_world(x, y, z)
	_orbit.current = true
	_orbit.position = Vector3(x, y + ORBIT_RADIUS, z + ORBIT_RADIUS)
	_orbit.look_at(Vector3(x, y, z))
	var times: PackedInt64Array = PackedInt64Array()
	for edit: int in EDITS:
		await get_tree().process_frame
		_world.manager.set_block(x, y, z, BlockTable.AIR if edit % 2 == 0 else id)
		var start: int = Time.get_ticks_usec()
		_world.manager.flush()
		times.append(Time.get_ticks_usec() - start)
	times.sort()
	var count: int = times.size()
	var node: ChunkNode = _world.chunk_nodes()[chunk.x + chunk.y * _world.chunks_per_side]
	var median: int = times[count >> 1]
	return "%s: %d quad, ricostruzione mediana %.1f ms, 95° percentile %.1f ms, massimo %.1f ms, %s RNF-04" % [
		label, node.face_count, median / 1000.0, times[int(count * 0.95)] / 1000.0, times[count - 1] / 1000.0,
		"entro" if median <= FRAME_BUDGET_USEC else "SOPRA",
	]


## Levels a clearing, builds a brick house with a wall torch on every inner
## wall and a pen of fences beside it. Returns the floor block in the middle.
func _build_village(column: Vector2i) -> Vector3i:
	var data: WorldData = _world.data
	var floor_y: int = data.surface_height(column.x, column.y)
	for dz: int in range(-CLEARING_HALF, CLEARING_HALF + 1):
		for dx: int in range(-CLEARING_HALF, CLEARING_HALF + 1):
			var x: int = column.x + dx
			var z: int = column.y + dz
			for y: int in range(floor_y - 3, floor_y + CLEARING_HEIGHT):
				var id: int = BlockTable.AIR
				if y < floor_y:
					id = BlockTable.DIRT
				elif y == floor_y:
					id = BlockTable.GRASS
				data.set_block_world(x, y, z, id)
	for dz: int in range(-HOUSE_HALF, HOUSE_HALF + 1):
		for dx: int in range(-HOUSE_HALF, HOUSE_HALF + 1):
			var x: int = column.x + dx
			var z: int = column.y + dz
			data.set_block_world(x, floor_y + HOUSE_HEIGHT + 1, z, BlockTable.PLANKS)
			if maxi(absi(dx), absi(dz)) != HOUSE_HALF:
				continue
			for y: int in range(floor_y + 1, floor_y + HOUSE_HEIGHT + 1):
				data.set_block_world(x, y, z, BlockTable.STONE_BRICKS)
	# The door, in the middle of the south wall.
	data.set_block_world(column.x, floor_y + 1, column.y + HOUSE_HALF, BlockTable.AIR)
	data.set_block_world(column.x, floor_y + 2, column.y + HOUSE_HALF, BlockTable.AIR)
	var torch_y: int = floor_y + 3
	var inner: int = HOUSE_HALF - 1
	data.set_block_world(column.x, torch_y, column.y - inner, BlockTable.TORCH_NORTH)
	data.set_block_world(column.x + inner, torch_y, column.y, BlockTable.TORCH_EAST)
	data.set_block_world(column.x - 1, torch_y, column.y + inner, BlockTable.TORCH_SOUTH)
	data.set_block_world(column.x - inner, torch_y, column.y, BlockTable.TORCH_WEST)
	var pen: Vector2i = column + Vector2i(PEN_OFFSET + PEN_HALF, 0)
	for dz: int in range(-PEN_HALF, PEN_HALF + 1):
		for dx: int in range(-PEN_HALF, PEN_HALF + 1):
			if maxi(absi(dx), absi(dz)) != PEN_HALF:
				continue
			data.set_block_world(pen.x + dx, floor_y + 1, pen.y + dz, BlockTable.FENCE)
			if absi(dx) == PEN_HALF and absi(dz) == PEN_HALF:
				data.set_block_world(pen.x + dx, floor_y + 2, pen.y + dz, BlockTable.TORCH)
	return Vector3i(column.x, floor_y, column.y)


## Puts [constant SCATTERED_TORCHES] standing torches and [constant SCATTERED_FENCES]
## fences, in rows of [constant FENCE_LINE] along x, on the ground within
## [param radius] of [param center]. Cells already taken are skipped.
func _scatter(center: Vector2i, radius: int) -> void:
	var data: WorldData = _world.data
	var torches: int = 0
	while torches < SCATTERED_TORCHES:
		var column: Vector2i = center + Vector2i(_rng.randi_range(-radius, radius), _rng.randi_range(-radius, radius))
		if _put_on_ground(data, column, BlockTable.TORCH):
			torches += 1
	var fences: int = 0
	while fences < SCATTERED_FENCES:
		var start: Vector2i = center + Vector2i(_rng.randi_range(-radius, radius - FENCE_LINE), _rng.randi_range(-radius, radius))
		for step: int in FENCE_LINE:
			if fences < SCATTERED_FENCES and _put_on_ground(data, start + Vector2i(step, 0), BlockTable.FENCE):
				fences += 1


## Only on the ground: not on other shapes, nor on the roof of the house.
func _put_on_ground(data: WorldData, column: Vector2i, id: int) -> bool:
	var y: int = data.surface_height(column.x, column.y) + 1
	if not data.is_inside(column.x, y, column.y):
		return false
	var below: int = data.get_block_world(column.x, y - 1, column.y)
	if below >= BlockTable.TORCH or below == BlockTable.PLANKS:
		return false
	data.set_block_world(column.x, y, column.y, id)
	return true


## Moves the orbit camera round the house and returns its position.
func _orbit_eye() -> Vector3:
	var seconds: float = (Time.get_ticks_usec() - _measure_start_usec) / 1000000.0
	var angle: float = TAU * seconds / ORBIT_SECONDS
	var target: Vector3 = Vector3(_village) + Vector3(0.5, 1.5, 0.5)
	_orbit.position = target + Vector3(cos(angle) * ORBIT_RADIUS, ORBIT_HEIGHT, sin(angle) * ORBIT_RADIUS)
	_orbit.look_at(target)
	return _orbit.position


func _measure_frame() -> void:
	var now: int = Time.get_ticks_usec()
	if not _shot_dir.is_empty() and now - _measure_start_usec >= _next_shot_usec:
		get_viewport().get_texture().get_image().save_png(
			_shot_dir.path_join("lights_%02d.png" % _shots)
		)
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
	_finish([
		"== PoC 7, luci, seed %d, %d luci al massimo ==" % [_world_seed, _torches.lit_limit],
		"Frame %d (%dx%d, vsync %s): FPS medio %.1f, mediana %.2f ms, 95° percentile %.2f ms, massimo %.2f ms" % [
			count, int(get_viewport().get_visible_rect().size.x), int(get_viewport().get_visible_rect().size.y),
			"sì" if DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED else "no",
			count / (total / 1000000.0), median / 1000.0, sorted[int(count * 0.95)] / 1000.0, sorted[count - 1] / 1000.0,
		],
		"ESITO: %s" % ("OK" if median <= FRAME_BUDGET_USEC else "FALLITO"),
	], median <= FRAME_BUDGET_USEC)


func _shaped_quads() -> int:
	var quads: int = 0
	for node: ChunkNode in _world.chunk_nodes():
		quads += node.shaped_quads
	return quads


func _finish(lines: PackedStringArray, ok: bool) -> void:
	_finished = true
	print("\n".join(lines))
	get_tree().quit(0 if ok else 1)
