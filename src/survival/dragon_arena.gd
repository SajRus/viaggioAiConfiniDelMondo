class_name DragonArena
extends Node3D

## The dragon's arena (RF-22): wakes the Dragon of the Borders when the player
## stands on it and hands over the Border Gem once the dragon is defeated.

signal hit_player(damage: int, push: Vector3)
signal dragon_defeated

## Below the feet, to find the block the player stands on.
const FOOTING: float = 0.05

## The awake dragon, or null.
var dragon: Dragon = null
var defeated: bool = false
## The Border Gem, waiting for room in the inventory.
var gem_pending: bool = false

var _data: WorldData = null
var _inventory: Inventory
var _prey: Node3D
## Middle of the arena's top face.
var _center: Vector3
var _half_size: float


## [param top_block] is the arena block in the middle, [param half] the blocks
## from it to the edge. The dragon aims at [param prey] and the gem goes to
## [param inventory].
func setup(data: WorldData, top_block: Vector3i, half: int, inventory: Inventory, prey: Node3D) -> void:
	_data = data
	_center = Vector3(top_block.x + 0.5, top_block.y + 1.0, top_block.z + 0.5)
	_half_size = half + 0.5
	_inventory = inventory
	_prey = prey


## True when [param feet] stand on arena stone inside the arena's square.
func is_on_arena(feet: Vector3) -> bool:
	if _data == null:
		return false
	if absf(feet.x - _center.x) > _half_size or absf(feet.z - _center.z) > _half_size:
		return false
	var block: int = _data.get_block_world(floori(feet.x), floori(feet.y - FOOTING), floori(feet.z))
	return block == BlockTable.ARENA_STONE


## Puts an awake dragon back to sleep: after the player's death.
func calm() -> void:
	if dragon == null:
		return
	remove_child(dragon)
	dragon.queue_free()
	dragon = null


func _physics_process(_delta: float) -> void:
	if gem_pending and _inventory.add(ItemTable.BORDER_GEM, 1) == 1:
		gem_pending = false
	if dragon == null and not defeated and _prey != null and is_on_arena(_prey.global_position):
		_wake()


func _wake() -> void:
	dragon = Dragon.new()
	dragon.brain = DragonBrain.new(_center, _half_size)
	dragon.prey = _prey
	dragon.brain.hit_player.connect(hit_player.emit)
	dragon.brain.defeated.connect(_on_defeated)
	add_child(dragon)


func _on_defeated() -> void:
	defeated = true
	# The dragon frees itself after its last flash.
	dragon = null
	gem_pending = _inventory.add(ItemTable.BORDER_GEM, 1) == 0
	dragon_defeated.emit()
