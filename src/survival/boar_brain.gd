class_name BoarBrain
extends RefCounted

## The wild boar (RF-28) without nodes: it wanders until the player comes
## within [constant CHASE_DISTANCE], then charges and strikes on contact. A
## tamed boar (RF-36) follows the player instead, and charges the wild boar it
## defends the player from.

enum Form { DAY, NIGHT }

const HALF_WIDTH: float = 0.45
const HEIGHT: float = 1.0
const WANDER_SPEED: float = 2.0
const CHARGE_SPEED: float = 4.5
const CHASE_DISTANCE: float = 12.0
const WANDER_MIN_SECONDS: float = 2.0
const WANDER_MAX_SECONDS: float = 5.0
const ATTACK_COOLDOWN: float = 1.5
## The boar touches the player when their boxes are this close.
const TOUCH_MARGIN: float = 0.15
const DAY_HEALTH: int = 10
const NIGHT_HEALTH: int = 30
const DAY_DAMAGE: int = 2
const NIGHT_DAMAGE: int = 3
const PUSH_SPEED: float = 6.0
const PUSH_LIFT: float = 4.0
## How far ahead the boar looks for a step to jump.
const PROBE_DISTANCE: float = 0.3
## A jump lifts the feet about 1.47 blocks: one block of step plus a margin.
const JUMP_RISE: float = 1.5
const EPSILON: float = 0.001
## The player's feet closer than this count as reached: no turning on the spot.
const ARRIVED: float = 0.05
## A tamed boar sets off after the player beyond this distance and stops within the next.
const FOLLOW_START: float = 4.0
const FOLLOW_STOP: float = 3.0

var form: Form
var health: int
var charging: bool = false
## Tamed: walking after the player.
var following: bool = false
## Rolls the wandering directions; tests seed it.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _cooldown_left: float = 0.0
var _wander_direction: Vector3 = Vector3.ZERO
var _wander_left: float = 0.0


func _init(boar_form: Form = Form.DAY) -> void:
	form = boar_form
	health = max_health(boar_form)


static func max_health(boar_form: Form) -> int:
	return NIGHT_HEALTH if boar_form == Form.NIGHT else DAY_HEALTH


static func damage_of(boar_form: Form) -> int:
	return NIGHT_DAMAGE if boar_form == Form.NIGHT else DAY_DAMAGE


static func body_box(feet: Vector3) -> AABB:
	return AABB(feet - Vector3(HALF_WIDTH, 0.0, HALF_WIDTH), Vector3(HALF_WIDTH * 2.0, HEIGHT, HALF_WIDTH * 2.0))


static func touches(feet: Vector3, goal: Vector3) -> bool:
	return body_box(feet).grow(TOUCH_MARGIN).intersects(Player.box_at(goal, 0.0))


## True when a step of one block stands in the way of [param walk] and there is
## room to jump it. A wall of two blocks stops the boar: it breaks nothing.
static func wants_jump(world: WorldData, feet: Vector3, walk: Vector3) -> bool:
	if walk == Vector3.ZERO:
		return false
	var body: AABB = body_box(feet)
	var probe: AABB = AABB(body.position + walk.normalized() * PROBE_DISTANCE, body.size)
	if GiantPlanner.solid_cells(world, probe).is_empty():
		return false
	var headroom: Array[Vector3i] = GiantPlanner.solid_cells(world, AABB(probe.position + Vector3.UP, probe.size))
	headroom.append_array(GiantPlanner.solid_cells(world, AABB(body.position + Vector3.UP * JUMP_RISE, body.size)))
	return headroom.is_empty()


## The horizontal velocity for one frame of a boar at [param feet], with the
## player's feet at [param goal].
func velocity(delta: float, feet: Vector3, goal: Vector3) -> Vector3:
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	var flat: Vector3 = Vector3(goal.x - feet.x, 0.0, goal.z - feet.z)
	charging = flat.length() <= CHASE_DISTANCE
	if charging:
		if flat.length() < ARRIVED:
			return Vector3.ZERO
		return flat.normalized() * CHARGE_SPEED
	_wander_left -= delta
	if _wander_left <= 0.0:
		var angle: float = rng.randf() * TAU
		_wander_direction = Vector3(cos(angle), 0.0, sin(angle))
		_wander_left = rng.randf_range(WANDER_MIN_SECONDS, WANDER_MAX_SECONDS)
	return _wander_direction * WANDER_SPEED


## The horizontal velocity for one frame of a tamed boar at [param feet]: at
## the charge speed towards [param enemy], the feet of the wild boar it
## defends from, or else after the player's feet at [param player] when they
## are beyond [constant FOLLOW_START], until within [constant FOLLOW_STOP].
## [param enemy] is [code]Vector3.INF[/code] without a wild boar to charge.
func tamed_velocity(delta: float, feet: Vector3, player: Vector3, enemy: Vector3) -> Vector3:
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	if enemy.is_finite():
		following = false
		charging = true
		var to_enemy: Vector3 = Vector3(enemy.x - feet.x, 0.0, enemy.z - feet.z)
		if to_enemy.length() < ARRIVED:
			return Vector3.ZERO
		return to_enemy.normalized() * CHARGE_SPEED
	charging = false
	var flat: Vector3 = Vector3(player.x - feet.x, 0.0, player.z - feet.z)
	if flat.length() > FOLLOW_START:
		following = true
	elif flat.length() <= FOLLOW_STOP:
		following = false
	return flat.normalized() * CHARGE_SPEED if following else Vector3.ZERO


## True once per [constant ATTACK_COOLDOWN] while the boar touches the player.
func strike(feet: Vector3, goal: Vector3) -> bool:
	if health == 0 or _cooldown_left > 0.0 or not touches(feet, goal):
		return false
	_cooldown_left = ATTACK_COOLDOWN
	return true


## True once per [constant ATTACK_COOLDOWN] while a tamed boar at [param feet]
## touches the wild boar at [param enemy].
func strike_boar(feet: Vector3, enemy: Vector3) -> bool:
	if health == 0 or _cooldown_left > 0.0:
		return false
	if not body_box(feet).grow(TOUCH_MARGIN).intersects(body_box(enemy)):
		return false
	_cooldown_left = ATTACK_COOLDOWN
	return true


## Returns the damage actually taken.
func take_hit(damage: int) -> int:
	if health == 0 or damage <= 0:
		return 0
	var dealt: int = mini(damage, health)
	health -= dealt
	return dealt
