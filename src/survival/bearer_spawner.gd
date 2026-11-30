class_name BearerSpawner
extends Node3D

## Brings out the world-bearer next to the altar once the gems are placed, and
## again at full health when the player comes back after dying.

signal hit_player(damage: int, push: Vector3)
signal bearer_defeated

## From the altar block to the giant's feet: on the platform, north of the altar.
const SPAWN_OFFSET: Vector3 = Vector3(0.5, 0.0, -1.5)
## The giant comes back when the player is this close to the altar.
const RETURN_DISTANCE: float = 16.0

## The giant out on the field, or null.
var bearer: WorldBearer = null
var summoned: bool = false
var defeated: bool = false

var _data: WorldData = null
var _manager: ChunkManager
var _prey: Node3D
var _spawn: Vector3


func setup(data: WorldData, manager: ChunkManager, prey: Node3D) -> void:
	_data = data
	_manager = manager
	_prey = prey


## The gems are on the altar at [param altar_cell]: the giant comes out.
func summon(altar_cell: Vector3i) -> void:
	if summoned or _data == null:
		return
	summoned = true
	_spawn = Vector3(altar_cell) + SPAWN_OFFSET
	_bring_out()


## A reloaded journey: the gems are on the altar at [param altar_cell]. An
## undefeated giant comes back when the player comes near.
func restore(altar_cell: Vector3i, was_defeated: bool) -> void:
	summoned = true
	defeated = was_defeated
	_spawn = Vector3(altar_cell) + SPAWN_OFFSET


## Takes the giant off the field: after the player's death.
func calm() -> void:
	if bearer == null:
		return
	remove_child(bearer)
	bearer.queue_free()
	bearer = null


func _physics_process(_delta: float) -> void:
	if not summoned or defeated or bearer != null:
		return
	var flat: Vector2 = Vector2(_prey.global_position.x - _spawn.x, _prey.global_position.z - _spawn.z)
	if flat.length() <= RETURN_DISTANCE:
		_bring_out()


func _bring_out() -> void:
	bearer = WorldBearer.new()
	bearer.setup(_data, _manager, _spawn, _prey)
	bearer.hit_player.connect(hit_player.emit)
	bearer.defeated.connect(_on_defeated)
	add_child(bearer)


func _on_defeated() -> void:
	defeated = true
	# The giant frees itself after its last flash.
	bearer = null
	bearer_defeated.emit()
