extends GdUnitTestSuite


func test_item_ids_never_change() -> void:
	# Saves store these numbers: a new item takes a free ID instead.
	assert_int(ItemTable.NONE).is_equal(0)
	assert_int(ItemTable.WOODEN_PICKAXE).is_equal(256)
	assert_int(ItemTable.STONE_PICKAXE).is_equal(257)
	var gems: Array[int] = [
		ItemTable.RUBY, ItemTable.EMERALD, ItemTable.OBSIDIAN, ItemTable.GOLD,
		ItemTable.DIAMOND, ItemTable.AMETHYST, ItemTable.BORDER_GEM,
	]
	assert_array(gems).is_equal([258, 259, 260, 261, 262, 263, 264] as Array[int])
	assert_int(ItemTable.WOODEN_SWORD).is_equal(265)
	assert_int(ItemTable.STONE_SWORD).is_equal(266)
	assert_int(ItemTable.APPLE).is_equal(267)
	assert_int(ItemTable.BOAR_MEAT).is_equal(268)


func test_blocks_and_tools_are_items() -> void:
	for block: int in Hotbar.BLOCKS:
		assert_bool(ItemTable.is_block(block)).is_true()
	assert_bool(ItemTable.is_block(BlockTable.AIR)).is_false()
	assert_bool(ItemTable.is_tool_item(ItemTable.WOODEN_PICKAXE)).is_true()
	assert_bool(ItemTable.is_block(BlockTable.GEM_AMETHYST)).is_true()
	assert_bool(ItemTable.is_block(BlockTable.LAST_BLOCK + 1)).is_false()
	assert_bool(ItemTable.is_known_item(BlockTable.LAST_BLOCK + 1)).is_false()
	assert_bool(ItemTable.is_known_item(ItemTable.BORDER_GEM)).is_true()
	assert_bool(ItemTable.is_known_item(ItemTable.APPLE_SOUP)).is_true()
	assert_bool(ItemTable.is_known_item(ItemTable.WATER_BUCKET)).is_true()
	assert_bool(ItemTable.is_known_item(ItemTable.WATER_BUCKET + 1)).is_false()


func test_the_items_of_the_5d_keep_their_ids() -> void:
	var ids: Array[int] = [
		BlockTable.TORCH, BlockTable.TORCH_NORTH, BlockTable.TORCH_EAST, BlockTable.TORCH_SOUTH,
		BlockTable.TORCH_WEST, BlockTable.FENCE, BlockTable.BORDER_GEM_BLOCK, ItemTable.BOWL, ItemTable.APPLE_SOUP,
	]

	assert_array(ids).is_equal([18, 19, 20, 21, 22, 23, 24, 269, 270] as Array[int])


func test_every_torch_gives_back_a_torch_at_once_and_a_fence_like_planks() -> void:
	for torch: int in range(BlockTable.TORCH, BlockTable.TORCH_WEST + 1):
		assert_int(ItemTable.drop_of(torch)).is_equal(BlockTable.TORCH)
		assert_float(ItemTable.break_seconds(torch, ItemTable.NONE)).is_equal(ItemTable.HAND_FAST_SECONDS)
		assert_str(ItemTable.display_name(torch)).is_equal("Torcia")
	assert_int(ItemTable.drop_of(BlockTable.FENCE)).is_equal(BlockTable.FENCE)
	assert_float(ItemTable.break_seconds(BlockTable.FENCE, ItemTable.NONE)).is_equal(ItemTable.HAND_WOOD_SECONDS)


func test_bowl_and_soup_are_named_stack_and_have_their_icons() -> void:
	assert_str(ItemTable.display_name(ItemTable.BOWL)).is_equal("Ciotola")
	assert_str(ItemTable.display_name(ItemTable.APPLE_SOUP)).is_equal("Zuppa di mele")
	assert_int(ItemTable.stack_limit(ItemTable.APPLE_SOUP)).is_equal(ItemTable.MAX_STACK)
	assert_int(ItemTable.icon_tile(ItemTable.BOWL)).is_equal(37)
	assert_int(ItemTable.icon_tile(ItemTable.APPLE_SOUP)).is_equal(38)
	assert_int(ItemTable.icon_tile(BlockTable.TORCH)).is_equal(36)
	assert_bool(ItemTable.is_block(ItemTable.BOWL)).is_false()
	assert_bool(ItemTable.is_food(ItemTable.APPLE_SOUP)).is_false()


