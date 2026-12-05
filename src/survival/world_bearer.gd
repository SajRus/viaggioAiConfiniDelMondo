class_name WorldBearer
extends Boss

## The world-bearer (RF-24): a giant of blocks that walks straight at the
## player with the player's physics, jumps steps of one block and breaks what
## stops it. Close by it strikes the ground; farther away it throws blocks.
## Once defeated it flashes one last time and frees itself.

signal hit_player(damage: int, push: Vector3)
signal defeated

const MAX_HEALTH: int = 80
const WALK_SPEED: float = 3.5
const BREAK_SECONDS: float = 0.5
const STRIKE_DAMAGE: int = 5
const STRIKE_PUSH_SPEED: float = 10.0
const STRIKE_PUSH_LIFT: float = 5.0
## The column whose top block is thrown, this far behind the giant.
const THROW_SOURCE_DISTANCE: float = 2.0
const THROW_HEIGHT: float = 3.5
const PLAYER_HALF_HEIGHT: float = 0.9
const COLOR_STONE: Color = Color(0.42, 0.38, 0.34)
const COLOR_MOSS: Color = Color(0.3, 0.42, 0.25)
const COLOR_EYES: Color = Color(1.0, 0.55, 0.1)
const COLOR_FLASH: Color = Color(1.0, 0.25, 0.25)
const FLASH_SECONDS: float = 0.15
const STRIDE_SPEED: float = 6.0
const STRIDE_ANGLE: float = 0.5
const RAISED_ARM_ANGLE: float = 2.6

var health: int = MAX_HEALTH
## The node whose position is the feet the giant walks at.
var prey: Node3D
var action: GiantPlanner.Action = GiantPlanner.Action.WALK
var attacks: BearerAttacks = BearerAttacks.new()
## Collides with the world like the player. It moves; this node stays put.
var body: CharacterBody3D = CharacterBody3D.new()

var _world: WorldData
var _manager: ChunkManager
var _planner: GiantPlanner = GiantPlanner.new()
var _break_left: float = 0.0
var _flash_left: float = 0.0
var _stride: float = 0.0
var _stone: StandardMaterial3D = _material(COLOR_STONE)
var _moss: StandardMaterial3D = _material(COLOR_MOSS)
# Only the model turns: a turned collision box would stick out past the planner's box.
var _model: Node3D = Node3D.new()
var _left_leg: Node3D
var _right_leg: Node3D
var _left_arm: Node3D
var _right_arm: Node3D


## Stands the giant at [param start] in [param world], walking at [param target].
func setup(world: WorldData, manager: ChunkManager, start: Vector3, target: Node3D) -> void:
	_world = world
	_manager = manager
	prey = target
	body.position = start


func _ready() -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(GiantPlanner.HALF_WIDTH * 2.0, GiantPlanner.HEIGHT, GiantPlanner.HALF_WIDTH * 2.0)
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3.UP * GiantPlanner.HEIGHT * 0.5
	body.add_child(collision)
	add_child(body)
	body.add_child(_model)
	# Facing -Z. The limbs hang from hinges so they can swing.
	_left_leg = _add_limb(Vector3(-0.45, 1.6, 0.0), Vector3(0.75, 1.6, 0.75), _stone)
	_right_leg = _add_limb(Vector3(0.45, 1.6, 0.0), Vector3(0.75, 1.6, 0.75), _stone)
	_add_box(_model, Vector3(1.8, 1.4, 1.0), Vector3(0.0, 2.3, 0.0), _moss)
	_add_box(_model, Vector3(0.9, 0.8, 0.9), Vector3(0.0, 3.4, 0.0), _stone)
	_add_box(_model, Vector3(0.6, 0.15, 0.1), Vector3(0.0, 3.5, -0.46), _material(COLOR_EYES))
	_left_arm = _add_limb(Vector3(-1.15, 2.9, 0.0), Vector3(0.5, 1.8, 0.5), _stone)
	_right_arm = _add_limb(Vector3(1.15, 2.9, 0.0), Vector3(0.5, 1.8, 0.5), _stone)


func feet() -> Vector3:
	return body.global_position


func hitbox() -> AABB:
	return GiantPlanner.body_box(feet())


func is_hittable() -> bool:
	return health > 0


func take_hit(damage: int) -> int:
	if not is_hittable() or damage <= 0:
		return 0
	var dealt: int = mini(damage, health)
	health -= dealt
	_flash_left = FLASH_SECONDS
	if health == 0:
		defeated.emit()
	return dealt


