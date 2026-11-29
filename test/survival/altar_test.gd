extends GdUnitTestSuite

const CELL: Vector3i = Vector3i(7, 30, 128)

var _altar: Altar
var _inventory: Inventory


func before_test() -> void:
	_altar = Altar.new()
	_inventory = Inventory.new()


func _add_all_gems() -> void:
	for gem: int in Altar.GEMS:
		_inventory.add(gem, 1)


func test_the_seven_gems_are_the_six_of_the_shrines_and_the_border_gem() -> void:
	assert_int(Altar.GEMS.size()).is_equal(7)
	for gem: int in Altar.GEMS:
		assert_bool(ItemTable.is_gem(gem)).is_true()
	assert_bool(Altar.GEMS.has(ItemTable.BORDER_GEM)).is_true()


func test_with_all_gems_they_are_placed_at_once() -> void:
	var placed_at: Array[Vector3i] = []
	_altar.gems_placed.connect(func(cell: Vector3i) -> void: placed_at.append(cell))
	_add_all_gems()
	_inventory.add(ItemTable.RUBY, 2)

	var message: String = _altar.offer(_inventory, CELL)

	assert_bool(_altar.placed).is_true()
	assert_array(placed_at).is_equal([CELL] as Array[Vector3i])
	assert_str(message).is_equal("Le 7 gemme sono posate sull'altare")
	assert_int(_inventory.count_of(ItemTable.RUBY)).is_equal(2)
	for gem: int in Altar.GEMS.slice(1):
		assert_int(_inventory.count_of(gem)).is_equal(0)


func test_missing_gems_are_listed_and_nothing_is_taken() -> void:
	_add_all_gems()
	_inventory.remove(ItemTable.GOLD, 1)
	_inventory.remove(ItemTable.BORDER_GEM, 1)

	var message: String = _altar.offer(_inventory, CELL)

	assert_bool(_altar.placed).is_false()
	assert_str(message).is_equal("Mancano: Oro, Gemma del Confine")
	assert_int(_inventory.count_of(ItemTable.RUBY)).is_equal(1)


func test_a_single_missing_gem() -> void:
	_add_all_gems()
	_inventory.remove(ItemTable.RUBY, 1)

	assert_str(_altar.offer(_inventory, CELL)).is_equal("Manca: Rubino")


func test_an_empty_inventory_misses_all_seven() -> void:
	assert_array(Altar.missing_gems(_inventory)).is_equal(Altar.GEMS)


func test_gems_are_placed_only_once() -> void:
	var placements: Array[int] = [0]
	_altar.gems_placed.connect(func(_cell: Vector3i) -> void: placements[0] += 1)
	_add_all_gems()
	_altar.offer(_inventory, CELL)
	_add_all_gems()

	var message: String = _altar.offer(_inventory, CELL)

	assert_str(message).is_equal("Le gemme sono già posate sull'altare")
	assert_int(placements[0]).is_equal(1)
	assert_int(_inventory.count_of(ItemTable.BORDER_GEM)).is_equal(1)
