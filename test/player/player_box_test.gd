extends GdUnitTestSuite


func test_box_stands_on_the_feet() -> void:
	var box: AABB = Player.box_at(Vector3(5.0, 10.0, 7.0), 0.0)

	assert_vector(box.position).is_equal(Vector3(4.7, 10.0, 6.7))
	assert_vector(box.size).is_equal_approx(Vector3(0.6, 1.8, 0.6), Vector3.ONE * 0.0001)


func test_tolerance_shrinks_every_side() -> void:
	var box: AABB = Player.box_at(Vector3(5.0, 10.0, 7.0), 0.1)

	assert_vector(box.size).is_equal_approx(Vector3(0.4, 1.6, 0.4), Vector3.ONE * 0.0001)


func test_box_matches_the_collision_shape() -> void:
	var scene: PackedScene = load("res://src/player/player.tscn")
	var player: Player = auto_free(scene.instantiate())
	var collision: CollisionShape3D = player.get_node("Collision")
	var shape: BoxShape3D = collision.shape

	assert_vector(shape.size).is_equal_approx(Player.box_at(Vector3.ZERO, 0.0).size, Vector3.ONE * 0.0001)


func test_a_player_fits_on_the_ground_but_not_under_the_world_nor_in_a_block() -> void:
	var world: WorldData = WorldData.new(1, 1)
	for z: int in ChunkData.SIZE_Z:
		for x: int in ChunkData.SIZE_X:
			for y: int in 10:
				world.set_block_world(x, y, z, BlockTable.STONE)
	world.set_block_world(3, 10, 3, BlockTable.TORCH)
	world.set_block_world(12, 10, 12, BlockTable.FENCE)

	assert_bool(Player.fits_at(world, Vector3(8.5, 10.0, 8.5))).is_true()
	assert_bool(Player.fits_at(world, Vector3(7.3, 10.0, 8.5))).is_true()
	assert_bool(Player.fits_at(world, Vector3(3.5, 10.0, 3.5))).is_true()
	assert_bool(Player.fits_at(world, Vector3(12.5, 11.5, 12.5))).is_true()
	assert_bool(Player.fits_at(world, Vector3(8.5, 6.0, 8.5))).is_false()
	assert_bool(Player.fits_at(world, Vector3(8.5, 9.5, 8.5))).is_false()
	assert_bool(Player.fits_at(world, Vector3(12.5, 11.0, 12.5))).is_false()
	assert_bool(Player.fits_at(world, Vector3(8.5, -1.0, 8.5))).is_false()
