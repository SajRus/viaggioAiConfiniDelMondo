class_name Altar
extends RefCounted

## The Altar of the Borders (RF-23): takes one gem of each kind, all at once.

## The gems are on the altar: the world-bearer comes out next to [param cell].
signal gems_placed(cell: Vector3i)

const GEMS: Array[int] = [
	ItemTable.RUBY, ItemTable.EMERALD, ItemTable.OBSIDIAN, ItemTable.GOLD,
	ItemTable.DIAMOND, ItemTable.AMETHYST, ItemTable.BORDER_GEM,
]

var placed: bool = false


## The gems [param inventory] lacks, in the order of [constant GEMS].
static func missing_gems(inventory: Inventory) -> Array[int]:
	var missing: Array[int] = []
	for gem: int in GEMS:
		if inventory.count_of(gem) == 0:
			missing.append(gem)
	return missing


## A right click on the altar at [param cell]. Places the gems when
## [param inventory] has them all; returns the message to show.
func offer(inventory: Inventory, cell: Vector3i) -> String:
	if placed:
		return "Le gemme sono già posate sull'altare"
	var missing: Array[int] = missing_gems(inventory)
	if not missing.is_empty():
		var names: PackedStringArray = []
		for gem: int in missing:
			names.append(ItemTable.display_name(gem))
		return ("Manca: %s" if missing.size() == 1 else "Mancano: %s") % ", ".join(names)
	for gem: int in GEMS:
		inventory.remove(gem, 1)
	placed = true
	gems_placed.emit(cell)
	return "Le 7 gemme sono posate sull'altare"
