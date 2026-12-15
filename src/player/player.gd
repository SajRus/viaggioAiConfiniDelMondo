class_name Player
extends CharacterBody3D

## Emitted when the player touches the ground, with the height fallen from the
## highest point reached since leaving it.
signal landed(fall_height: float)
## Creative flight (RF-10) started or ended.
signal flight_changed(on: bool)

const HALF_WIDTH: float = 0.3
const HEIGHT: float = 1.8
const LOOK_SPEED: float = 0.003
const MAX_PITCH: float = 1.5
## Standing on a block or against a wall touches it: only a deeper overlap counts.
const FIT_TOLERANCE: float = 0.05
## Horizontal push lost every second after a blow.
const PUSH_DECAY: float = 18.0
## Water that only touches the skin of the body does not count.
const WATER_TOLERANCE: float = 0.01

## When false, [member wish_move] and [member wish_jump] are set from code.
@export var human_controlled: bool = false

## X moves along world or view right, Y moves forward.
var wish_move: Vector2 = Vector2.ZERO
var wish_jump: bool = false
## In flight: sink instead of keeping the height.
var wish_sink: bool = false
## Creative only: F starts and ends the flight.
var can_fly: bool = false
var flying: bool = false
## The blocks to swim in; without a world there is no water.
var blocks: WorldData = null
var in_water: bool = false
var yaw: float = 0.0
var pitch: float = 0.0

var _airborne: bool = false
var _peak_y: float = 0.0
var _push: Vector3 = Vector3.ZERO
var _lift: float = 0.0
## The last step ended the swim: against a bank, the player can jump onto it.
var _left_water: bool = false

@onready var _head: Node3D = $Head


## Box of a player standing at [param feet], shrunk by [param tolerance] per side.
static func box_at(feet: Vector3, tolerance: float) -> AABB:
	var corner: Vector3 = feet - Vector3(HALF_WIDTH, 0.0, HALF_WIDTH)
	return AABB(corner, Vector3(HALF_WIDTH * 2.0, HEIGHT, HALF_WIDTH * 2.0)).grow(-tolerance)


## True when a player can stand at [param feet] in [param world]: not under the
## world and not inside a block that bodies bump into.
static func fits_at(world: WorldData, feet: Vector3) -> bool:
	return feet.y >= 0.0 and GiantPlanner.solid_cells(world, box_at(feet, FIT_TOLERANCE)).is_empty()


## True when a player at [param feet] touches water in [param world].
static func touches_water(world: WorldData, feet: Vector3) -> bool:
	var box: AABB = box_at(feet, WATER_TOLERANCE)
	var low: Vector3i = Vector3i(box.position.floor())
	var high: Vector3i = Vector3i(box.end.floor())
	for y: int in range(low.y, high.y + 1):
		for z: int in range(low.z, high.z + 1):
			for x: int in range(low.x, high.x + 1):
				if BlockRegistry.liquid[world.get_block_world(x, y, z)] != 0:
					return true
	return false


func _physics_process(delta: float) -> void:
	if human_controlled:
		_read_keyboard()
	if flying:
		_fly()
		return
	if in_water:
		velocity = PlayerMotion.swim_velocity(_wish_direction(), wish_jump)
	else:
		var can_jump: bool = is_on_floor() or (_left_water and wish_jump and is_on_wall())
		velocity = PlayerMotion.next_velocity(velocity, _wish_direction(), can_jump, wish_jump, delta)
	if _lift > 0.0:
		velocity.y = _lift
		_lift = 0.0
	velocity += _push
	_push = _push.move_toward(Vector3.ZERO, PUSH_DECAY * delta)
	move_and_slide()
	_update_water()
	_track_fall()


func _unhandled_input(event: InputEvent) -> void:
	if not human_controlled:
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_F:
		set_flying(not flying)
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= motion.relative.x * LOOK_SPEED
		pitch = clampf(pitch - motion.relative.y * LOOK_SPEED, -MAX_PITCH, MAX_PITCH)
		_head.rotation = Vector3(pitch, yaw, 0.0)


## Starts or ends the flight; it never starts without [member can_fly].
func set_flying(on: bool) -> void:
	if on == flying or (on and not can_fly):
		return
	flying = on
	velocity = Vector3.ZERO
	in_water = false
	_left_water = false
	# The height of a fall is measured from where the flight ends.
	_airborne = false
	flight_changed.emit(flying)


## Knocks the player back: the horizontal part fades, the vertical part is a jump.
func push(impulse: Vector3) -> void:
	_push = Vector3(impulse.x, 0.0, impulse.z)
	_lift = impulse.y


## Moves the player without a fall: used to respawn.
func teleport(feet: Vector3) -> void:
	global_position = feet
	velocity = Vector3.ZERO
	_push = Vector3.ZERO
	_lift = 0.0
	_airborne = false
	in_water = false
	_left_water = false


func _update_water() -> void:
	var was_in_water: bool = in_water
	in_water = blocks != null and touches_water(blocks, global_position)
	_left_water = was_in_water and not in_water


func _track_fall() -> void:
	if in_water:
		# Water breaks the fall: its height is measured from where the swim ends.
		_airborne = false
		return
	var y: float = global_position.y
	if not is_on_floor():
		_peak_y = maxf(_peak_y, y) if _airborne else y
		_airborne = true
	elif _airborne:
		_airborne = false
		landed.emit(_peak_y - y)


func _read_keyboard() -> void:
	wish_move = Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	)
	wish_jump = Input.is_physical_key_pressed(KEY_SPACE)
	wish_sink = Input.is_physical_key_pressed(KEY_SHIFT)


## One physics step of flight. Sinking onto the ground ends it.
func _fly() -> void:
	var climb: int = int(wish_jump) - int(wish_sink)
	velocity = PlayerMotion.fly_velocity(_wish_direction(), climb, global_position.y)
	move_and_slide()
	if global_position.y > PlayerMotion.FLY_CEILING:
		global_position.y = PlayerMotion.FLY_CEILING
	if climb < 0 and is_on_floor():
		set_flying(false)


func _wish_direction() -> Vector3:
	return Vector3(wish_move.x, 0.0, -wish_move.y).limit_length(1.0).rotated(Vector3.UP, yaw)
