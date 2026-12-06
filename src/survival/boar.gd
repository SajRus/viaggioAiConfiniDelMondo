class_name Boar
extends Boss

## A wild boar (RF-28) of colored cubes. It moves with the player's physics and
## jumps steps of one block; it is struck like the bosses. Once defeated it
## flashes one last time and frees itself. Tamed (RF-36), it wears a red
## collar, follows its prey instead of charging it, and fights the wild boar
## in [member enemy]; blows pass through it.

signal hit_player(damage: int, push: Vector3)
signal defeated

const COLOR_DAY: Color = Color(0.45, 0.3, 0.18)
const COLOR_DAY_SNOUT: Color = Color(0.6, 0.42, 0.32)
const COLOR_NIGHT: Color = Color(0.2, 0.2, 0.22)
const COLOR_NIGHT_SNOUT: Color = Color(0.3, 0.3, 0.32)
const COLOR_TUSK: Color = Color(0.92, 0.9, 0.82)
const COLOR_DAY_EYES: Color = Color(0.05, 0.05, 0.05)
const COLOR_NIGHT_EYES: Color = Color(1.0, 0.1, 0.05)
const NIGHT_EYES_GLOW: float = 4.0
const COLOR_FLASH: Color = Color(1.0, 0.25, 0.25)
const COLOR_COLLAR: Color = Color(0.85, 0.08, 0.08)
## Boars are on a physics layer of their own: they bump into the world and the
## player, on layer 1, but not into each other, and the player, who only looks
## at layer 1, never feels them. Two boars in one place would otherwise be
## flung apart, and could push the player into the ground.
const BOAR_LAYER: int = 2
const BOAR_MASK: int = 1
const FLASH_SECONDS: float = 0.15
const STRIDE_SPEED: float = 10.0
const STRIDE_ANGLE: float = 0.6
## The hinges of the four legs: front left, front right, back left, back right.
const LEG_HINGES: PackedVector3Array = [
	Vector3(-0.25, 0.4, -0.3), Vector3(0.25, 0.4, -0.3), Vector3(-0.25, 0.4, 0.3), Vector3(0.25, 0.4, 0.3),
]

var brain: BoarBrain
## The node whose position is the feet the boar charges at.
var prey: Node3D
## Collides with the world like the player. It moves; this node stays put.
var body: CharacterBody3D = CharacterBody3D.new()
var tamed: bool = false
## Tamed only: the wild boar to charge, or null.
var enemy: Boar = null

var _world: WorldData
var _flash_left: float = 0.0
var _stride: float = 0.0
var _hide: StandardMaterial3D
var _snout: StandardMaterial3D
var _model: Node3D = Node3D.new()
var _legs: Array[Node3D] = []


## Stands a boar of [param form] at [param start] in [param world], with [param target] as its prey.
func setup(world: WorldData, start: Vector3, target: Node3D, form: BoarBrain.Form) -> void:
	_world = world
	prey = target
	brain = BoarBrain.new(form)
	body.position = start


func _ready() -> void:
	var night: bool = brain.form == BoarBrain.Form.NIGHT
	_hide = _material(COLOR_NIGHT if night else COLOR_DAY)
	_snout = _material(COLOR_NIGHT_SNOUT if night else COLOR_DAY_SNOUT)
	var eyes: StandardMaterial3D = _material(COLOR_NIGHT_EYES if night else COLOR_DAY_EYES)
	if night:
		# Red eyes that light themselves stand out in the dark.
		eyes.emission_enabled = true
		eyes.emission = COLOR_NIGHT_EYES
		eyes.emission_energy_multiplier = NIGHT_EYES_GLOW
	body.collision_layer = BOAR_LAYER
	body.collision_mask = BOAR_MASK
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(BoarBrain.HALF_WIDTH * 2.0, BoarBrain.HEIGHT, BoarBrain.HALF_WIDTH * 2.0)
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3.UP * BoarBrain.HEIGHT * 0.5
	body.add_child(collision)
	add_child(body)
	body.add_child(_model)
	# Facing -Z. The legs hang from hinges so they can swing.
	for corner: Vector3 in LEG_HINGES:
		var hinge: Node3D = Node3D.new()
		hinge.position = corner
		_model.add_child(hinge)
		_add_box(hinge, Vector3(0.2, 0.4, 0.2), Vector3.DOWN * 0.2, _hide)
		_legs.append(hinge)
	_add_box(_model, Vector3(0.75, 0.5, 0.9), Vector3(0.0, 0.62, 0.05), _hide)
	_add_box(_model, Vector3(0.55, 0.45, 0.35), Vector3(0.0, 0.68, -0.52), _hide)
	_add_box(_model, Vector3(0.3, 0.22, 0.12), Vector3(0.0, 0.6, -0.74), _snout)
	var tusk: StandardMaterial3D = _material(COLOR_TUSK)
	_add_box(_model, Vector3(0.06, 0.16, 0.06), Vector3(-0.18, 0.55, -0.76), tusk)
	_add_box(_model, Vector3(0.06, 0.16, 0.06), Vector3(0.18, 0.55, -0.76), tusk)
	_add_box(_model, Vector3(0.1, 0.08, 0.04), Vector3(-0.15, 0.8, -0.7), eyes)
	_add_box(_model, Vector3(0.1, 0.08, 0.04), Vector3(0.15, 0.8, -0.7), eyes)
	if tamed:
		_add_collar()