func _physics_process(delta: float) -> void:
	if _world == null or prey == null or health == 0:
		return
	var goal: Vector3 = prey.global_position
	var direction: Vector3 = Vector3(goal.x - feet().x, 0.0, goal.z - feet().z)
	if direction.length_squared() > 0.0001:
		direction = direction.normalized()
		_model.rotation.y = atan2(-direction.x, -direction.z)
	_break_left = maxf(0.0, _break_left - delta)
	match attacks.update(delta, feet(), goal):
		BearerAttacks.Attack.STRIKE:
			hit_player.emit(STRIKE_DAMAGE, direction * STRIKE_PUSH_SPEED + Vector3.UP * STRIKE_PUSH_LIFT)
		BearerAttacks.Attack.THROW:
			_throw(direction, goal)
	var walk: Vector3 = direction
	if attacks.winding_up or BearerAttacks.in_reach(feet(), goal):
		walk = Vector3.ZERO
	var wants_jump: bool = false
	if body.is_on_floor() and walk != Vector3.ZERO:
		action = _planner.plan(_world, feet(), goal)
		if action == GiantPlanner.Action.JUMP:
			wants_jump = true
		elif action == GiantPlanner.Action.BREAK:
			walk = Vector3.ZERO
			if _break_left == 0.0:
				_break(_planner.target)
	else:
		action = GiantPlanner.Action.WALK
	var motion: Vector3 = PlayerMotion.next_velocity(body.velocity, walk, body.is_on_floor(), wants_jump, delta)
	body.velocity = Vector3(walk.x * WALK_SPEED, motion.y, walk.z * WALK_SPEED)
	body.move_and_slide()


func _process(delta: float) -> void:
	var swing: float = 0.0
	if body.velocity.x != 0.0 or body.velocity.z != 0.0:
		_stride += delta * STRIDE_SPEED
		swing = sin(_stride) * STRIDE_ANGLE
	_left_leg.rotation.x = swing
	_right_leg.rotation.x = -swing
	_left_arm.rotation.x = -swing
	_right_arm.rotation.x = swing
	if attacks.winding_up:
		_right_arm.rotation.x = RAISED_ARM_ANGLE
	elif action == GiantPlanner.Action.BREAK:
		_right_arm.rotation.x = 1.4 + sin(_break_left * TAU * 2.0) * 0.5
	_flash_left = maxf(0.0, _flash_left - delta)
	_stone.albedo_color = COLOR_FLASH if _flash_left > 0.0 else COLOR_STONE
	_moss.albedo_color = COLOR_FLASH if _flash_left > 0.0 else COLOR_MOSS
	if health == 0 and _flash_left == 0.0:
		queue_free()


## Torches held by the broken block are lost, like the blocks the giant breaks.
func _break(cell: Vector3i) -> void:
	if _manager.set_block(cell.x, cell.y, cell.z, BlockTable.AIR):
		BlockEditor.detach_torches(_manager, cell)
		_break_left = BREAK_SECONDS


## Tears the top block off the column behind the giant and throws it at the player.
func _throw(direction: Vector3, goal: Vector3) -> void:
	if _break_left > 0.0:
		attacks.retry_throw()
		return
	var source: Vector3 = feet() - direction * THROW_SOURCE_DISTANCE
	var x: int = floori(source.x)
	var z: int = floori(source.z)
	var y: int = _world.surface_height(x, z)
	# A torch on top is not thrown: the block under it is.
	while y >= 0 and BlockRegistry.collides[_world.get_block_world(x, y, z)] == 0:
		y -= 1
	if y < 0 or _world.get_block_world(x, y, z) == BlockTable.ALTAR:
		return
	_break(Vector3i(x, y, z))
	var block: ThrownBlock = ThrownBlock.new()
	block.setup(_world, feet() + Vector3.UP * THROW_HEIGHT, goal + Vector3.UP * PLAYER_HALF_HEIGHT, prey)
	block.hit_player.connect(hit_player.emit)
	add_child(block)


func _add_limb(hinge_position: Vector3, size: Vector3, material: Material) -> Node3D:
	var hinge: Node3D = Node3D.new()
	hinge.position = hinge_position
	_model.add_child(hinge)
	_add_box(hinge, size, Vector3.DOWN * size.y * 0.5, material)
	return hinge


func _add_box(parent: Node3D, size: Vector3, center: Vector3, material: Material) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = center
	parent.add_child(instance)


static func _material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	return material
