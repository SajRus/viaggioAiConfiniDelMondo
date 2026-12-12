class_name Hotbar
extends RefCounted

signal selection_changed(index: int)

## The creative blocks. Survival shows the first slots of the inventory instead.
## The keys reach the tenth slot; water, the eleventh, is chosen with the wheel.
const BLOCKS: PackedInt32Array = [
	BlockTable.GRASS, BlockTable.DIRT, BlockTable.STONE, BlockTable.SAND,
	BlockTable.LOG, BlockTable.LEAVES, BlockTable.PLANKS, BlockTable.GLASS,
	BlockTable.TORCH, BlockTable.FENCE, BlockTable.WATER,
]

var selected_index: int = 0
## How many slots can be selected: [constant BLOCKS] in creative,
## [constant Inventory.HOTBAR_SLOTS] in survival.
var slots: int = BLOCKS.size()


func selected_block() -> int:
	return BLOCKS[selected_index]


## Ignores slots that do not exist, so any key can be passed in.
func select(index: int) -> void:
	if index >= 0 and index < slots and index != selected_index:
		selected_index = index
		selection_changed.emit(selected_index)


## Moves the selection by [param steps], wrapping around the ends.
func scroll(steps: int) -> void:
	select(posmod(selected_index + steps, slots))
