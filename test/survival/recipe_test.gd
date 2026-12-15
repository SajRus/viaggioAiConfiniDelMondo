extends GdUnitTestSuite


func _recipe(output: int) -> Recipe:
	for recipe: Recipe in Recipe.all():
		if recipe.output_item == output:
			return recipe
	return null


func test_there_are_twelve_recipes() -> void:
	assert_int(Recipe.all().size()).is_equal(12)


func test_the_recipes_of_the_5d_follow_the_design_table() -> void:
	var expected: Array[String] = [
		"Torcia: 2 assi → 4",
		"Mattoni di pietra: 2 pietra e 1 sabbia → 5",
		"Ciotola: 3 tronchi → 1",
		"Zuppa di mele: 2 mele e 1 ciotola → 1",
		"Staccionata: 5 assi → 10",
	]
	var recipes: Array[Recipe] = Recipe.all()

	for index: int in expected.size():
		assert_str(recipes[6 + index].describe()).is_equal(expected[index])


func test_apples_and_a_bowl_make_a_soup() -> void:
	var inventory: Inventory = Inventory.new()
	inventory.add(ItemTable.APPLE, 3)
	inventory.add(ItemTable.BOWL, 1)

	assert_bool(_recipe(ItemTable.APPLE_SOUP).craft(inventory)).is_true()

	assert_int(inventory.count_of(ItemTable.APPLE_SOUP)).is_equal(1)
	assert_int(inventory.count_of(ItemTable.APPLE)).is_equal(1)
	assert_int(inventory.count_of(ItemTable.BOWL)).is_equal(0)


func test_three_planks_make_a_wooden_sword() -> void:
	var inventory: Inventory = Inventory.new()
	inventory.add(BlockTable.PLANKS, 3)

	assert_bool(_recipe(ItemTable.WOODEN_SWORD).craft(inventory)).is_true()

	assert_int(inventory.count_of(ItemTable.WOODEN_SWORD)).is_equal(1)
	assert_int(inventory.count_of(BlockTable.PLANKS)).is_equal(0)


func test_stone_sword_uses_one_plank_and_two_stone() -> void:
	var inventory: Inventory = Inventory.new()
	inventory.add(BlockTable.PLANKS, 1)
	inventory.add(BlockTable.STONE, 2)

	assert_bool(_recipe(ItemTable.STONE_SWORD).craft(inventory)).is_true()

	assert_int(inventory.count_of(ItemTable.STONE_SWORD)).is_equal(1)
	assert_int(inventory.count_of(BlockTable.PLANKS)).is_equal(0)
	assert_int(inventory.count_of(BlockTable.STONE)).is_equal(0)


func test_one_log_makes_four_planks() -> void:
	var inventory: Inventory = Inventory.new()
	inventory.add(BlockTable.LOG, 2)

	assert_bool(_recipe(BlockTable.PLANKS).craft(inventory)).is_true()

	assert_int(inventory.count_of(BlockTable.LOG)).is_equal(1)
	assert_int(inventory.count_of(BlockTable.PLANKS)).is_equal(4)


func test_stone_pickaxe_uses_planks_and_stone() -> void:
	var inventory: Inventory = Inventory.new()
	inventory.add(BlockTable.PLANKS, 2)
	inventory.add(BlockTable.STONE, 3)

	assert_bool(_recipe(ItemTable.STONE_PICKAXE).craft(inventory)).is_true()

	assert_int(inventory.count_of(ItemTable.STONE_PICKAXE)).is_equal(1)
	assert_int(inventory.count_of(BlockTable.PLANKS)).is_equal(0)
	assert_int(inventory.count_of(BlockTable.STONE)).is_equal(0)


func test_missing_ingredients_change_nothing() -> void:
	var inventory: Inventory = Inventory.new()
	inventory.add(BlockTable.SAND, 3)

	assert_bool(_recipe(BlockTable.GLASS).can_craft(inventory)).is_false()
	assert_bool(_recipe(BlockTable.GLASS).craft(inventory)).is_false()
	assert_int(inventory.count_of(BlockTable.SAND)).is_equal(3)


func test_result_must_fit_after_the_ingredients_are_used() -> void:
	var inventory: Inventory = Inventory.new()
	inventory.add(BlockTable.STONE, (Inventory.SLOTS - 1) * 64)
	inventory.add(BlockTable.PLANKS, 5)

	assert_bool(_recipe(ItemTable.WOODEN_PICKAXE).can_craft(inventory)).is_true()

	inventory.add(BlockTable.PLANKS, 59)
	assert_bool(_recipe(ItemTable.WOODEN_PICKAXE).can_craft(inventory)).is_false()


func test_description_lists_ingredients_and_result() -> void:
	assert_str(_recipe(ItemTable.STONE_PICKAXE).describe()).is_equal("Piccone di pietra: 2 assi e 3 pietra → 1")


func test_three_planks_make_an_empty_bucket_after_the_other_recipes() -> void:
	var recipes: Array[Recipe] = Recipe.all()
	var inventory: Inventory = Inventory.new()
	inventory.add(BlockTable.PLANKS, 4)

	assert_str(recipes[11].describe()).is_equal("Secchio: 3 assi → 1")
	assert_bool(recipes[11].craft(inventory)).is_true()

	assert_int(inventory.count_of(ItemTable.EMPTY_BUCKET)).is_equal(1)
	assert_int(inventory.count_of(BlockTable.PLANKS)).is_equal(1)


func test_two_buckets_take_two_slots() -> void:
	var inventory: Inventory = Inventory.new()
	inventory.add(BlockTable.PLANKS, 6)

	_recipe(ItemTable.EMPTY_BUCKET).craft(inventory)
	_recipe(ItemTable.EMPTY_BUCKET).craft(inventory)

	assert_int(inventory.count_of(ItemTable.EMPTY_BUCKET)).is_equal(2)
	assert_array(inventory.counts.slice(0, 2)).is_equal(PackedInt32Array([1, 1]))
