class_name ThrownBlock
extends MeshInstance3D

## A block thrown by the world-bearer: flies straight and hurts the player it touches.

signal hit_player(damage: int, push: Vector3)

const SIZE: float = 0.8
const SPEED: float = 15.0
const MAX_DISTANCE: float = 40.0
const DAMAGE: int = 3
const PUSH_SPEED: float = 6.0
const PUSH_LIFT: float = 4.0
const COLOR: Color = Color(0.45, 0.36, 0.27)

var flown: float = 0.0
## The node whose position is the feet of the player it can hit.
var prey: Node3D

var _world: WorldData
var _direction: Vector3


## Flies from [param from] towards [param to], stopped by the blocks of [param world].
func setup(world: WorldData, from: Vector3, to: Vector3, target: Node3D) -> void:
	_world = world
	_direction = from.direction_to(to)
	prey = target
	position = from
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3.ONE * SIZE
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = COLOR
	material.roughness = 1.0
	box.material = material
	mesh = box


func _physics_process(delta: float) -> void:
	if not advance(delta, prey.global_position):
		queue_free()


## Moves one step; false once the block is gone: on the player, in a block or too far.
func advance(delta: float, player_feet: Vector3) -> bool:
	var step: float = minf(SPEED * delta, MAX_DISTANCE - flown)
	position += _direction * step
	flown += step
	var box: AABB = AABB(position - Vector3.ONE * SIZE * 0.5, Vector3.ONE * SIZE)
	if box.intersects(Player.box_at(player_feet, 0.0)):
		var away: Vector3 = Vector3(_direction.x, 0.0, _direction.z).normalized()
		hit_player.emit(DAMAGE, away * PUSH_SPEED + Vector3.UP * PUSH_LIFT)
		return false
	var cell: Vector3i = Vector3i(position.floor())
	if BlockRegistry.collides[_world.get_block_world(cell.x, cell.y, cell.z)] == 1:
		return false
	return flown < MAX_DISTANCE
