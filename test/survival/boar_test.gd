extends GdUnitTestSuite

const GROUND: int = 10
const START: Vector3 = Vector3(8.5, GROUND, 24.5)

var _world: FlatWorld
var _prey: Node3D
var _boar: Boar


func before_test() -> void:
	_world = FlatWorld.new(self, 3, GROUND)
	_prey = auto_free(Node3D.new())
	add_child(_prey)


func after_test() -> void:
	_world.free_nodes()


func _bring_out(prey_feet: Vector3, form: BoarBrain.Form = BoarBrain.Form.DAY) -> void:
	_prey.global_position = prey_feet
	_boar = auto_free(Boar.new())
	_boar.setup(_world.data, START, _prey, form)
	add_child(_boar)


func _run_ticks(ticks: int) -> void:
	for _tick: int in ticks:
		await get_tree().physics_frame


func test_can_be_struck_like_a_boss() -> void:
	_bring_out(Vector3(8.5, GROUND, 4.5))

	assert_bool(_boar.is_in_group(Boss.GROUP)).is_true()
	assert_bool(_boar.is_hittable()).is_true()
	assert_bool(_boar.hitbox().has_point(START + Vector3.UP * 0.5)).is_true()
	assert_bool(_boar.hitbox().has_point(START + Vector3.UP * 1.2)).is_false()


func test_charges_the_player_and_strikes_with_a_push() -> void:
	var blows: Array[int] = []
	var pushes: Array[Vector3] = []
	_bring_out(Vector3(8.5, GROUND, 18.5))
	_boar.hit_player.connect(func(damage: int, push: Vector3) -> void:
		blows.append(damage)
		pushes.append(push))

	await _run_ticks(200)

	assert_float(_boar.feet().z).is_between(18.0, 20.0)
	assert_float(_boar.feet().y).is_equal_approx(GROUND, 0.02)
	# The prey never moves: a blow on contact, then one every 1.5 s.
	assert_array(blows).is_equal([2, 2] as Array[int])
	assert_float(pushes[0].z).is_less(0.0)
	assert_float(pushes[0].y).is_equal(BoarBrain.PUSH_LIFT)


func test_the_night_boar_is_stronger() -> void:
	var blows: Array[int] = []
	_bring_out(Vector3(8.5, GROUND, 23.0), BoarBrain.Form.NIGHT)
	_boar.hit_player.connect(func(damage: int, _push: Vector3) -> void: blows.append(damage))

	await _run_ticks(20)

	assert_int(_boar.brain.health).is_equal(30)
	assert_array(blows).is_equal([3] as Array[int])


func test_jumps_a_step_of_one_block() -> void:
	for z: int in 22:
		for x: int in 48:
			_world.data.set_block_world(x, GROUND, z, BlockTable.STONE)
	_world.rebuild()
	_bring_out(Vector3(8.5, GROUND + 1, 14.5))

	await _run_ticks(180)

	assert_float(_boar.feet().z).is_less(20.0)
	assert_float(_boar.feet().y).is_equal_approx(GROUND + 1, 0.02)


func test_a_wall_of_two_blocks_stops_it_and_stays_whole() -> void:
	for x: int in 48:
		_world.data.set_block_world(x, GROUND, 21, BlockTable.STONE)
		_world.data.set_block_world(x, GROUND + 1, 21, BlockTable.STONE)
	_world.rebuild()
	_bring_out(Vector3(8.5, GROUND, 14.5))

	await _run_ticks(120)

	assert_float(_boar.feet().z).is_greater(22.0)
	assert_int(_world.data.get_block_world(8, GROUND + 1, 21)).is_equal(BlockTable.STONE)


