extends GdUnitTestSuite

const TICK: float = 1.0 / 60.0
const GROUND: int = 10
const FROM: Vector3 = Vector3(4.5, GROUND + 3.5, 8.5)

var _world: WorldData


func before_test() -> void:
	_world = WorldData.new(4, 1)
	for z: int in ChunkData.SIZE_Z:
		for x: int in ChunkData.SIZE_X * 4:
			for y: int in GROUND:
				_world.set_block_world(x, y, z, BlockTable.STONE)


func _block(to: Vector3) -> ThrownBlock:
	var block: ThrownBlock = auto_free(ThrownBlock.new())
	block.setup(_world, FROM, to, null)
	return block


## Advances until the block is gone; returns the ticks it flew.
func _fly(block: ThrownBlock, player_feet: Vector3) -> int:
	for tick: int in 600:
		if not block.advance(TICK, player_feet):
			return tick + 1
	return -1


func test_hits_the_player_it_was_thrown_at() -> void:
	var feet: Vector3 = Vector3(14.5, GROUND, 8.5)
	var block: ThrownBlock = _block(feet + Vector3.UP * 0.9)
	var blows: Array[Vector3] = []
	block.hit_player.connect(func(damage: int, push: Vector3) -> void:
		assert_int(damage).is_equal(ThrownBlock.DAMAGE)
		blows.append(push)
	)

	_fly(block, feet)

	assert_int(blows.size()).is_equal(1)
	assert_float(blows[0].x).is_equal_approx(ThrownBlock.PUSH_SPEED, 0.0001)
	assert_float(blows[0].y).is_equal(ThrownBlock.PUSH_LIFT)
	assert_float(block.flown).is_less(10.0)


func test_a_player_who_steps_aside_is_missed() -> void:
	var block: ThrownBlock = _block(Vector3(14.5, GROUND + 0.9, 8.5))
	var blows: Array[int] = [0]
	block.hit_player.connect(func(_damage: int, _push: Vector3) -> void: blows[0] += 1)

	_fly(block, Vector3(14.5, GROUND, 11.5))

	assert_int(blows[0]).is_equal(0)


func test_stops_in_a_solid_block() -> void:
	for y: int in range(GROUND, GROUND + 6):
		_world.set_block_world(10, y, 8, BlockTable.PLANKS)
	var block: ThrownBlock = _block(Vector3(30.5, GROUND + 0.9, 8.5))

	_fly(block, Vector3(30.5, GROUND, 8.5))

	assert_float(block.position.x).is_between(10.0, 11.0)


func test_falls_out_after_forty_blocks() -> void:
	var block: ThrownBlock = _block(FROM + Vector3(0.0, 0.0, 100.0))

	var ticks: int = _fly(block, Vector3(60.0, GROUND, 8.5))

	assert_float(block.flown).is_equal_approx(ThrownBlock.MAX_DISTANCE, 0.0001)
	var expected: int = ceili(ThrownBlock.MAX_DISTANCE / (ThrownBlock.SPEED * TICK))
	assert_int(ticks).is_between(expected, expected + 1)