func _enter_tree() -> void:
	if not tamed:
		super()


## Makes the boar a friend for good: out of the bosses, with a collar.
func tame() -> void:
	tamed = true
	remove_from_group(Boss.GROUP)
	if is_node_ready():
		_add_collar()


## Moves the boar at once, as after the player went far away.
func teleport(feet_position: Vector3) -> void:
	body.global_position = feet_position
	body.velocity = Vector3.ZERO


func feet() -> Vector3:
	return body.global_position


func hitbox() -> AABB:
	return BoarBrain.body_box(feet())


func is_hittable() -> bool:
	return brain.health > 0 and not tamed


func take_hit(damage: int) -> int:
	if tamed:
		return 0
	var dealt: int = brain.take_hit(damage)
	if dealt == 0:
		return 0
	_flash_left = FLASH_SECONDS
	if brain.health == 0:
		defeated.emit()
	return dealt


func _physics_process(delta: float) -> void:
	if _world == null or prey == null or brain.health == 0:
		return
	var goal: Vector3 = prey.global_position
	var walk: Vector3 = Vector3.ZERO
	if tamed:
		walk = _defend(delta, goal)
	else:
		walk = brain.velocity(delta, feet(), goal)
		if brain.strike(feet(), goal):
			var away: Vector3 = Vector3(goal.x - feet().x, 0.0, goal.z - feet().z).normalized()
			hit_player.emit(BoarBrain.damage_of(brain.form), away * BoarBrain.PUSH_SPEED + Vector3.UP * BoarBrain.PUSH_LIFT)
	if walk != Vector3.ZERO:
		_model.rotation.y = atan2(-walk.x, -walk.z)
	var wants_jump: bool = body.is_on_floor() and BoarBrain.wants_jump(_world, feet(), walk)
	var motion: Vector3 = PlayerMotion.next_velocity(body.velocity, Vector3.ZERO, body.is_on_floor(), wants_jump, delta)
	body.velocity = Vector3(walk.x, motion.y, walk.z)
	body.move_and_slide()


func _process(delta: float) -> void:
	var swing: float = 0.0
	if body.velocity.x != 0.0 or body.velocity.z != 0.0:
		_stride += delta * STRIDE_SPEED
		swing = sin(_stride) * STRIDE_ANGLE
	for index: int in _legs.size():
		# Diagonal legs move together.
		_legs[index].rotation.x = swing if index == 0 or index == 3 else -swing
	_flash_left = maxf(0.0, _flash_left - delta)
	var night: bool = brain.form == BoarBrain.Form.NIGHT
	_hide.albedo_color = COLOR_FLASH if _flash_left > 0.0 else (COLOR_NIGHT if night else COLOR_DAY)
	if brain.health == 0 and _flash_left == 0.0:
		queue_free()


## Follows the player, or charges [member enemy] and strikes it on contact.
func _defend(delta: float, player: Vector3) -> Vector3:
	if enemy != null and not is_instance_valid(enemy):
		enemy = null
	if enemy != null and not enemy.is_hittable():
		enemy = null
	var target: Vector3 = Vector3.INF if enemy == null else enemy.feet()
	var walk: Vector3 = brain.tamed_velocity(delta, feet(), player, target)
	if enemy != null and brain.strike_boar(feet(), target):
		enemy.take_hit(BoarBrain.damage_of(brain.form))
	return walk


## A band round the neck, a little wider than the head, just before the body.
func _add_collar() -> void:
	_add_box(_model, Vector3(0.62, 0.5, 0.08), Vector3(0.0, 0.68, -0.43), _material(COLOR_COLLAR))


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
