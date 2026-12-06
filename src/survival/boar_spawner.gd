class_name BoarSpawner
extends Node3D

## Brings wild boars (RF-28) onto the grass around the player, in the form of
## the hour, and takes away those left far behind. A defeated boar leaves its
## meat in the inventory. Also keeps the tamed boars (RF-36): they never go
## away, come back beside the player when left far behind, and each wild boar
## near the player is charged by the nearest of them.

signal hit_player(damage: int, push: Vector3)

const MAX_BOARS: int = 8
const SPAWN_SECONDS: float = 10.0
const SPAWN_MIN_DISTANCE: float = 24.0
const SPAWN_MAX_DISTANCE: float = 40.0
const DESPAWN_DISTANCE: float = 64.0
## Columns tried for each boar before waiting for the next turn.
const SPAWN_TRIES: int = 16
const NO_CELL: Vector3i = Vector3i(-1, -1, -1)
const MAX_PETS: int = 4
## A tamed boar further than this from the player comes back beside them.
const PET_RETURN_DISTANCE: float = 32.0
## Wild boars this close to the player are charged by a tamed boar.
const DEFEND_DISTANCE: float = 10.0
## Where a returning tamed boar may stand, around the player's feet.
const RETURN_OFFSETS: PackedVector3Array = [
	Vector3(1.5, 0.0, 0.0), Vector3(-1.5, 0.0, 0.0), Vector3(0.0, 0.0, 1.5), Vector3(0.0, 0.0, -1.5),
]

## The wild boars out on the field.
var boars: Array[Boar] = []
## The tamed boars, never more than [constant MAX_PETS].
var pets: Array[Boar] = []
## True during a boss fight: no boar comes out.
var blocked: bool = false
## Rolls the spawn places; tests seed it.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _data: WorldData = null
var _prey: Node3D
var _cycle: DayCycle
var _inventory: Inventory
var _spawn_left: float = SPAWN_SECONDS


func setup(data: WorldData, prey: Node3D, cycle: DayCycle, inventory: Inventory) -> void:
	_data = data
	_prey = prey
	_cycle = cycle
	_inventory = inventory


## A grass block between [constant SPAWN_MIN_DISTANCE] and
## [constant SPAWN_MAX_DISTANCE] from [param center], or [constant NO_CELL].
## The platforms of the arena and of the altar are not grass.
static func spawn_cell(data: WorldData, center: Vector3, random: RandomNumberGenerator) -> Vector3i:
	for _try: int in SPAWN_TRIES:
		var angle: float = random.randf() * TAU
		var distance: float = random.randf_range(SPAWN_MIN_DISTANCE, SPAWN_MAX_DISTANCE)
		var x: int = floori(center.x + cos(angle) * distance)
		var z: int = floori(center.z + sin(angle) * distance)
		if not data.is_inside(x, 0, z):
			continue
		var y: int = data.surface_height(x, z)
		if y >= 0 and data.get_block_world(x, y, z) == BlockTable.GRASS:
			return Vector3i(x, y, z)
	return NO_CELL


static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _physics_process(delta: float) -> void:
	if _data == null:
		return
	for boar: Boar in boars.duplicate():
		if flat_distance(boar.feet(), _prey.global_position) > DESPAWN_DISTANCE:
			_take_away(boar)
	for pet: int in pets.size():
		if flat_distance(pets[pet].feet(), _prey.global_position) > PET_RETURN_DISTANCE:
			pets[pet].teleport(return_place(_data, _prey.global_position, pet))
	assign_defenders()
	_spawn_left -= delta
	if _spawn_left > 0.0:
		return
	_spawn_left += SPAWN_SECONDS
	if not blocked and boars.size() < MAX_BOARS:
		spawn()


## Brings out one boar on the grass around the player, in the form of the
## hour. Returns null when there is no room or no grass found.
func spawn() -> Boar:
	if _data == null or boars.size() >= MAX_BOARS:
		return null
	var cell: Vector3i = spawn_cell(_data, _prey.global_position, rng)
	if cell == NO_CELL:
		return null
	var form: BoarBrain.Form = BoarBrain.Form.NIGHT if _cycle.is_night() else BoarBrain.Form.DAY
	return spawn_at(Vector3(cell.x + 0.5, cell.y + 1.0, cell.z + 0.5), form)


## Brings out a boar of [param form] with its feet at [param feet].
func spawn_at(feet: Vector3, form: BoarBrain.Form) -> Boar:
	var boar: Boar = Boar.new()
	boar.setup(_data, feet, _prey, form)
	boar.hit_player.connect(hit_player.emit)
	boar.defeated.connect(_on_defeated.bind(boar))
	add_child(boar)
	boars.append(boar)
	return boar


## Tames [param boar], a wild boar of this spawner. False when there are
## already [constant MAX_PETS] tamed boars, or it is not a wild boar.
func tame(boar: Boar) -> bool:
	if pets.size() >= MAX_PETS or not boars.has(boar):
		return false
	boars.erase(boar)
	boar.tame()
	pets.append(boar)
	return true


## Brings back a tamed boar of [param form] at [param feet], from a save.
func restore_pet(feet: Vector3, form: BoarBrain.Form) -> Boar:
	if _data == null or pets.size() >= MAX_PETS:
		return null
	var boar: Boar = Boar.new()
	boar.setup(_data, feet, _prey, form)
	boar.tame()
	add_child(boar)
	pets.append(boar)
	return boar


## Gives each wild boar within [constant DEFEND_DISTANCE] of the player the
## nearest tamed boar; a tamed boar asked by two goes for the nearer one.
func assign_defenders() -> void:
	var player: Vector3 = _prey.global_position
	var best: Dictionary[Boar, float] = {}
	for pet: Boar in pets:
		pet.enemy = null
	for wild: Boar in boars:
		if not wild.is_hittable() or flat_distance(wild.feet(), player) > DEFEND_DISTANCE:
			continue
		var nearest: Boar = null
		for pet: Boar in pets:
			if nearest == null or pet.feet().distance_to(wild.feet()) < nearest.feet().distance_to(wild.feet()):
				nearest = pet
		if nearest == null:
			return
		var distance: float = nearest.feet().distance_to(wild.feet())
		if not best.has(nearest) or distance < best[nearest]:
			best[nearest] = distance
			nearest.enemy = wild


## A place beside [param player] where a boar fits, or the player's own feet.
## Each tamed boar, by its [param index], tries the places in its own order.
static func return_place(data: WorldData, player: Vector3, index: int = 0) -> Vector3:
	for place: int in RETURN_OFFSETS.size():
		var feet: Vector3 = player + RETURN_OFFSETS[(index + place) % RETURN_OFFSETS.size()]
		if GiantPlanner.solid_cells(data, BoarBrain.body_box(feet)).is_empty():
			return feet
	return player


## Takes every wild boar off the field: after the player's death. The tamed
## boars stay.
func calm() -> void:
	for boar: Boar in boars.duplicate():
		_take_away(boar)


func _take_away(boar: Boar) -> void:
	boars.erase(boar)
	remove_child(boar)
	boar.queue_free()


func _on_defeated(boar: Boar) -> void:
	# The boar frees itself after its last flash; the meat is lost when the
	# inventory is full.
	boars.erase(boar)
	_inventory.add(ItemTable.BOAR_MEAT, 1)