func test_defeated_it_flashes_and_frees_itself() -> void:
	var defeats: Array[int] = [0]
	_bring_out(Vector3(8.5, GROUND, 4.5))
	_boar.defeated.connect(func() -> void: defeats[0] += 1)

	assert_int(_boar.take_hit(Combat.STONE_SWORD_DAMAGE)).is_equal(5)
	assert_int(_boar.take_hit(Combat.STONE_SWORD_DAMAGE)).is_equal(5)
	assert_int(_boar.take_hit(Combat.STONE_SWORD_DAMAGE)).is_equal(0)
	assert_bool(_boar.is_hittable()).is_false()
	await get_tree().create_timer(Boar.FLASH_SECONDS * 2.0).timeout

	assert_int(defeats[0]).is_equal(1)
	assert_bool(is_instance_valid(_boar)).is_false()


func test_a_tamed_boar_wears_a_collar_and_blows_pass_through_it() -> void:
	_bring_out(Vector3(8.5, GROUND, 22.5))
	var parts: int = _boar.body.get_child(1).get_child_count()

	_boar.tame()

	assert_bool(_boar.is_in_group(Boss.GROUP)).is_false()
	assert_bool(_boar.is_hittable()).is_false()
	assert_int(_boar.take_hit(5)).is_equal(0)
	assert_int(_boar.brain.health).is_equal(BoarBrain.DAY_HEALTH)
	assert_int(_boar.body.get_child(1).get_child_count()).is_equal(parts + 1)


func test_a_tamed_boar_follows_without_striking_the_player() -> void:
	var blows: Array[int] = []
	_bring_out(Vector3(8.5, GROUND, 14.5))
	_boar.tame()
	_boar.hit_player.connect(func(damage: int, _push: Vector3) -> void: blows.append(damage))

	await _run_ticks(200)

	# It stops between three and four blocks from the player.
	assert_float(_boar.feet().z).is_between(17.4, 18.6)
	assert_array(blows).is_empty()


func test_a_tamed_boar_fights_its_enemy_to_the_end() -> void:
	_bring_out(Vector3(8.5, GROUND, 4.5))
	_boar.tame()
	# Not auto-freed: once defeated it frees itself.
	var wild: Boar = Boar.new()
	wild.setup(_world.data, Vector3(8.5, GROUND, 30.5), _boar.body, BoarBrain.Form.DAY)
	add_child(wild)
	_boar.enemy = wild

	await _run_ticks(600)

	# Ten points of health, two damage a blow, a blow every 1.5 s.
	assert_bool(is_instance_valid(wild)).is_false()
	assert_int(_boar.brain.health).is_equal(BoarBrain.DAY_HEALTH)


func test_boars_in_the_same_place_do_not_fly_apart() -> void:
	_prey.global_position = Vector3(8.5, GROUND, 4.5)
	var pets: Array[Boar] = []
	for _pet: int in 4:
		var pet: Boar = auto_free(Boar.new())
		pet.setup(_world.data, START, _prey, BoarBrain.Form.DAY)
		pet.tame()
		add_child(pet)
		pets.append(pet)
	# Far enough from the prey to stand still: only the physics could move them.
	_prey.global_position = START + Vector3(0.0, 0.0, -3.5)

	await _run_ticks(30)

	for pet: Boar in pets:
		assert_float(Vector2(pet.feet().x - START.x, pet.feet().z - START.z).length()).is_less(0.1)
		assert_float(pet.feet().y).is_equal_approx(GROUND, 0.02)


func test_a_boar_inside_the_player_does_not_push_them() -> void:
	var scene: PackedScene = load("res://src/player/player.tscn")
	var player: Player = auto_free(scene.instantiate())
	add_child(player)
	player.global_position = START
	_bring_out(START + Vector3(0.0, 0.0, -20.0))
	_boar.tame()
	for _tick: int in 10:
		await get_tree().physics_frame
	var settled: Vector3 = player.global_position

	_boar.teleport(settled + Vector3(0.2, 0.0, 0.0))
	await _run_ticks(30)

	assert_vector(player.global_position).is_equal_approx(settled, Vector3.ONE * 0.02)