func test_gems_are_not_blocks_and_stack() -> void:
	assert_bool(ItemTable.is_gem(ItemTable.RUBY)).is_true()
	assert_bool(ItemTable.is_block(ItemTable.RUBY)).is_false()
	assert_bool(ItemTable.is_tool_item(ItemTable.RUBY)).is_false()
	assert_int(ItemTable.stack_limit(ItemTable.BORDER_GEM)).is_equal(64)


func test_tools_do_not_stack() -> void:
	assert_int(ItemTable.stack_limit(ItemTable.STONE_PICKAXE)).is_equal(1)
	assert_int(ItemTable.stack_limit(BlockTable.STONE)).is_equal(64)
	assert_int(ItemTable.stack_limit(ItemTable.WOODEN_SWORD)).is_equal(1)
	assert_bool(ItemTable.is_block(ItemTable.STONE_SWORD)).is_false()
	assert_bool(ItemTable.is_known_item(ItemTable.STONE_SWORD)).is_true()


func test_swords_break_blocks_like_the_hand() -> void:
	assert_float(ItemTable.break_seconds(BlockTable.STONE, ItemTable.STONE_SWORD)).is_equal(4.0)
	assert_float(ItemTable.break_seconds(BlockTable.STONE_BRICKS, ItemTable.WOODEN_SWORD)).is_equal(ItemTable.UNBREAKABLE)
	assert_float(ItemTable.break_seconds(BlockTable.LOG, ItemTable.WOODEN_SWORD)).is_equal(1.5)


func test_grass_drops_dirt_and_leaves_and_glass_drop_nothing() -> void:
	assert_int(ItemTable.drop_of(BlockTable.GRASS)).is_equal(BlockTable.DIRT)
	assert_int(ItemTable.drop_of(BlockTable.LEAVES)).is_equal(ItemTable.NONE)
	assert_int(ItemTable.drop_of(BlockTable.GLASS)).is_equal(ItemTable.NONE)
	assert_int(ItemTable.drop_of(BlockTable.STONE)).is_equal(BlockTable.STONE)


func test_gem_blocks_drop_their_gem_and_the_altar_nothing() -> void:
	assert_int(ItemTable.drop_of(BlockTable.GEM_RUBY)).is_equal(ItemTable.RUBY)
	assert_int(ItemTable.drop_of(BlockTable.GEM_GOLD)).is_equal(ItemTable.GOLD)
	assert_int(ItemTable.drop_of(BlockTable.GEM_AMETHYST)).is_equal(ItemTable.AMETHYST)
	assert_int(ItemTable.drop_of(BlockTable.ALTAR)).is_equal(ItemTable.NONE)
	assert_int(ItemTable.drop_of(BlockTable.STONE_BRICKS)).is_equal(BlockTable.STONE_BRICKS)
	assert_int(ItemTable.drop_of(BlockTable.ARENA_STONE)).is_equal(BlockTable.ARENA_STONE)


func test_break_times_follow_the_design_table() -> void:
	assert_float(ItemTable.break_seconds(BlockTable.LEAVES, ItemTable.NONE)).is_equal(0.3)
	assert_float(ItemTable.break_seconds(BlockTable.SAND, ItemTable.NONE)).is_equal(0.6)
	assert_float(ItemTable.break_seconds(BlockTable.LOG, ItemTable.STONE_PICKAXE)).is_equal(1.5)
	assert_float(ItemTable.break_seconds(BlockTable.STONE, ItemTable.NONE)).is_equal(4.0)
	assert_float(ItemTable.break_seconds(BlockTable.STONE, BlockTable.DIRT)).is_equal(4.0)
	assert_float(ItemTable.break_seconds(BlockTable.STONE, ItemTable.WOODEN_PICKAXE)).is_equal(1.5)
	assert_float(ItemTable.break_seconds(BlockTable.STONE, ItemTable.STONE_PICKAXE)).is_equal(0.8)


