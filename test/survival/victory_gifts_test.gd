extends GdUnitTestSuite


func test_the_victory_brings_the_seven_gems() -> void:
	var inventory: Inventory = Inventory.new()
	var gifts: VictoryGifts = VictoryGifts.new()

	gifts.grant_all(inventory)

	assert_int(gifts.pending).is_equal(0)
	for gem: int in Altar.GEMS:
		assert_int(inventory.count_of(gem)).is_equal(1)


func test_gems_without_room_wait_and_come_when_there_is_room() -> void:
	var inventory: Inventory = Inventory.new()
	for slot: int in Inventory.SLOTS - 2:
		inventory.add(BlockTable.STONE, ItemTable.MAX_STACK)
	var gifts: VictoryGifts = VictoryGifts.new()

	gifts.grant_all(inventory)

	# The ruby and the emerald found room; the other five wait.
	assert_int(gifts.pending).is_equal(VictoryGifts.ALL & ~3)
	assert_int(inventory.count_of(ItemTable.EMERALD)).is_equal(1)
	inventory.remove(BlockTable.STONE, ItemTable.MAX_STACK * 5)

	gifts.deliver(inventory)

	assert_int(gifts.pending).is_equal(0)
	assert_int(inventory.count_of(ItemTable.BORDER_GEM)).is_equal(1)


func test_nothing_comes_before_the_victory() -> void:
	var inventory: Inventory = Inventory.new()

	VictoryGifts.new().deliver(inventory)

	assert_int(inventory.count_of(ItemTable.RUBY)).is_equal(0)