func test_break_times_of_the_journey_blocks() -> void:
	assert_float(ItemTable.break_seconds(BlockTable.STONE_BRICKS, ItemTable.NONE)).is_equal(ItemTable.UNBREAKABLE)
	assert_float(ItemTable.break_seconds(BlockTable.STONE_BRICKS, ItemTable.WOODEN_PICKAXE)).is_equal(1.5)
	assert_float(ItemTable.break_seconds(BlockTable.STONE_BRICKS, ItemTable.STONE_PICKAXE)).is_equal(0.8)
	assert_float(ItemTable.break_seconds(BlockTable.ARENA_STONE, ItemTable.NONE)).is_equal(4.0)
	assert_float(ItemTable.break_seconds(BlockTable.ARENA_STONE, ItemTable.STONE_PICKAXE)).is_equal(0.8)
	assert_float(ItemTable.break_seconds(BlockTable.ALTAR, ItemTable.STONE_PICKAXE)).is_equal(ItemTable.UNBREAKABLE)
	assert_float(ItemTable.break_seconds(BlockTable.GEM_DIAMOND, ItemTable.NONE)).is_equal(1.5)
	assert_float(ItemTable.break_seconds(BlockTable.GEM_DIAMOND, ItemTable.STONE_PICKAXE)).is_equal(1.5)


func test_unbreakable_blocks_never_finish_and_stay_at_the_first_crack() -> void:
	var progress: BreakProgress = BreakProgress.new()

	for _frame: int in 600:
		assert_bool(progress.advance(Vector3i.ZERO, 1.0 / 60.0, ItemTable.UNBREAKABLE)).is_false()
	assert_int(progress.stage()).is_equal(0)


func test_icon_tiles() -> void:
	assert_int(ItemTable.icon_tile(BlockTable.GRASS)).is_equal(BlockTable.TILE_GRASS_SIDE)
	assert_int(ItemTable.icon_tile(ItemTable.WOODEN_PICKAXE)).is_equal(ItemTable.TILE_WOODEN_PICKAXE)
	assert_int(ItemTable.icon_tile(ItemTable.STONE_PICKAXE)).is_equal(ItemTable.TILE_STONE_PICKAXE)
	assert_int(ItemTable.icon_tile(ItemTable.RUBY)).is_equal(ItemTable.TILE_RUBY)
	assert_int(ItemTable.icon_tile(ItemTable.BORDER_GEM)).is_equal(ItemTable.TILE_RUBY + 6)
	assert_int(ItemTable.icon_tile(ItemTable.WOODEN_SWORD)).is_equal(ItemTable.TILE_WOODEN_SWORD)
	assert_int(ItemTable.icon_tile(ItemTable.STONE_SWORD)).is_equal(ItemTable.TILE_STONE_SWORD)
	assert_int(ItemTable.icon_tile(ItemTable.APPLE)).is_equal(34)
	assert_int(ItemTable.icon_tile(ItemTable.BOAR_MEAT)).is_equal(35)


func test_every_item_has_a_name() -> void:
	for block: int in Hotbar.BLOCKS:
		assert_str(ItemTable.display_name(block)).is_not_empty()
	assert_str(ItemTable.display_name(ItemTable.STONE_PICKAXE)).is_equal("Piccone di pietra")
	for item: int in range(BlockTable.GRASS, BlockTable.LAST_BLOCK + 1):
		assert_str(ItemTable.display_name(item)).is_not_empty()
	for item: int in range(ItemTable.RUBY, ItemTable.BOAR_MEAT + 1):
		assert_str(ItemTable.display_name(item)).is_not_empty()


func test_food_is_an_item_that_stacks_and_is_never_placed() -> void:
	for food: int in [ItemTable.APPLE, ItemTable.BOAR_MEAT]:
		assert_bool(ItemTable.is_food(food)).is_true()
		assert_bool(ItemTable.is_known_item(food)).is_true()
		assert_bool(ItemTable.is_block(food)).is_false()
		assert_bool(ItemTable.is_tool_item(food)).is_false()
		assert_int(ItemTable.stack_limit(food)).is_equal(64)
	assert_bool(ItemTable.is_food(BlockTable.DIRT)).is_false()
	assert_bool(ItemTable.is_food(ItemTable.RUBY)).is_false()


func test_food_points_follow_the_design_table() -> void:
	assert_int(ItemTable.food_points(ItemTable.APPLE)).is_equal(4)
	assert_int(ItemTable.food_points(ItemTable.BOAR_MEAT)).is_equal(8)
	assert_int(ItemTable.food_points(BlockTable.LEAVES)).is_equal(0)
	assert_int(ItemTable.food_points(ItemTable.NONE)).is_equal(0)


func test_one_leaf_roll_in_eight_gives_an_apple() -> void:
	var apples: int = 0
	for roll: int in ItemTable.APPLE_ONE_IN:
		if ItemTable.leaf_drop(roll) == ItemTable.APPLE:
			apples += 1
		else:
			assert_int(ItemTable.leaf_drop(roll)).is_equal(ItemTable.NONE)

	assert_int(ItemTable.APPLE_ONE_IN).is_equal(8)
	assert_int(apples).is_equal(1)


func test_each_gem_becomes_its_block_and_comes_back_from_it() -> void:
	for gem: int in range(ItemTable.RUBY, ItemTable.AMETHYST + 1):
		var block: int = ItemTable.gem_block(gem)
		assert_int(block).is_equal(BlockTable.GEM_RUBY + gem - ItemTable.RUBY)
		assert_int(ItemTable.drop_of(block)).is_equal(gem)
	assert_int(ItemTable.gem_block(ItemTable.BORDER_GEM)).is_equal(BlockTable.BORDER_GEM_BLOCK)
	assert_int(ItemTable.drop_of(BlockTable.BORDER_GEM_BLOCK)).is_equal(ItemTable.BORDER_GEM)
	assert_float(ItemTable.break_seconds(BlockTable.BORDER_GEM_BLOCK, ItemTable.NONE)).is_equal(ItemTable.GEM_BLOCK_SECONDS)
	assert_str(ItemTable.display_name(BlockTable.BORDER_GEM_BLOCK)).is_equal("Blocco della Gemma del Confine")
	assert_int(ItemTable.gem_block(BlockTable.STONE)).is_equal(ItemTable.NONE)
	assert_int(BlockRegistry.tile_side[BlockTable.BORDER_GEM_BLOCK]).is_equal(39)


func test_the_items_of_the_5e_keep_their_ids() -> void:
	var ids: Array[int] = [BlockTable.WATER, ItemTable.EMPTY_BUCKET, ItemTable.WATER_BUCKET]

	assert_array(ids).is_equal([25, 271, 272] as Array[int])


func test_buckets_are_named_do_not_stack_and_have_their_icons() -> void:
	assert_str(ItemTable.display_name(ItemTable.EMPTY_BUCKET)).is_equal("Secchio")
	assert_str(ItemTable.display_name(ItemTable.WATER_BUCKET)).is_equal("Secchio d'acqua")
	assert_str(ItemTable.display_name(BlockTable.WATER)).is_equal("Acqua")
	for bucket: int in [ItemTable.EMPTY_BUCKET, ItemTable.WATER_BUCKET]:
		assert_int(ItemTable.stack_limit(bucket)).is_equal(1)
		assert_bool(ItemTable.is_block(bucket)).is_false()
		assert_bool(ItemTable.is_tool_item(bucket)).is_false()
	assert_int(ItemTable.icon_tile(ItemTable.EMPTY_BUCKET)).is_equal(41)
	assert_int(ItemTable.icon_tile(ItemTable.WATER_BUCKET)).is_equal(42)
	assert_int(ItemTable.icon_tile(BlockTable.WATER)).is_equal(40)
